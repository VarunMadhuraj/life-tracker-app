import Foundation

enum SharedStore {
    static let appGroupID = "group.com.varun.lifetracker"
    static let widgetToggleDarwinNotification = "group.com.varun.lifetracker.widgetDidToggle"
    static let appSyncedDarwinNotification = "group.com.varun.lifetracker.appDidSync"

    private static let trackerDataKey = "tracker_data_v1"
    private static let ownerKey = "github_owner_v1"
    private static let repoKey = "github_repo_v1"
    private static let lastShaKey = "github_last_sha_v1"
    private static let pendingTogglesKey = "pending_toggles_v1"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    static func loadTrackerData() -> TrackerData {
        guard let raw = defaults.data(forKey: trackerDataKey),
              let decoded = try? JSONDecoder().decode(TrackerData.self, from: raw) else {
            return ResetRules.applyAutoResets(to: .initial).data
        }
        return ResetRules.applyAutoResets(to: decoded).data
    }

    static func saveTrackerData(_ data: TrackerData) {
        if let encoded = try? JSONEncoder().encode(data) {
            defaults.set(encoded, forKey: trackerDataKey)
        }
    }

    static func loadLastSha() -> String? {
        defaults.string(forKey: lastShaKey)
    }

    static func saveLastSha(_ sha: String?) {
        if let sha {
            defaults.set(sha, forKey: lastShaKey)
        } else {
            defaults.removeObject(forKey: lastShaKey)
        }
    }

    static func loadGitHubConfig() -> GitHubConfig? {
        let owner = defaults.string(forKey: ownerKey) ?? ""
        let repo = defaults.string(forKey: repoKey) ?? ""
        let pat = KeychainHelper.loadPAT() ?? ""
        let config = GitHubConfig(owner: owner, repo: repo, pat: pat)
        return config.isValid ? config : nil
    }

    static func loadOwnerAndRepo() -> (owner: String, repo: String) {
        (
            defaults.string(forKey: ownerKey) ?? "",
            defaults.string(forKey: repoKey) ?? "life-tracker"
        )
    }

    static func saveGitHubConfig(owner: String, repo: String, pat: String) -> OSStatus {
        defaults.set(owner.trimmingCharacters(in: .whitespacesAndNewlines), forKey: ownerKey)
        defaults.set(repo.trimmingCharacters(in: .whitespacesAndNewlines), forKey: repoKey)
        return KeychainHelper.savePAT(pat)
    }

    static func clearGitHubConfig() {
        defaults.removeObject(forKey: ownerKey)
        defaults.removeObject(forKey: repoKey)
        KeychainHelper.deletePAT()
    }

    static func loadPendingToggles() -> [String: PendingHabitToggle] {
        guard let raw = defaults.data(forKey: pendingTogglesKey),
              let decoded = try? JSONDecoder().decode([String: PendingHabitToggle].self, from: raw) else {
            return [:]
        }
        return decoded
    }

    static func recordPendingToggle(_ toggle: PendingHabitToggle) {
        var map = loadPendingToggles()
        map[toggle.id] = toggle
        if let encoded = try? JSONEncoder().encode(map) {
            defaults.set(encoded, forKey: pendingTogglesKey)
        }
    }

    static func clearPendingToggles(for ids: Set<String>) {
        var map = loadPendingToggles()
        for id in ids {
            map.removeValue(forKey: id)
        }
        if map.isEmpty {
            defaults.removeObject(forKey: pendingTogglesKey)
        } else if let encoded = try? JSONEncoder().encode(map) {
            defaults.set(encoded, forKey: pendingTogglesKey)
        }
    }

    static func postDarwinNotification(_ name: String) {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterPostNotification(
            center,
            CFNotificationName(name as CFString),
            nil,
            nil,
            true
        )
    }
}
