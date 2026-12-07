import AppIntents
import SwiftUI
import WidgetKit

struct LifeTrackerEntry: TimelineEntry {
    let date: Date
    let data: TrackerData
}

struct LifeTrackerProvider: TimelineProvider {
    func placeholder(in context: Context) -> LifeTrackerEntry {
        LifeTrackerEntry(date: Date(), data: .initial)
    }

    func getSnapshot(in context: Context, completion: @escaping (LifeTrackerEntry) -> Void) {
        let data = SharedStore.loadTrackerData()
        completion(LifeTrackerEntry(date: Date(), data: data))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LifeTrackerEntry>) -> Void) {
        Task {
            var current = SharedStore.loadTrackerData()
            let pending = SharedStore.loadPendingToggles()

            if pending.isEmpty, let config = SharedStore.loadGitHubConfig() {
                if let remote = try? await GitHubClient.fetchTracker(config: config) {
                    let reset = ResetRules.applyAutoResets(to: remote.data)
                    current = reset.data
                    SharedStore.saveTrackerData(current)
                    SharedStore.saveLastSha(remote.sha)
                }
            }

            let entry = LifeTrackerEntry(date: Date(), data: current)
            let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
            completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
        }
    }
}

private enum WidgetTheme {
    static let bg = Color(red: 18 / 255, green: 21 / 255, blue: 18 / 255)
    static let card = Color(red: 26 / 255, green: 30 / 255, blue: 26 / 255)
    static let cardDone = Color(red: 30 / 255, green: 38 / 255, blue: 31 / 255)
    static let sage = Color(red: 126 / 255, green: 193 / 255, blue: 138 / 255)
    static let amber = Color(red: 229 / 255, green: 169 / 255, blue: 109 / 255)
    static let linen = Color(red: 242 / 255, green: 237 / 255, blue: 228 / 255)
    static let eucalyptus = Color(red: 156 / 255, green: 163 / 255, blue: 150 / 255)
    static let bark = Color(red: 110 / 255, green: 117 / 255, blue: 106 / 255)
    static let borderSubtle = Color(red: 242 / 255, green: 237 / 255, blue: 228 / 255).opacity(0.08)
}

struct LifeTrackerWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: LifeTrackerEntry

    private var dailyItems: [HabitItem] {
        entry.data.habits.daily
    }

    private var completedCount: Int {
        dailyItems.filter(\.done).count
    }

    private var streak: Int {
        ResetRules.calculateStreak(from: entry.data)
    }

    var body: some View {
        Group {
            if family == .systemMedium {
                mediumView
            } else {
                largeView
            }
        }
        .containerBackground(WidgetTheme.bg, for: .widget)
    }

    private var mediumView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(WidgetTheme.sage)
                Text("Today's Rhythm")
                    .font(.system(size: 12, weight: .semibold, design: .serif))
                    .foregroundStyle(WidgetTheme.linen)
                Spacer()
                HStack(spacing: 3) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(streak > 0 ? WidgetTheme.amber : WidgetTheme.bark)
                    Text("\(streak)d")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(streak > 0 ? WidgetTheme.amber : WidgetTheme.eucalyptus)
                }
                Text("\(completedCount)/\(dailyItems.count)")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(WidgetTheme.sage)
            }

            let columns = [
                GridItem(.flexible(), spacing: 6),
                GridItem(.flexible(), spacing: 6)
            ]

            LazyVGrid(columns: columns, spacing: 4.5) {
                ForEach(dailyItems.prefix(10)) { item in
                    let itemStreak = item.displayStreak
                    Button(intent: ToggleHabitIntent(habitId: item.id)) {
                        HStack(spacing: 5) {
                            Image(systemName: item.done ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(item.done ? WidgetTheme.sage : WidgetTheme.bark)
                            Text(item.label)
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .foregroundStyle(item.done ? WidgetTheme.eucalyptus : WidgetTheme.linen)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                            if itemStreak > 0 {
                                Text("\(itemStreak)d")
                                    .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                                    .foregroundStyle(WidgetTheme.amber)
                            }
                        }
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 3.5)
                        .background(item.done ? WidgetTheme.cardDone : WidgetTheme.card)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(item.done ? WidgetTheme.sage.opacity(0.32) : WidgetTheme.borderSubtle, lineWidth: 0.75)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(2)
    }

    private var largeView: some View {
        let total = max(dailyItems.count, 1)
        let ratio = Double(completedCount) / Double(total)

        return VStack(alignment: .leading, spacing: 8) {
            VStack(spacing: 6) {
                HStack(spacing: 7) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(WidgetTheme.sage)
                    VStack(alignment: .leading, spacing: 0.5) {
                        Text("Life Tracker")
                            .font(.system(size: 13.5, weight: .semibold, design: .serif))
                            .foregroundStyle(WidgetTheme.linen)
                        Text(ResetRules.formatHumanDate(entry.data.lastReset.daily))
                            .font(.system(size: 10, design: .rounded))
                            .foregroundStyle(WidgetTheme.eucalyptus)
                    }
                    Spacer()
                    HStack(spacing: 3) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(streak > 0 ? WidgetTheme.amber : WidgetTheme.bark)
                        Text("\(streak)d")
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                            .foregroundStyle(streak > 0 ? WidgetTheme.amber : WidgetTheme.eucalyptus)
                    }
                    .padding(.horizontal, 7.5)
                    .padding(.vertical, 3)
                    .background(WidgetTheme.card)
                    .clipShape(Capsule())

                    Text("\(completedCount)/\(dailyItems.count)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(WidgetTheme.sage)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(WidgetTheme.card)
                        Capsule()
                            .fill(WidgetTheme.sage)
                            .frame(width: max(0, geo.size.width * ratio))
                    }
                }
                .frame(height: 5)
            }

            VStack(spacing: 4) {
                ForEach(dailyItems.prefix(10)) { item in
                    let itemStreak = item.displayStreak
                    Button(intent: ToggleHabitIntent(habitId: item.id)) {
                        HStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(item.done ? WidgetTheme.sage : WidgetTheme.bg)
                                    .frame(width: 15, height: 15)
                                    .overlay(
                                        Circle()
                                            .stroke(item.done ? WidgetTheme.sage : WidgetTheme.bark, lineWidth: 1)
                                    )
                                if item.done {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 8.5, weight: .bold))
                                        .foregroundStyle(WidgetTheme.bg)
                                }
                            }

                            Text(item.label)
                                .font(.system(size: 11.5, weight: .medium, design: .rounded))
                                .foregroundStyle(item.done ? WidgetTheme.eucalyptus : WidgetTheme.linen)
                                .lineLimit(1)

                            Spacer()

                            HStack(spacing: 2.5) {
                                Image(systemName: "flame.fill")
                                    .font(.system(size: 8.5))
                                    .foregroundStyle(itemStreak > 0 ? WidgetTheme.amber : WidgetTheme.bark.opacity(0.75))
                                Text("\(itemStreak)d")
                                    .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                                    .foregroundStyle(itemStreak > 0 ? WidgetTheme.amber : WidgetTheme.bark)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(itemStreak > 0 ? WidgetTheme.amber.opacity(0.12) : WidgetTheme.bg.opacity(0.5))
                            .clipShape(Capsule())
                        }
                        .padding(.horizontal, 8.5)
                        .padding(.vertical, 4.5)
                        .background(item.done ? WidgetTheme.cardDone : WidgetTheme.card)
                        .overlay(
                            RoundedRectangle(cornerRadius: 9)
                                .stroke(item.done ? WidgetTheme.sage.opacity(0.32) : WidgetTheme.borderSubtle, lineWidth: 0.75)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(2)
    }
}

struct LifeTrackerWidget: Widget {
    let kind: String = "LifeTrackerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LifeTrackerProvider()) { entry in
            LifeTrackerWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Life Tracker")
        .description("Tend to today's habits with an organic rhythm and individual streaks.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

@main
struct LifeTrackerWidgetBundle: WidgetBundle {
    var body: some Widget {
        LifeTrackerWidget()
    }
}
