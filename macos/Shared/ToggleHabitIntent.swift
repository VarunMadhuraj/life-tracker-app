import AppIntents
import Foundation
import WidgetKit

struct ToggleHabitIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Habit"
    static var description = IntentDescription("Toggles a daily habit and commits the update to GitHub.")

    @Parameter(title: "Habit ID")
    var habitId: String

    init() {
        self.habitId = ""
    }

    init(habitId: String) {
        self.habitId = habitId
    }

    func perform() async throws -> some IntentResult {
        var current = SharedStore.loadTrackerData()
        current = ResetRules.applyAutoResets(to: current).data

        guard let index = current.habits.daily.firstIndex(where: { $0.id == habitId }) else {
            return .result()
        }

        let nextDone = !current.habits.daily[index].done
        current.habits.daily[index].done = nextDone

        let toggle = PendingHabitToggle(category: .daily, id: habitId, done: nextDone)
        SharedStore.saveTrackerData(current)
        SharedStore.recordPendingToggle(toggle)
        WidgetCenter.shared.reloadAllTimelines()

        // Notify the running Menu Bar app so its UI updates immediately (and handles commit if extension cannot read Keychain)
        SharedStore.postDarwinNotification(SharedStore.widgetToggleDarwinNotification)

        if let config = SharedStore.loadGitHubConfig() {
            let batch = SharedStore.loadPendingToggles()
            do {
                let result = try await GitHubClient.syncWithLatestSha(
                    config: config,
                    fallbackData: current,
                    pendingToggles: batch
                )
                SharedStore.saveTrackerData(result.data)
                SharedStore.saveLastSha(result.sha)
                SharedStore.clearPendingToggles(for: Set(batch.keys))
                WidgetCenter.shared.reloadAllTimelines()
                SharedStore.postDarwinNotification(SharedStore.appSyncedDarwinNotification)
            } catch {
                // Keep pending toggle queued in SharedStore for the Menu Bar app or next sync
            }
        }

        return .result()
    }
}
