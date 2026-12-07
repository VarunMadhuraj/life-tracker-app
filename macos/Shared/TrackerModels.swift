import Foundation

enum HabitCategory: String, CaseIterable, Codable, Sendable {
    case daily
    case weekly
    case monthly
    case yearly

    var tabTitle: String {
        switch self {
        case .daily: return "Daily"
        case .weekly: return "Weekly"
        case .monthly: return "Monthly"
        case .yearly: return "2027 Goals"
        }
    }

    var streakUnit: String {
        switch self {
        case .daily: return "d"
        case .weekly: return "w"
        case .monthly: return "mo"
        case .yearly: return ""
        }
    }
}

struct HabitItem: Codable, Identifiable, Equatable, Sendable {
    let id: String
    var label: String
    var done: Bool
    var streak: Int?

    init(id: String, label: String, done: Bool, streak: Int? = nil) {
        self.id = id
        self.label = label
        self.done = done
        self.streak = streak
    }

    var displayStreak: Int {
        (streak ?? 0) + (done ? 1 : 0)
    }
}

struct HistoryEntry: Codable, Equatable, Sendable {
    let date: String
    let completed: Int
    let total: Int
    let completedIds: [String]?

    init(date: String, completed: Int, total: Int, completedIds: [String]? = nil) {
        self.date = date
        self.completed = completed
        self.total = total
        self.completedIds = completedIds
    }
}

struct LastReset: Codable, Equatable, Sendable {
    var daily: String
    var weekly: String
    var monthly: String
}

struct HabitsByCategory: Codable, Equatable, Sendable {
    var daily: [HabitItem]
    var weekly: [HabitItem]
    var monthly: [HabitItem]
    var yearly: [HabitItem]

    subscript(category: HabitCategory) -> [HabitItem] {
        get {
            switch category {
            case .daily: return daily
            case .weekly: return weekly
            case .monthly: return monthly
            case .yearly: return yearly
            }
        }
        set {
            switch category {
            case .daily: daily = newValue
            case .weekly: weekly = newValue
            case .monthly: monthly = newValue
            case .yearly: yearly = newValue
            }
        }
    }
}

struct TrackerData: Codable, Equatable, Sendable {
    var lastReset: LastReset
    var habits: HabitsByCategory
    var history: [HistoryEntry]

    static let initial = TrackerData(
        lastReset: LastReset(
            daily: "2026-12-05",
            weekly: "2026-11-30",
            monthly: "2026-12-01"
        ),
        habits: HabitsByCategory(
            daily: [
                HabitItem(id: "d1", label: "Wake up by 8:00 AM", done: false),
                HabitItem(id: "d2", label: "Eat Healthy", done: false),
                HabitItem(id: "d3", label: "Study 1 hour CAT", done: false),
                HabitItem(id: "d4", label: "Study 1 hour CS", done: false),
                HabitItem(id: "d5", label: "Exercise once", done: false),
                HabitItem(id: "d6", label: "15 mins of no inputs", done: false),
                HabitItem(id: "d7", label: "Drink water", done: false),
                HabitItem(id: "d8", label: "Wash clothes", done: false),
                HabitItem(id: "d9", label: "Sleep by 1:00 AM", done: false),
                HabitItem(id: "d10", label: "GitHub commit", done: false)
            ],
            weekly: [
                HabitItem(id: "w1", label: "1 cover per week", done: false),
                HabitItem(id: "w2", label: "Meal prep", done: false),
                HabitItem(id: "w3", label: "Clean up", done: false),
                HabitItem(id: "w4", label: "Go out (alone or with others)", done: false)
            ],
            monthly: [
                HabitItem(id: "m1", label: "One GitHub project completed", done: false),
                HabitItem(id: "m2", label: "One full mock CAT test", done: false),
                HabitItem(id: "m3", label: "Update resume", done: false),
                HabitItem(id: "m4", label: "Contact someone new on LinkedIn", done: false),
                HabitItem(id: "m5", label: "Review all covers from the month", done: false)
            ],
            yearly: [
                HabitItem(id: "y1", label: "Get a good job by August 2027", done: false),
                HabitItem(id: "y2", label: "Join music lessons", done: false),
                HabitItem(id: "y3", label: "Write CAT 2027", done: false)
            ]
        ),
        history: []
    )
}

struct GitHubConfig: Codable, Equatable, Sendable {
    var owner: String
    var repo: String
    var pat: String

    var isValid: Bool {
        !owner.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !repo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !pat.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

struct PendingHabitToggle: Codable, Equatable, Sendable {
    let category: HabitCategory
    let id: String
    let done: Bool
}

enum SyncStatus: Equatable, Sendable {
    case idle
    case syncing
    case synced
    case error(String)
}
