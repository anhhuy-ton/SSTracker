import Foundation

/// When this install stops opening. Apps signed without a paid membership last 7 days.
enum InstallExpiry {
    /// The earliest expiry of the widget's and the app's provisioning profiles.
    /// Nil where there is no profile, such as in the simulator.
    static func current() -> Date? {
        // The widget runs from SSTracker.app/PlugIns/SSTrackerWidget.appex.
        let running = Bundle.main.bundleURL
        let app = running.pathExtension == "appex"
            ? running.deletingLastPathComponent().deletingLastPathComponent()
            : running
        return [app, app.appending(path: "PlugIns/SSTrackerWidget.appex")]
            .compactMap { try? Data(contentsOf: $0.appending(path: "embedded.mobileprovision")) }
            .compactMap(expirationDate(inProfile:))
            .min()
    }

    /// A profile is a signed container with a readable property list inside.
    static func expirationDate(inProfile data: Data) -> Date? {
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex),
              let plist = try? PropertyListSerialization.propertyList(
                  from: data[start.lowerBound..<end.upperBound], format: nil
              ) as? [String: Any]
        else { return nil }
        return plist["ExpirationDate"] as? Date
    }

    /// Calendar days until the expiry: 0 on the day itself, nil once it has passed.
    static func daysLeft(until expiry: Date, from now: Date, calendar: Calendar = .current) -> Int? {
        guard now < expiry else { return nil }
        return calendar.dateComponents(
            [.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: expiry)
        ).day
    }

    /// Every moment the countdown changes: now, each midnight, then the expiry itself.
    static func updateDates(until expiry: Date, from now: Date, calendar: Calendar = .current) -> [Date] {
        var dates = [now]
        var day = calendar.startOfDay(for: now)
        while let next = calendar.date(byAdding: .day, value: 1, to: day), next < expiry {
            dates.append(next)
            day = next
        }
        if expiry > now { dates.append(expiry) }
        return dates
    }
}
