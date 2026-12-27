import Foundation
import Testing
@testable import AppSettings
import ReinstallReminder

@MainActor
struct SettingsViewModelTests {
    private func date(_ day: Int, _ hour: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    @Test func countsDownToTheExpiry() {
        let info = InstallInfo(installed: date(22, 21), expiry: date(29, 21))
        let viewModel = SettingsViewModel { info }
        let shown = [date(22, 22), date(28, 9), date(29, 9), date(29, 22)].map {
            viewModel.refresh(at: $0)
            return viewModel.timeLeft
        }
        #expect(shown == ["7 days", "1 day", "Expires today", "Expired"])
    }

    @Test func explainsMissingDates() {
        let viewModel = SettingsViewModel { InstallInfo(installed: nil, expiry: nil) }
        #expect(!viewModel.hasExpiry)
        #expect(viewModel.installed == "Unknown")
        #expect(viewModel.validUntil == "No expiry date")
        #expect(viewModel.timeLeft == "Unlimited")
    }
}
