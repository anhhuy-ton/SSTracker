import Foundation
import Observation
import ReinstallReminder

@Observable
public final class SettingsViewModel {
    private var info: InstallInfo
    private var now = Date.now

    @ObservationIgnored private let loadInfo: () -> InstallInfo

    public convenience init() {
        self.init(loadInfo: InstallInfo.current)
    }

    init(loadInfo: @escaping () -> InstallInfo) {
        self.loadInfo = loadInfo
        info = loadInfo()
    }

    /// Keeps the days left right when the app is opened again on another day.
    func refresh(at date: Date = .now) {
        info = loadInfo()
        now = date
    }

    var hasExpiry: Bool { info.expiry != nil }

    var installed: String { text(for: info.installed, missing: "Unknown") }
    var validUntil: String { text(for: info.expiry, missing: "No expiry date") }

    var timeLeft: String {
        guard hasExpiry else { return "Unlimited" }
        return switch info.daysLeft(from: now) {
        case nil: "Expired"
        case 0: "Expires today"
        case 1: "1 day"
        case let days?: "\(days) days"
        }
    }

    private func text(for date: Date?, missing: String) -> String {
        date?.formatted(date: .abbreviated, time: .shortened) ?? missing
    }
}
