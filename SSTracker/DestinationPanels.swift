import CoreLocation
import SwiftUI

/// Shown while choosing or editing a place, before it's saved.
struct DraftPanel: View {
    @Binding var draft: Destination
    let onCancel: () -> Void
    let onSave: () -> Void

    private var trimmedName: String { draft.name.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                TextField("Name", text: $draft.name)
                    .font(.title3.bold())
                    .submitLabel(.done)
                    .accessibilityIdentifier("destinationName")
                Button(action: onCancel) {
                    PanelIcon(title: "Cancel", systemImage: "xmark")
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Message")
                TextField("Optional, e.g. Buy milk", text: Binding(
                    get: { draft.message ?? "" },
                    set: { draft.message = $0.isEmpty ? nil : $0 }
                ))
                .padding(10)
                .background(.fill.tertiary, in: .rect(cornerRadius: 10))
                .submitLabel(.done)
                .accessibilityLabel("Notification message")
            }
            VStack(alignment: .leading, spacing: 4) {
                LabeledContent("Alert me within") {
                    Text(draft.radius.formattedDistance).monospacedDigit()
                }
                Slider(value: $draft.radius, in: Destination.radiusRange, step: 50) {
                    Text("Alert distance")
                }
                .accessibilityValue(draft.radius.formattedDistance)
            }
            Button(action: onSave) {
                Text("Notify Me Here").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(trimmedName.isEmpty)
        }
    }
}

/// Every saved place, each with its own switch.
struct DestinationList: View {
    let destinations: [Destination]
    let userLocation: CLLocation?
    let onSelect: (Destination) -> Void
    let onToggle: (Destination, Bool) -> Void

    @ScaledMetric private var maxListHeight = 230

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Your Places").font(.title3.bold())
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
            Text("Tap the map or search to add another. Hold a pin to move it.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func row(for destination: Destination) -> some View {
        HStack {
            Button { onSelect(destination) } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(destination.name)
                        .font(.headline)
                        .lineLimit(1)
                    Text(detail(for: destination))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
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

    private func detail(for destination: Destination) -> String {
        guard let userLocation else { return "Within \(destination.radius.formattedDistance)" }
        let distance = destination.distance(from: userLocation)
        return distance > destination.radius ? "\(distance.formattedDistance) away" : "You're here now"
    }
}

/// Shown for the saved place the user picked.
struct DestinationPanel: View {
    let destination: Destination
    let userLocation: CLLocation?
    @Binding var isOn: Bool
    let onClose: () -> Void
    let onEdit: () -> Void
    let onRemove: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(destination.name)
                    .font(.title3.bold())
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
                    .font(.subheadline)
                    .lineLimit(3)
            }
            Toggle("Alert within \(destination.radius.formattedDistance)", isOn: $isOn)
            if let detail {
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var detail: String? {
        guard let userLocation else { return nil }
        let distance = destination.distance(from: userLocation)
        if distance > destination.radius { return "\(distance.formattedDistance) away" }
        return isOn
            ? "You're already here. You'll be alerted the next time you arrive."
            : "You're here now."
    }
}

struct PermissionWarning: View {
    let message: String
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline)
                .symbolRenderingMode(.multicolor)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .font(.subheadline.bold())
        }
    }
}

/// An icon whose whole 44-point square responds to touch, not just the glyph.
private struct PanelIcon: View {
    let title: String
    let systemImage: String

    var body: some View {
        Label(title, systemImage: systemImage)
            .labelStyle(.iconOnly)
            .frame(width: 44, height: 44)
            .contentShape(.rect)
    }
}
