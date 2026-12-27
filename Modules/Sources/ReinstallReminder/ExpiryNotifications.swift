import Foundation
import UserNotifications

/// A notification every evening with the days left until this install expires.
///
/// An expired app can't run, so the evenings are scheduled ahead, each with its own text.
public enum ExpiryNotifications {
    struct Reminder: Equatable {
        let date: Date
        let title: String
        let body: String
    }

    static let hour = 19
    /// iOS keeps 64 scheduled notifications per app, and places use up to 20 of them.
    static let maxScheduled = 30
    private static let requestIDPrefix = "install-expiry-"

    /// Makes the scheduled evenings match this install. Call it whenever the app opens,
    /// since installing again moves the expiry date.
    public static func refresh() async {
        let center = UNUserNotificationCenter.current()
        let expiry = InstallExpiry.current()
        if expiry != nil {
            // Only asks the first time. If the answer is no, iOS just doesn't show the reminders.
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
        }
        let requests = expiry.map { reminders(until: $0, from: .now).map { makeRequest(for: $0) } } ?? []

        let wanted = Set(requests.map(\.identifier))
        let outdated = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(requestIDPrefix) && !wanted.contains($0) }
        center.removePendingNotificationRequests(withIdentifiers: outdated)
        // Adding a request replaces the one already scheduled for that evening.
        for request in requests { try? await center.add(request) }
    }

    /// Every evening from now until the first one after the expiry, which says it has expired.
    static func reminders(until expiry: Date, from now: Date, calendar: Calendar = .current) -> [Reminder] {
        var reminders: [Reminder] = []
        var last = now
        while reminders.count < maxScheduled,
              let evening = calendar.nextDate(
                  after: last, matching: DateComponents(hour: hour, minute: 0), matchingPolicy: .nextTime
              ) {
            reminders.append(reminder(on: evening, expiry: expiry, calendar: calendar))
            if evening >= expiry { break }
            last = evening
        }
        return reminders
    }

    private static func reminder(on date: Date, expiry: Date, calendar: Calendar) -> Reminder {
        guard let days = InstallExpiry.daysLeft(until: expiry, from: date, calendar: calendar) else {
            return Reminder(date: date, title: "SSTracker has expired", body: "Install it again from Xcode to keep using it.")
        }
        let title = switch days {
        case 0: "SSTracker expires today"
        case 1: "SSTracker expires tomorrow"
        default: "SSTracker expires in \(days) days"
        }
        let day = expiry.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        let time = expiry.formatted(date: .omitted, time: .shortened)
        return Reminder(date: date, title: title, body: "Install it again from Xcode before \(day) at \(time).")
    }

    /// One identifier per day, so the same evening is never scheduled twice.
    static func makeRequest(for reminder: Reminder, calendar: Calendar = .current) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.body
        content.sound = .default

        let date = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
        let id = "\(requestIDPrefix)\(date.year ?? 0)-\(date.month ?? 0)-\(date.day ?? 0)"
        return UNNotificationRequest(
            identifier: id,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: date, repeats: false)
        )
    }
}
