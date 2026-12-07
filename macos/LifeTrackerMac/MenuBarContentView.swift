import AppKit
import SwiftUI

extension Color {
    static let forestBg = Color(red: 18 / 255, green: 21 / 255, blue: 18 / 255)
    static let mossCard = Color(red: 26 / 255, green: 30 / 255, blue: 26 / 255)
    static let mossDone = Color(red: 30 / 255, green: 38 / 255, blue: 31 / 255)
    static let sageAccent = Color(red: 126 / 255, green: 193 / 255, blue: 138 / 255)
    static let amberWarm = Color(red: 229 / 255, green: 169 / 255, blue: 109 / 255)
    static let linenText = Color(red: 242 / 255, green: 237 / 255, blue: 228 / 255)
    static let eucalyptusMuted = Color(red: 156 / 255, green: 163 / 255, blue: 150 / 255)
    static let barkMuted = Color(red: 110 / 255, green: 117 / 255, blue: 106 / 255)
    static let coralSoft = Color(red: 234 / 255, green: 177 / 255, blue: 169 / 255)
    static let borderSubtle = Color(red: 242 / 255, green: 237 / 255, blue: 228 / 255).opacity(0.08)
}

struct MenuBarContentView: View {
    @ObservedObject var viewModel: TrackerViewModel

    var body: some View {
        VStack(spacing: 12) {
            headerBar

            if viewModel.showSettings {
                SettingsView(viewModel: viewModel)
            } else {
                progressCard
                tabPicker
                habitList
                footerBar
            }
        }
        .padding(14)
        .frame(width: 370, height: 520)
        .background(
            ZStack {
                Color.forestBg
                RadialGradient(
                    colors: [Color.sageAccent.opacity(0.11), Color.clear],
                    center: .topLeading,
                    startRadius: 10,
                    endRadius: 240
                )
            }
        )
    }

    private var headerBar: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 11)
                    .fill(Color.sageAccent.opacity(0.14))
                    .frame(width: 34, height: 34)
                    .overlay(
                        RoundedRectangle(cornerRadius: 11)
                            .stroke(Color.sageAccent.opacity(0.28), lineWidth: 1)
                    )
                Image(systemName: "leaf.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.sageAccent)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text("Life Tracker")
                    .font(.system(size: 15.5, weight: .semibold, design: .serif))
                    .foregroundStyle(Color.linenText)
                Text("\(ResetRules.timeGreeting()) · \(ResetRules.formatHumanDate(viewModel.data.lastReset.daily))")
                    .font(.system(size: 10.5, design: .rounded))
                    .foregroundStyle(Color.eucalyptusMuted)
                    .lineLimit(1)
            }

            Spacer()

            syncPill

            Button {
                Task { await viewModel.refreshFromGitHub() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.eucalyptusMuted)
                    .frame(width: 26, height: 26)
                    .background(Color.mossCard)
                    .overlay(Circle().stroke(Color.borderSubtle, lineWidth: 1))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .help("Sync with GitHub")

            Button {
                viewModel.showSettings.toggle()
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(viewModel.showSettings ? Color.sageAccent : Color.eucalyptusMuted)
                    .frame(width: 26, height: 26)
                    .background(Color.mossCard)
                    .overlay(Circle().stroke(Color.borderSubtle, lineWidth: 1))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .help("Sync Settings")
        }
    }

    @ViewBuilder
    private var syncPill: some View {
        switch viewModel.syncStatus {
        case .syncing:
            Text("Saving")
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(Color.sageAccent)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Color.sageAccent.opacity(0.12))
                .overlay(Capsule().stroke(Color.sageAccent.opacity(0.3), lineWidth: 1))
                .clipShape(Capsule())
        case .synced:
            Text("Saved ✓")
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(Color.sageAccent)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Color.sageAccent.opacity(0.12))
                .overlay(Capsule().stroke(Color.sageAccent.opacity(0.28), lineWidth: 1))
                .clipShape(Capsule())
        case .error(let msg):
            Button {
                Task { await viewModel.refreshFromGitHub() }
            } label: {
                Text("Retry")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.coralSoft)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Color.coralSoft.opacity(0.12))
                    .overlay(Capsule().stroke(Color.coralSoft.opacity(0.35), lineWidth: 1))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .help(msg)
        case .idle:
            Text("Local")
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(Color.eucalyptusMuted)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Color.mossCard)
                .overlay(Capsule().stroke(Color.borderSubtle, lineWidth: 1))
                .clipShape(Capsule())
        }
    }

    private var progressCard: some View {
        let completed = viewModel.dailyCompleted
        let total = max(viewModel.dailyTotal, 1)
        let ratio = Double(completed) / Double(total)
        let pct = Int((ratio * 100).rounded())

        return VStack(spacing: 11) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .stroke(Color.linenText.opacity(0.08), lineWidth: 4.5)
                    Circle()
                        .trim(from: 0, to: ratio)
                        .stroke(Color.sageAccent, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.35), value: ratio)
                    Text("\(pct)%")
                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.linenText)
                }
                .frame(width: 46, height: 46)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Today's Rhythm")
                        .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.eucalyptusMuted)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(completed)")
                            .font(.system(size: 20, weight: .semibold, design: .serif))
                            .foregroundStyle(Color.linenText)
                        Text("of \(viewModel.dailyTotal)")
                            .font(.system(size: 13, design: .serif))
                            .foregroundStyle(Color.barkMuted)
                    }
                }

                Spacer()

                HStack(spacing: 5) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(viewModel.streak > 0 ? Color.amberWarm : Color.barkMuted)
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("\(viewModel.streak)d")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.linenText)
                        Text("full day")
                            .font(.system(size: 9, design: .rounded))
                            .foregroundStyle(Color.eucalyptusMuted)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(viewModel.streak > 0 ? Color.amberWarm.opacity(0.12) : Color.forestBg.opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(viewModel.streak > 0 ? Color.amberWarm.opacity(0.3) : Color.borderSubtle, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.forestBg)
                    Capsule()
                        .fill(Color.sageAccent)
                        .frame(width: max(0, geo.size.width * ratio))
                }
            }
            .frame(height: 6)
        }
        .padding(13)
        .background(Color.mossCard)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.borderSubtle, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var tabPicker: some View {
        HStack(spacing: 4) {
            ForEach(HabitCategory.allCases, id: \.self) { category in
                let list = viewModel.data.habits[category]
                let doneCount = list.filter(\.done).count
                let isSelected = viewModel.activeTab == category

                Button {
                    viewModel.activeTab = category
                } label: {
                    VStack(spacing: 1) {
                        Text(category.tabTitle)
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .lineLimit(1)
                        Text("\(doneCount)/\(list.count)")
                            .font(.system(size: 9, design: .rounded))
                            .opacity(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .foregroundStyle(isSelected ? Color.forestBg : Color.eucalyptusMuted)
                    .background(isSelected ? Color.sageAccent : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color.mossCard)
        .overlay(
            RoundedRectangle(cornerRadius: 13)
                .stroke(Color.borderSubtle, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 13))
    }

    private var habitList: some View {
        let category = viewModel.activeTab
        let items = viewModel.data.habits[category]

        return ScrollView {
            LazyVStack(spacing: 7) {
                ForEach(items) { item in
                    let streakCount = item.displayStreak

                    Button {
                        viewModel.toggleHabit(id: item.id)
                    } label: {
                        HStack(spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(item.done ? Color.sageAccent : Color.forestBg.opacity(0.7))
                                    .frame(width: 20, height: 20)
                                    .overlay(
                                        Circle()
                                            .stroke(item.done ? Color.sageAccent : Color.barkMuted.opacity(0.65), lineWidth: 1.5)
                                    )
                                if item.done {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(Color.forestBg)
                                }
                            }

                            Text(item.label)
                                .font(.system(size: 12.5, weight: .medium, design: .rounded))
                                .foregroundStyle(item.done ? Color.eucalyptusMuted : Color.linenText)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .lineLimit(2)

                            if category == .yearly {
                                Text(item.done ? "Achieved" : "2027")
                                    .font(.system(size: 10, weight: .medium, design: .rounded))
                                    .foregroundStyle(item.done ? Color.sageAccent : Color.barkMuted)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3.5)
                                    .background(item.done ? Color.sageAccent.opacity(0.14) : Color.forestBg.opacity(0.65))
                                    .clipShape(Capsule())
                            } else {
                                HStack(spacing: 3) {
                                    Image(systemName: "flame.fill")
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(
                                            streakCount > 0 && item.done
                                                ? Color.amberWarm
                                                : (streakCount > 0 ? Color.amberWarm.opacity(0.75) : Color.barkMuted.opacity(0.75))
                                        )
                                    Text("\(streakCount)\(category.streakUnit)")
                                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                                        .foregroundStyle(
                                            streakCount > 0 ? Color.amberWarm : Color.barkMuted
                                        )
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3.5)
                                .background(
                                    streakCount > 0 && item.done
                                        ? Color.amberWarm.opacity(0.15)
                                        : (streakCount > 0 ? Color.amberWarm.opacity(0.08) : Color.forestBg.opacity(0.55))
                                )
                                .overlay(
                                    Capsule().stroke(
                                        streakCount > 0 ? Color.amberWarm.opacity(0.28) : Color.borderSubtle,
                                        lineWidth: 0.75
                                    )
                                )
                                .clipShape(Capsule())
                            }
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 9.5)
                        .background(item.done ? Color.mossDone : Color.mossCard)
                        .overlay(
                            RoundedRectangle(cornerRadius: 13)
                                .stroke(
                                    item.done ? Color.sageAccent.opacity(0.32) : Color.borderSubtle,
                                    lineWidth: 1
                                )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 13))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var footerBar: some View {
        HStack {
            Text("Fresh day starts at 8:00 AM")
                .font(.system(size: 10, design: .rounded))
                .foregroundStyle(Color.barkMuted)

            Spacer()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .font(.system(size: 10, weight: .medium, design: .rounded))
            .foregroundStyle(Color.barkMuted)
        }
        .padding(.top, 2)
    }
}
