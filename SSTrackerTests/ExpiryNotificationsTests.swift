import Foundation
import Testing
import UserNotifications
@testable import ReinstallReminder

struct ExpiryNotificationsTests {
    private let calendar = Calendar.current

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    @Test func remindsEveryEveningAndOnceAfterTheExpiry() {
        let reminders = ExpiryNotifications.reminders(until: date(29, 15), from: date(26, 9))
        #expect(reminders.map(\.date) == [date(26, 19), date(27, 19), date(28, 19), date(29, 19)])
        #expect(reminders.map(\.title) == [
            "SSTracker expires in 3 days",
            "SSTracker expires in 2 days",
            "SSTracker expires tomorrow",
            "SSTracker has expired",
        ])
    }

    @Test func saysTodayWhenItExpiresLaterThatEvening() {
        let reminders = ExpiryNotifications.reminders(until: date(29, 21), from: date(29, 9))
        #expect(reminders.map(\.title) == ["SSTracker expires today", "SSTracker has expired"])
    }

    @Test func skipsTodayOnceTheHourHasPassed() {
        let reminders = ExpiryNotifications.reminders(until: date(29, 15), from: date(26, 19, 30))
        #expect(reminders.first?.date == date(27, 19))
    }

    @Test func leavesRoomForPlaceAlerts() {
        let nextYear = calendar.date(byAdding: .year, value: 1, to: date(1, 9))!
        #expect(ExpiryNotifications.reminders(until: nextYear, from: date(1, 9)).count == 30)
    }

    @Test func requestFiresOnceAtSeven() throws {
        let reminder = try #require(ExpiryNotifications.reminders(until: date(29, 15), from: date(26, 9)).first)
        let request = ExpiryNotifications.makeRequest(for: reminder)
        let trigger = try #require(request.trigger as? UNCalendarNotificationTrigger)
        #expect(request.identifier == "install-expiry-2026-12-26")
        #expect(trigger.dateComponents.day == 26)
        #expect(trigger.dateComponents.hour == 19)
        #expect(!trigger.repeats)
    }
}
