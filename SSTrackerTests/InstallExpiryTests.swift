import Foundation
import Testing
@testable import ReinstallReminder

struct InstallExpiryTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!
        return calendar
    }()

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    @Test func readsExpiryFromSignedProfile() throws {
        let plist = try PropertyListSerialization.data(
            fromPropertyList: ["ExpirationDate": date(29, 21)], format: .xml, options: 0
        )
        let profile = Data([0x30, 0x82, 0xFF]) + plist + Data([0x00, 0xA0, 0xFF])
        #expect(InstallExpiry.expirationDate(inProfile: profile) == date(29, 21))
    }

    @Test func ignoresUnreadableProfile() {
        #expect(InstallExpiry.expirationDate(inProfile: Data("nope".utf8)) == nil)
    }

    @Test func countsCalendarDays() {
        let expiry = date(29, 21)
        #expect(InstallExpiry.daysLeft(until: expiry, from: date(22, 23), calendar: calendar) == 7)
        #expect(InstallExpiry.daysLeft(until: expiry, from: date(28, 23, 59), calendar: calendar) == 1)
        #expect(InstallExpiry.daysLeft(until: expiry, from: date(29, 0), calendar: calendar) == 0)
        #expect(InstallExpiry.daysLeft(until: expiry, from: expiry, calendar: calendar) == nil)
    }

    @Test func updatesAtEachMidnightAndAtExpiry() {
        let now = date(27, 10)
        #expect(InstallExpiry.updateDates(until: date(29, 21), from: now, calendar: calendar)
            == [now, date(28, 0), date(29, 0), date(29, 21)])
        #expect(InstallExpiry.updateDates(until: date(26, 21), from: now, calendar: calendar) == [now])
    }
}
