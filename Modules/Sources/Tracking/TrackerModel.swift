import CoreLocation
import Foundation
import Observation

@Observable
public final class TrackerModel {
    /// iOS monitors at most 20 regions per app, so only this many alerts can be on at once.
    static let maxActiveAlerts = 20

    public private(set) var destinations: [Destination]
    public private(set) var notificationsAllowed = true
    public var errorMessage: String?

    @ObservationIgnored private let alerts: any ProximityAlertScheduling
    @ObservationIgnored private let defaults: UserDefaults
    private static let storageKey = "destinations"
    /// Where the app kept its only place before it supported several.
    private static let legacyStorageKey = "destination"

    public convenience init() {
        self.init(alerts: ProximityAlerts(), defaults: .standard)
    }

    init(alerts: any ProximityAlertScheduling, defaults: UserDefaults) {
        self.alerts = alerts
        self.defaults = defaults
        destinations = defaults.data(forKey: Self.storageKey)
            .flatMap { try? JSONDecoder().decode([Destination].self, from: $0) } ?? []
        migrateSingleDestination()
    }

    public func destination(id: Destination.ID?) -> Destination? {
        destinations.first { $0.id == id }
    }

    /// Adds a new place, or updates the saved one with the same ID.
    public func save(_ destination: Destination, locationAllowed: Bool) async {
        var destination = destination
        if destination.isOn && !hasRoom(for: destination.id) {
            destination.isOn = false
            errorMessage = "\(destination.name) was saved with its alert off. \(Self.limitMessage)"
        }
        if let index = destinations.firstIndex(where: { $0.id == destination.id }) {
            destinations[index] = destination
        } else {
            destinations.append(destination)
        }
        store()
        // Drop the old geofence so it can't outlive the place it was made for.
        alerts.cancel([destination.id])
        // Don't warn while the permission prompt is still waiting for an answer.
        notificationsAllowed = true
        do {
            _ = try await alerts.requestPermission()
        } catch {
            errorMessage = error.localizedDescription
        }
        await refresh(locationAllowed: locationAllowed)
    }

    public func setOn(_ isOn: Bool, for id: Destination.ID, locationAllowed: Bool) async {
        guard let index = destinations.firstIndex(where: { $0.id == id }) else { return }
        guard !isOn || hasRoom(for: id) else {
            errorMessage = Self.limitMessage
            return
        }
        destinations[index].isOn = isOn
        store()
        await refresh(locationAllowed: locationAllowed)
    }

    /// Moves a place right away. Call `refresh` afterwards to alert at the new position.
    public func move(_ id: Destination.ID, to coordinate: CLLocationCoordinate2D) {
        guard let index = destinations.firstIndex(where: { $0.id == id }) else { return }
        destinations[index].coordinate = coordinate
        store()
        alerts.cancel([id])
    }

    public func remove(_ id: Destination.ID) {
        destinations.removeAll { $0.id == id }
        store()
        alerts.cancel([id])
    }

    /// Makes the system's geofences match the saved destinations and current permissions.
    /// Alerts that are already scheduled are left alone so their enter/exit state is kept.
    public func refresh(locationAllowed: Bool) async {
        notificationsAllowed = await alerts.isAllowed()
        let scheduled = await alerts.scheduledIDs()

        let wanted = notificationsAllowed && locationAllowed
            ? destinations.filter(\.isOn).map(\.id)
            : []
        let unwanted = scheduled.subtracting(wanted)
        if !unwanted.isEmpty { alerts.cancel(unwanted) }
        for id in wanted where !scheduled.contains(id) {
            await schedule(id)
        }
    }

    /// The place can be edited, turned off or removed while the system is still adding its
    /// alert, so keep going until what was scheduled matches what is saved.
    private func schedule(_ id: Destination.ID) async {
        while let current = destination(id: id), current.isOn {
            do {
                try await alerts.schedule(current)
            } catch {
                errorMessage = error.localizedDescription
                return
            }
            if destination(id: id) == current { return }
        }
        alerts.cancel([id])
    }

    private func hasRoom(for id: Destination.ID) -> Bool {
        destinations.count { $0.isOn && $0.id != id } < Self.maxActiveAlerts
    }

    private static var limitMessage: String {
        "Only \(maxActiveAlerts) alerts can be on at once. Turn another one off first."
    }

    private func store() {
        if let data = try? JSONEncoder().encode(destinations) {
            defaults.set(data, forKey: Self.storageKey)
        }
    }

    /// The old alert used a fixed identifier; the next refresh schedules it again under its own.
    private func migrateSingleDestination() {
        guard let data = defaults.data(forKey: Self.legacyStorageKey) else { return }
        if let old = try? JSONDecoder().decode(Destination.self, from: data), destination(id: old.id) == nil {
            destinations.insert(old, at: 0)
            store()
        }
        defaults.removeObject(forKey: Self.legacyStorageKey)
        alerts.cancelLegacyAlert()
    }
}
