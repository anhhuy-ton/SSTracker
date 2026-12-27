import AtlasDesign
import SwiftUI
import Tracking

/// Every saved place, each with its own switch.
struct DestinationList: View {
    let destinations: [Destination]
    /// The line under each place's name.
    let detail: (Destination) -> String
    let onSelect: (Destination) -> Void
    let onToggle: (Destination, Bool) -> Void

    @Environment(\.adTheme) private var theme
    @ScaledMetric private var maxListHeight = 230

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.small) {
            ADText("Your Places", style: .title3)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(destinations) { destination in
                        if destination.id != destinations.first?.id { Divider() }
                        row(for: destination)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            // As tall as its rows, until it would cover too much of the map.
            .frame(maxHeight: maxListHeight)
            .fixedSize(horizontal: false, vertical: true)
            ADText("Tap the map or search to add another. Hold a pin to move it.",
                   style: .footnote, color: \.secondaryLabel)
        }
    }

    private func row(for destination: Destination) -> some View {
        HStack {
            Button { onSelect(destination) } label: {
                VStack(alignment: .leading, spacing: 2) {
                    ADText(verbatim: destination.name, style: .headline)
                        .lineLimit(1)
                    ADText(verbatim: detail(destination), style: .subheadline, color: \.secondaryLabel)
                }
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows this place on the map")
            Toggle("Alert for \(destination.name)", isOn: Binding(
                get: { destination.isOn },
                set: { onToggle(destination, $0) }
            ))
            .labelsHidden()
            // Keeps the switch clear of the scroll view's clipped edge.
            .padding(.trailing, 2)
        }
    }
}
