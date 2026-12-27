import AtlasDesign
import SwiftUI

public struct SettingsView: View {
    private let viewModel: SettingsViewModel
    /// Symbols differ in width, so this keeps the titles in line.
    @ScaledMetric private var iconWidth = 24
    @Environment(\.scenePhase) private var scenePhase

    public init(viewModel: SettingsViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        NavigationStack {
            List {
                Section {
                    row("Installed", value: viewModel.installed, systemImage: "arrow.down.app.fill")
                    row("Valid until", value: viewModel.validUntil, systemImage: "calendar")
                    row("Time left", value: viewModel.timeLeft, systemImage: "hourglass")
                } header: {
                    Text("This Install")
                } footer: {
                    Text(viewModel.hasExpiry
                        ? "After this date the app stops opening until you install it again from Xcode. You'll get a reminder every day at 7 pm."
                        : "This build has no expiry date, so there are no daily reminders.")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Settings")
        }
        .onAppear { viewModel.refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { viewModel.refresh() }
        }
    }

    private func row(_ title: LocalizedStringKey, value: String, systemImage: String) -> some View {
        ADListRow(title, accessory: .value("\(value)")) {
            ADIcon(systemName: systemImage, textStyle: .body, color: \.tint)
                .frame(width: iconWidth)
        }
    }
}
