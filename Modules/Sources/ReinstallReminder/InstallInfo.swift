import Foundation

/// When this copy of the app was installed, and when it stops opening.
public struct InstallInfo: Equatable, Sendable {
    public let installed: Date?
    /// Nil where there is no provisioning profile, such as in the simulator.
    public let expiry: Date?

    public init(installed: Date?, expiry: Date?) {
        self.installed = installed
        self.expiry = expiry
    }

    /// Call this from the app, not the widget.
    public static func current() -> InstallInfo {
        InstallInfo(installed: installDate(), expiry: InstallExpiry.current())
    }

    /// Calendar days until the expiry: 0 on the day itself, nil once it has passed.
    public func daysLeft(from now: Date, calendar: Calendar = .current) -> Int? {
        expiry.flatMap { InstallExpiry.daysLeft(until: $0, from: now, calendar: calendar) }
    }

    /// iOS makes a new folder around the app each time it's installed. The app itself can keep
    /// the date it was built, so it's only the fallback.
    private static func installDate() -> Date? {
        let app = Bundle.main.bundleURL
        return [app.deletingLastPathComponent(), app].lazy
            .compactMap { try? $0.resourceValues(forKeys: [.creationDateKey]).creationDate }
            .first
    }
}
