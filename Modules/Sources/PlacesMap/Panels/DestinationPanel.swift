import AtlasDesign
import SwiftUI
import Tracking

/// Shown for the saved place the user picked.
struct DestinationPanel: View {
    let destination: Destination
    let detail: String?
    @Binding var isOn: Bool
    let onClose: () -> Void
    let onEdit: () -> Void
    let onRemove: () -> Void

    @Environment(\.adTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.medium) {
            HStack {
                ADText(verbatim: destination.name, style: .title3)
                    .lineLimit(2)
                Spacer()
                Menu {
                    Button("Edit", systemImage: "pencil", action: onEdit)
                    Button("Remove", systemImage: "trash", role: .destructive, action: onRemove)
                } label: {
                    PanelIcon(title: "Options", systemImage: "ellipsis")
                }
                Button(action: onClose) {
                    PanelIcon(title: "Show all places", systemImage: "xmark")
                }
            }
            if let message = destination.message {
                Label(message, systemImage: "text.bubble")
                    .adTextStyle(.subheadline)
                    .lineLimit(3)
            }
            Toggle("Alert within \(destination.radius.formattedDistance)", isOn: $isOn)
            if let detail {
                ADText(verbatim: detail, style: .subheadline, color: \.secondaryLabel)
            }
        }
    }
}
