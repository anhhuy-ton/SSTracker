import CoreLocation
import UserNotifications

protocol ProximityAlertScheduling {
    func requestPermission() async throws -> Bool
    func isAllowed() async -> Bool
    func scheduledIDs() async -> Set<Destination.ID>
    func schedule(_ destination: Destination) async throws
    func cancel(_ ids: Set<Destination.ID>)
    /// Removes the alert made by versions that only supported one place.
    func cancelLegacyAlert()
}

/// Hands each geofence to iOS as a location-triggered notification. The system does the
/// monitoring, so the alert doesn't depend on the app running.
struct ProximityAlerts: ProximityAlertScheduling {
    private static let requestIDPrefix = "destination-"
    private static let legacyRequestID = "destination-proximity"

    /// Raise this when the alert's text changes, so alerts scheduled by older versions are replaced.
    private static let contentVersion = 3
    private static let contentVersionKey = "contentVersion"

    static func requestID(for id: Destination.ID) -> String { requestIDPrefix + id.uuidString }

    private var center: UNUserNotificationCenter { .current() }

    func requestPermission() async throws -> Bool {
        try await center.requestAuthorization(options: [.alert, .sound])
    }

    func isAllowed() async -> Bool {
        let status = await center.notificationSettings().authorizationStatus
        return status == .authorized || status == .provisional || status == .ephemeral
    }

    func scheduledIDs() async -> Set<Destination.ID> {
        let requests = await center.pendingNotificationRequests()
        return Set(requests.compactMap { Self.destinationID(of: $0) })
    }

    /// Nil for alerts with outdated text too: scheduling them again replaces them.
    static func destinationID(of request: UNNotificationRequest) -> Destination.ID? {
        guard request.identifier.hasPrefix(requestIDPrefix),
              request.content.userInfo[contentVersionKey] as? Int == contentVersion
        else { return nil }
        return UUID(uuidString: String(request.identifier.dropFirst(requestIDPrefix.count)))
    }

    /// One identifier per place, so scheduling an edited place replaces its previous alert.
    func schedule(_ destination: Destination) async throws {
        try await center.add(Self.makeRequest(for: destination))
    }

    func cancel(_ ids: Set<Destination.ID>) {
        center.removePendingNotificationRequests(withIdentifiers: ids.map { Self.requestID(for: $0) })
    }

    func cancelLegacyAlert() {
        center.removePendingNotificationRequests(withIdentifiers: [Self.legacyRequestID])
    }

    static func makeRequest(for destination: Destination) -> UNNotificationRequest {
        let requestID = requestID(for: destination.id)
        let region = CLCircularRegion(
            center: destination.coordinate,
            radius: destination.radius,
            identifier: requestID
        )
        region.notifyOnEntry = true
        region.notifyOnExit = false

        let content = UNMutableNotificationContent()
        content.title = "You're close to tracking destination"
        content.body = destination.message ?? "You're within about \(destination.radius.formattedDistance)."
        content.sound = .default
        content.userInfo = [contentVersionKey: contentVersion]

        return UNNotificationRequest(
            identifier: requestID,
            content: content,
            trigger: UNLocationNotificationTrigger(region: region, repeats: true)
        )
    }
}

/// Without this, iOS hides the alert while the app is open.
public final class ForegroundAlertPresenter: NSObject, UNUserNotificationCenterDelegate {
    nonisolated public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }
}
