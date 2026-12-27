import AppTheme
import AtlasDesign
import SwiftUI
import WidgetKit

struct InstallExpiryEntry: TimelineEntry {
    let date: Date
    let expiry: Date?

    var daysLeft: Int? {
        expiry.flatMap { InstallExpiry.daysLeft(until: $0, from: date) }
    }
}

struct InstallExpiryProvider: TimelineProvider {
    func placeholder(in context: Context) -> InstallExpiryEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (InstallExpiryEntry) -> Void) {
        let expiry = InstallExpiry.current()
        completion(context.isPreview && expiry == nil ? .sample : InstallExpiryEntry(date: .now, expiry: expiry))
    }

    /// The widget can't run once the install has expired, so the whole countdown,
    /// including its "Expired" state, is handed to the system up front.
    func getTimeline(in context: Context, completion: @escaping (Timeline<InstallExpiryEntry>) -> Void) {
        let now = Date.now
        let expiry = InstallExpiry.current()
        let dates = expiry.map { InstallExpiry.updateDates(until: $0, from: now) } ?? [now]
        completion(Timeline(entries: dates.map { InstallExpiryEntry(date: $0, expiry: expiry) }, policy: .never))
    }
}

extension InstallExpiryEntry {
    static var sample: InstallExpiryEntry {
        InstallExpiryEntry(date: .now, expiry: Calendar.current.date(byAdding: .day, value: 7, to: .now))
    }
}

struct InstallExpiryView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.adColors) private var colors
    let entry: InstallExpiryEntry

    var body: some View {
        if family == .accessoryCircular { circular } else { small }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("Reinstall", systemImage: "arrow.down.app.fill")
                .adTextStyle(.subheadline, weight: .semibold)
                .adForeground(\.secondaryLabel)
            Spacer(minLength: 0)
            Text(headline)
                .font(.system(size: 52, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            ADText(verbatim: caption, style: .footnote, color: \.secondaryLabel)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                if let days = entry.daysLeft {
                    Text(days, format: .number).adTextStyle(.title2)
                    Text(days == 1 ? "day" : "days").adTextStyle(.caption2)
                } else {
                    Image(systemName: entry.expiry == nil ? "infinity" : "arrow.down.app.fill").font(.title2)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Reinstall SSTracker: \(headline), \(caption)")
    }

    private var headline: String {
        guard entry.expiry != nil else { return "–" }
        guard let days = entry.daysLeft else { return "Expired" }
        return days == 0 ? "Today" : "\(days)"
    }

    private var caption: String {
        guard let expiry = entry.expiry else { return "No expiry date in this build" }
        guard let days = entry.daysLeft else { return "Install again from Xcode" }
        if days == 0 { return "Stops at \(expiry.formatted(date: .omitted, time: .shortened))" }
        let date = expiry.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        return "\(days == 1 ? "day" : "days") left, until \(date)"
    }

    private var tint: Color {
        guard entry.expiry != nil else { return colors.secondaryLabel }
        guard let days = entry.daysLeft, days > 0 else { return colors.destructive }
        return days <= 2 ? colors.warning : colors.label
    }
}

public struct ReinstallReminderWidget: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: "InstallExpiry", provider: InstallExpiryProvider()) { entry in
            InstallExpiryView(entry: entry)
                .appTheme()
                .containerBackground(.black, for: .widget)
                // Midnight is always dark, whatever the Home Screen is set to.
                .environment(\.colorScheme, .dark)
        }
        .configurationDisplayName("Reinstall Reminder")
        .description("Days left before SSTracker has to be installed again.")
        .supportedFamilies([.systemSmall, .accessoryCircular])
    }
}
