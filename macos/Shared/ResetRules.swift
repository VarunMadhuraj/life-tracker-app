import Foundation

enum ResetRules {
    private static let posixLocale = Locale(identifier: "en_US_POSIX")

    static func logicalDate(from now: Date = Date()) -> Date {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: now)
        let startOfToday = calendar.startOfDay(for: now)
        if hour < 8 {
            return calendar.date(byAdding: .day, value: -1, to: startOfToday) ?? startOfToday
        }
        return startOfToday
    }

    static func formatYYYYMMDD(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = posixLocale
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    static func formatHumanDate(_ yyyyMmDd: String) -> String {
        let parser = DateFormatter()
        parser.locale = posixLocale
        parser.timeZone = .current
        parser.dateFormat = "yyyy-MM-dd"
        guard let date = parser.date(from: yyyyMmDd) else { return yyyyMmDd }

        let out = DateFormatter()
        out.locale = Locale(identifier: "en_US")
        out.timeZone = .current
        out.dateFormat = "EEEE, MMM d"
        return out.string(from: date)
    }

    static func timeGreeting(now: Date = Date()) -> String {
        let hour = Calendar.current.component(.hour, from: now)
        if hour >= 5 && hour < 12 { return "Good morning" }
        if hour >= 12 && hour < 17 { return "Good afternoon" }
        return "Good evening"
    }

    static func formatCommitTimestamp(_ now: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = posixLocale
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: now)
    }

    static func logicalMondayYYYYMMDD(from logicalDate: Date) -> String {
        let calendar = Calendar.current
        let weekday = calendar.component(.weekday, from: logicalDate) // 1 = Sun, 2 = Mon, ... 7 = Sat
        let daysSinceMonday = (weekday + 5) % 7
        let monday = calendar.date(byAdding: .day, value: -daysSinceMonday, to: logicalDate) ?? logicalDate
        return formatYYYYMMDD(monday)
    }

    static func logicalMonthYYYYMM01(from logicalDate: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = posixLocale
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-01"
        return formatter.string(from: logicalDate)
    }

    private static func parseUTCDate(_ yyyyMmDd: String) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = posixLocale
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: yyyyMmDd)
    }

    private static func diffCalendarDays(from fromStr: String, to toStr: String) -> Int {
        guard let d1 = parseUTCDate(fromStr), let d2 = parseUTCDate(toStr) else { return 0 }
        return Int((d2.timeIntervalSince(d1) / 86_400.0).rounded())
    }

    private static func diffCalendarMonths(from fromStr: String, to toStr: String) -> Int {
        let p1 = fromStr.split(separator: "-").compactMap { Int($0) }
        let p2 = toStr.split(separator: "-").compactMap { Int($0) }
        guard p1.count >= 2, p2.count >= 2 else { return 0 }
        return (p2[0] - p1[0]) * 12 + (p2[1] - p1[1])
    }

    static func applyAutoResets(to input: TrackerData, now: Date = Date()) -> (data: TrackerData, changed: Bool) {
        var data = input
        var changed = false

        let logical = logicalDate(from: now)
        let todayString = formatYYYYMMDD(logical)
        let mondayString = logicalMondayYYYYMMDD(from: logical)
        let monthString = logicalMonthYYYYMM01(from: logical)

        if data.lastReset.daily != todayString {
            let previousDate = data.lastReset.daily
            let daysDiff = previousDate.isEmpty ? 0 : diffCalendarDays(from: previousDate, to: todayString)

            if !previousDate.isEmpty && !data.history.contains(where: { $0.date == previousDate }) {
                let completedItems = data.habits.daily.filter(\.done)
                let completed = completedItems.count
                let total = data.habits.daily.count
                data.history.append(
                    HistoryEntry(
                        date: previousDate,
                        completed: completed,
                        total: total,
                        completedIds: completedItems.map(\.id)
                    )
                )
            }

            data.habits.daily = data.habits.daily.map { item in
                let nextStreak = (daysDiff == 1 && item.done) ? (item.streak ?? 0) + 1 : 0
                return HabitItem(id: item.id, label: item.label, done: false, streak: nextStreak)
            }
            data.lastReset.daily = todayString
            changed = true
        }

        if data.lastReset.weekly != mondayString {
            let daysDiff = data.lastReset.weekly.isEmpty ? 0 : diffCalendarDays(from: data.lastReset.weekly, to: mondayString)
            data.habits.weekly = data.habits.weekly.map { item in
                let nextStreak = (daysDiff == 7 && item.done) ? (item.streak ?? 0) + 1 : 0
                return HabitItem(id: item.id, label: item.label, done: false, streak: nextStreak)
            }
            data.lastReset.weekly = mondayString
            changed = true
        }

        if data.lastReset.monthly != monthString {
            let monthsDiff = data.lastReset.monthly.isEmpty ? 0 : diffCalendarMonths(from: data.lastReset.monthly, to: monthString)
            data.habits.monthly = data.habits.monthly.map { item in
                let nextStreak = (monthsDiff == 1 && item.done) ? (item.streak ?? 0) + 1 : 0
                return HabitItem(id: item.id, label: item.label, done: false, streak: nextStreak)
            }
            data.lastReset.monthly = monthString
            changed = true
        }

        return (data, changed)
    }

    static func calculateStreak(from data: TrackerData, now: Date = Date()) -> Int {
        let byDate = Dictionary(uniqueKeysWithValues: data.history.map { ($0.date, $0) })
        let calendar = Calendar.current
        let logical = logicalDate(from: now)
        var streak = 0

        for offset in 1...3650 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: logical) else { break }
            let key = formatYYYYMMDD(day)
            if let entry = byDate[key], entry.total > 0, entry.completed == entry.total {
                streak += 1
            } else {
                break
            }
        }

        if !data.habits.daily.isEmpty && data.habits.daily.allSatisfy(\.done) {
            streak += 1
        }

        return streak
    }
}
