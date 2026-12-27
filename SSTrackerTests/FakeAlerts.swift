@testable import Tracking

@MainActor
final class FakeAlerts: ProximityAlertScheduling {
    var allowed = true
    var scheduled: [Destination.ID: Destination] = [:]
    var legacyCancelled = false
    var scheduleCount = 0

    var onRequest: () -> Void = {}
    var onSchedule: () -> Void = {}

    func requestPermission() async throws -> Bool {
        onRequest()
        return allowed
    }
    func isAllowed() async -> Bool { allowed }
    func scheduledIDs() async -> Set<Destination.ID> { Set(scheduled.keys) }
    func schedule(_ destination: Destination) async throws {
        onSchedule()
        scheduled[destination.id] = destination
        scheduleCount += 1
    }
    func cancel(_ ids: Set<Destination.ID>) { ids.forEach { scheduled[$0] = nil } }
    func cancelLegacyAlert() { legacyCancelled = true }
}
