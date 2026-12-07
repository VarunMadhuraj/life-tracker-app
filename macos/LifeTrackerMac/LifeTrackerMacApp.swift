import SwiftUI

@main
struct LifeTrackerMacApp: App {
    @StateObject private var viewModel = TrackerViewModel()

    var body: some Scene {
        MenuBarExtra {
            MenuBarContentView(viewModel: viewModel)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: viewModel.dailyCompleted == viewModel.dailyTotal && viewModel.dailyTotal > 0
                    ? "checkmark.square.fill"
                    : "checkmark.square")
                Text("\(viewModel.dailyCompleted)/\(viewModel.dailyTotal)")
                    .monospacedDigit()
            }
        }
        .menuBarExtraStyle(.window)
    }
}
