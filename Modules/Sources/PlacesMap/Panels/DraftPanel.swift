import AtlasDesign
import SwiftUI
import Tracking

/// Shown while choosing or editing a place, before it's saved.
struct DraftPanel: View {
    @Binding var draft: Destination
    let canSave: Bool
    let onCancel: () -> Void
    let onSave: () -> Void

    @Environment(\.adTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.medium) {
            HStack {
                TextField("Name", text: $draft.name)
                    .adTextStyle(.title3)
                    .submitLabel(.done)
                    .accessibilityIdentifier("destinationName")
                Button(action: onCancel) {
                    PanelIcon(title: "Cancel", systemImage: "xmark")
                }
            }
            ADTextField("Notification message", text: Binding(
                get: { draft.message ?? "" },
                set: { draft.message = $0.isEmpty ? nil : $0 }
            ), placeholder: "Optional, e.g. Buy milk")
            .submitLabel(.done)
            VStack(alignment: .leading, spacing: theme.spacing.extraSmall) {
                LabeledContent {
                    ADText(verbatim: draft.radius.formattedDistance, color: \.secondaryLabel).monospacedDigit()
                } label: {
                    ADText("Alert me within")
                }
                Slider(value: $draft.radius, in: Destination.radiusRange, step: 50) {
                    Text("Alert distance")
                }
                .accessibilityValue(draft.radius.formattedDistance)
            }
            ADButton("Notify Me Here", isFullWidth: true, action: onSave)
                .controlSize(.large)
                .disabled(!canSave)
        }
    }
}
