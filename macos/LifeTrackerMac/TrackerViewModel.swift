import Foundation
import SwiftUI
import WidgetKit

@MainActor
final class TrackerViewModel: ObservableObject {
    @Published var data: TrackerData
    @Published var activeTab: HabitCategory = .daily
    @Published var syncStatus: SyncStatus = .idle
    @Published var showSettings: Bool
    @Published var config: GitHubConfig?

    private var debounceTask: Task<Void, Never>?
    private var rolloverTimer: Timer?
    private var isFlushing = false

    init() {
        let initialConfig = SharedStore.loadGitHubConfig()
        self.config = initialConfig
        self.showSettings = (initialConfig == nil)
        self.data = SharedStore.loadTrackerData()

        registerDarwinObservers()
        startRolloverTimer()

        if initialConfig != nil {
            Task { await refreshFromGitHub() }
        }
    }

    deinit {
        debounceTask?.cancel()
        rolloverTimer?.invalidate()
        CFNotificationCenterRemoveEveryObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            Unmanaged.passUnretained(self).toOpaque()
        )
    }

    var dailyCompleted: Int {
        data.habits.daily.filter(\.done).count
    }

    var dailyTotal: Int {
        data.habits.daily.count
    }

    var streak: Int {
        ResetRules.calculateStreak(from: data)
    }

    func toggleHabit(id: String) {
        let reset = ResetRules.applyAutoResets(to: data)
        var next = reset.data

        guard let index = next.habits[activeTab].firstIndex(where: { $0.id == id }) else {
            return
        }

        let newDone = !next.habits[activeTab][index].done
        next.habits[activeTab][index].done = newDone

        data = next
        SharedStore.saveTrackerData(next)
        SharedStore.recordPendingToggle(PendingHabitToggle(category: activeTab, id: id, done: newDone))
        WidgetCenter.shared.reloadAllTimelines()

        guard config != nil else {
            showSettings = true
            return
        }

        syncStatus = .syncing
        debounceTask?.cancel()
        debounceTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard !Task.isCancelled else { return }
            await self?.flushPendingWrites()
        }
    }

    func refreshFromGitHub() async {
        guard let config else {
            showSettings = true
            return
        }

        let pending = SharedStore.loadPendingToggles()
        if !pending.isEmpty {
            await flushPendingWrites()
            return
        }

        syncStatus = .syncing
        do {
            let remote = try await GitHubClient.fetchTracker(config: config)
            let reset = ResetRules.applyAutoResets(to: remote.data)
            var merged = reset.data

            // Preserve any toggles made while GET was in flight
            let inflightPending = SharedStore.loadPendingToggles()
            for (_, toggle) in inflightPending {
                if let idx = merged.habits[toggle.category].firstIndex(where: { $0.id == toggle.id }) {
                    merged.habits[toggle.category][idx].done = toggle.done
                }
            }

            data = merged
            SharedStore.saveTrackerData(merged)

            if remote.wasMissingOrEmpty || reset.changed {
                let sha = try await GitHubClient.commitTracker(
                    config: config,
                    data: merged,
                    sha: remote.sha,
                    commitMessage: remote.wasMissingOrEmpty ? "chore: initialize tracker.json" : nil
                )
                SharedStore.saveLastSha(sha)
            } else {
                SharedStore.saveLastSha(remote.sha)
            }

            WidgetCenter.shared.reloadAllTimelines()
            syncStatus = .synced
        } catch {
            syncStatus = .error(error.localizedDescription)
        }
    }

    func flushPendingWrites() async {
        guard let config, !isFlushing else { return }
        let batch = SharedStore.loadPendingToggles()
        guard !batch.isEmpty else { return }

        isFlushing = true
        syncStatus = .syncing

        do {
            let result = try await GitHubClient.syncWithLatestSha(
                config: config,
                fallbackData: data,
                pendingToggles: batch
            )

            SharedStore.clearPendingToggles(for: Set(batch.keys))

            // Re-apply any new toggles added while PUT was in flight
            var updated = result.data
            let newer = SharedStore.loadPendingToggles()
            for (_, toggle) in newer {
                if let idx = updated.habits[toggle.category].firstIndex(where: { $0.id == toggle.id }) {
                    updated.habits[toggle.category][idx].done = toggle.done
                }
            }

            data = updated
            SharedStore.saveTrackerData(updated)
            SharedStore.saveLastSha(result.sha)
            WidgetCenter.shared.reloadAllTimelines()

            isFlushing = false
            if !newer.isEmpty {
                await flushPendingWrites()
            } else {
                syncStatus = .synced
            }
        } catch {
            isFlushing = false
            syncStatus = .error(error.localizedDescription)
        }
    }

    func saveSettings(owner: String, repo: String, pat: String) -> String? {
        let trimmedOwner = owner.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedRepo = repo.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPat = pat.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedOwner.isEmpty, !trimmedRepo.isEmpty, !trimmedPat.isEmpty else {
            return "All fields are required."
        }

        let status = SharedStore.saveGitHubConfig(owner: trimmedOwner, repo: trimmedRepo, pat: trimmedPat)
        guard status == errSecSuccess else {
            return "Keychain error (\(status))."
        }

        config = GitHubConfig(owner: trimmedOwner, repo: trimmedRepo, pat: trimmedPat)
        showSettings = false
        Task { await refreshFromGitHub() }
        return nil
    }

    func clearSettings() {
        SharedStore.clearGitHubConfig()
        config = nil
        syncStatus = .idle
        showSettings = true
    }

    private func startRolloverTimer() {
        rolloverTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let result = ResetRules.applyAutoResets(to: self.data)
                if result.changed {
                    self.data = result.data
                    SharedStore.saveTrackerData(result.data)
                    WidgetCenter.shared.reloadAllTimelines()
                    if self.config != nil {
                        await self.refreshFromGitHub()
                    }
                }
            }
        }
    }

    private func registerDarwinObservers() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let observer = Unmanaged.passUnretained(self).toOpaque()

        CFNotificationCenterAddObserver(
            center,
            observer,
            { _, observerPtr, _, _, _ in
                guard let observerPtr else { return }
                let vm = Unmanaged<TrackerViewModel>.fromOpaque(observerPtr).takeUnretainedValue()
                Task { @MainActor in
                    vm.handleWidgetNotification()
                }
            },
            SharedStore.widgetToggleDarwinNotification as CFString,
            nil,
            .deliverImmediately
        )

        CFNotificationCenterAddObserver(
            center,
            observer,
            { _, observerPtr, _, _, _ in
                guard let observerPtr else { return }
                let vm = Unmanaged<TrackerViewModel>.fromOpaque(observerPtr).takeUnretainedValue()
                Task { @MainActor in
                    vm.data = SharedStore.loadTrackerData()
                    vm.syncStatus = .synced
                }
            },
            SharedStore.appSyncedDarwinNotification as CFString,
            nil,
            .deliverImmediately
        )
    }

    private func handleWidgetNotification() {
        data = SharedStore.loadTrackerData()
        let pending = SharedStore.loadPendingToggles()
        if !pending.isEmpty && config != nil {
            debounceTask?.cancel()
            debounceTask = Task { [weak self] in
                try? await Task.sleep(nanoseconds: 600_000_000)
                guard !Task.isCancelled else { return }
                await self?.flushPendingWrites()
            }
        }
    }
}
