import CoreLocation
import MapKit
import Observation
import SwiftUI
import Tracking

/// What the map screen shows, and everything the user can do on it.
@Observable
public final class PlacesMapViewModel {
    var camera: MapCameraPosition
    /// The place being added or edited, before it's saved.
    var draft: Destination?
    var isSearching = false
    var visibleRegion: MKCoordinateRegion?
    /// The pin being dragged, at the position it's being held over.
    private(set) var dragged: Destination?
    private(set) var selectedID: Destination.ID?

    /// The name the app gave the draft, to tell it apart from one the user typed.
    @ObservationIgnored private var suggestedName: String?
    /// Looks up a name for the pin that was just dropped.
    @ObservationIgnored private(set) var namingTask: Task<Void, Never>?

    @ObservationIgnored private let tracker: TrackerModel
    @ObservationIgnored private let location: LocationProvider
    @ObservationIgnored private let placeName: (CLLocationCoordinate2D) async -> String?

    private static let unnamed = "Dropped Pin"

    public convenience init() {
        self.init(tracker: TrackerModel(), location: LocationProvider(), placeName: Self.lookUpName)
    }

    /// Opens on the saved destinations, or on the user when there aren't any yet.
    init(
        tracker: TrackerModel,
        location: LocationProvider,
        placeName: @escaping (CLLocationCoordinate2D) async -> String?
    ) {
        self.tracker = tracker
        self.location = location
        self.placeName = placeName
        camera = Self.camera(showing: tracker.destinations)
    }

    // MARK: - What to show

    var destinations: [Destination] { tracker.destinations }
    var selected: Destination? { tracker.destination(id: selectedID) }

    /// The saved places, with the one being edited (or added) shown as it is in the draft.
    var shownDestinations: [Destination] {
        guard let changed = dragged ?? draft else { return destinations }
        return destinations.filter { $0.id != changed.id } + [changed]
    }

    func isActive(_ destination: Destination) -> Bool {
        destination.isOn || destination.id == draft?.id
    }

    var canSaveDraft: Bool {
        draft.map { !$0.name.trimmingCharacters(in: .whitespaces).isEmpty } ?? false
    }

    var errorMessage: String? { tracker.errorMessage }

    /// Why alerts can't work, for as long as the shown place, or any listed one, needs them to.
    var warning: String? {
        guard selected?.isOn ?? destinations.contains(where: \.isOn) else { return nil }
        if location.status == .denied || location.status == .restricted {
            return "Location is off, so alerts can't work."
        }
        if location.isAllowed && !location.isPrecise {
            return "Turn on Precise Location so the app can tell when you're close."
        }
        if !tracker.notificationsAllowed {
            return "Notifications are off, so you won't be alerted."
        }
        return nil
    }

    /// The line under a place in the list.
    func listDetail(for destination: Destination) -> String {
        guard let user = location.location else { return "Within \(destination.radius.formattedDistance)" }
        return distanceAway(of: destination, from: user) ?? "You're here now"
    }

    /// The line under the selected place. Nil until the user's position is known.
    func selectedDetail(for destination: Destination) -> String? {
        guard let user = location.location else { return nil }
        if let away = distanceAway(of: destination, from: user) { return away }
        return destination.isOn
            ? "You're already here. You'll be alerted the next time you arrive."
            : "You're here now."
    }

    /// Nil when the user is inside the circle.
    private func distanceAway(of destination: Destination, from user: CLLocation) -> String? {
        let distance = destination.distance(from: user)
        return distance > destination.radius ? "\(distance.formattedDistance) away" : nil
    }

    // MARK: - Permissions and the app's life cycle

    var canMonitor: Bool { location.isAllowed && location.isPrecise }

    func requestLocationPermission() { location.requestPermission() }

    func becameActive() {
        location.start()
        refreshAlerts()
    }

    func enteredBackground() { location.stop() }

    func refreshAlerts() {
        Task { await tracker.refresh(locationAllowed: canMonitor) }
    }

    func dismissError() { tracker.errorMessage = nil }

    // MARK: - Saved places

    func select(_ destination: Destination) {
        selectedID = destination.id
        show(destination)
    }

    func deselect() { selectedID = nil }

    func setOn(_ isOn: Bool, for destination: Destination) {
        Task { await tracker.setOn(isOn, for: destination.id, locationAllowed: canMonitor) }
    }

    func edit(_ destination: Destination) {
        draft = destination
        show(destination)
    }

    func remove(_ destination: Destination) { tracker.remove(destination.id) }

    // MARK: - Adding and editing

    func pick(_ item: MKMapItem) {
        let picked = Destination(name: item.name ?? Self.unnamed, coordinate: item.location.coordinate)
        draft = picked
        suggestedName = picked.name
        show(picked)
    }

    func cancelDraft() { draft = nil }

    func save() async {
        guard var destination = draft else { return }
        destination.name = destination.name.trimmingCharacters(in: .whitespaces)
        let message = destination.message?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        destination.message = message.isEmpty ? nil : message
        destination.isOn = true
        draft = nil
        selectedID = nil
        location.requestPermission()
        await tracker.save(destination, locationAllowed: canMonitor)
    }

    func dropPin(at coordinate: CLLocationCoordinate2D) {
        // Moving a saved place keeps its identity, so it isn't saved again as a second one.
        if var moved = draft, tracker.destination(id: moved.id) != nil {
            moved.coordinate = coordinate
            draft = moved
            return
        }
        var pin = Destination(name: Self.unnamed, coordinate: coordinate)
        // Moving an unsaved pin keeps what was already set up for it.
        if let draft {
            pin.id = draft.id
            pin.radius = draft.radius
            pin.message = draft.message
            if draft.name != suggestedName, !draft.name.trimmingCharacters(in: .whitespaces).isEmpty {
                pin.name = draft.name
                self.draft = pin
                return
            }
        }
        draft = pin
        suggestedName = pin.name
        namingTask = Task { await suggestName(for: pin) }
    }

    private func suggestName(for pin: Destination) async {
        guard let name = await placeName(pin.coordinate) else { return }
        // Skip if the user moved the pin or typed a name while this was loading.
        if draft?.id == pin.id, draft?.latitude == pin.latitude, draft?.longitude == pin.longitude,
           draft?.name == Self.unnamed {
            draft?.name = name
            suggestedName = name
        }
    }

    private static func lookUpName(at coordinate: CLLocationCoordinate2D) async -> String? {
        let point = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return try? await MKReverseGeocodingRequest(location: point)?.mapItems.first?.name
    }

    // MARK: - Dragging a pin

    /// While a place is being added or edited, only its own pin can be dragged.
    func canDrag(_ destination: Destination) -> Bool {
        draft == nil || draft?.id == destination.id
    }

    func beginDrag(of destination: Destination) {
        if canDrag(destination) { dragged = destination }
    }

    func drag(to coordinate: CLLocationCoordinate2D) { dragged?.coordinate = coordinate }

    func endDrag(completed: Bool) {
        guard let moved = dragged else { return }
        dragged = nil
        guard completed else { return }
        if let draft {
            if moved != draft { dropPin(at: moved.coordinate) }
        } else if let saved = tracker.destination(id: moved.id), moved != saved {
            tracker.move(moved.id, to: moved.coordinate)
            refreshAlerts()
        }
    }

    // MARK: - Camera

    private func show(_ destination: Destination) {
        withAnimation { camera = .region(Self.region(around: destination)) }
    }

    private static func camera(showing destinations: [Destination]) -> MapCameraPosition {
        guard let first = destinations.first else { return .userLocation(fallback: .automatic) }
        guard destinations.count > 1 else { return .region(region(around: first)) }
        let area = destinations
            .map { MKCircle(center: $0.coordinate, radius: $0.radius).boundingMapRect }
            .reduce(MKMapRect.null) { $0.union($1) }
        return .rect(area.insetBy(dx: -area.width * 0.2, dy: -area.height * 0.2))
    }

    private static func region(around destination: Destination) -> MKCoordinateRegion {
        let span = max(destination.radius * 6, 1_500)
        return MKCoordinateRegion(
            center: destination.coordinate, latitudinalMeters: span, longitudinalMeters: span
        )
    }
}
