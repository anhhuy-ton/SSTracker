import Foundation
import MapKit
import Observation

@Observable
final class PlaceSearchViewModel {
    enum State: Equatable {
        case idle
        case results([MKMapItem])
        case noResults
        case failed
    }

    var query = ""
    private(set) var state = State.idle

    @ObservationIgnored private let findPlaces: (String) async throws -> [MKMapItem]

    /// Results near the region are ranked first.
    convenience init(near region: MKCoordinateRegion?) {
        self.init { try await Self.findPlaces(matching: $0, near: region) }
    }

    init(findPlaces: @escaping (String) async throws -> [MKMapItem]) {
        self.findPlaces = findPlaces
    }

    var results: [MKMapItem] {
        if case .results(let items) = state { items } else { [] }
    }

    /// Run this in a task that is cancelled when the query changes.
    func search() async {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else {
            state = .idle
            return
        }
        // Wait for a pause in typing; a new keystroke cancels this task.
        guard (try? await Task.sleep(for: .milliseconds(300))) != nil else { return }

        let found: State
        do {
            let items = try await findPlaces(text)
            found = items.isEmpty ? .noResults : .results(items)
        } catch {
            found = (error as? MKError)?.code == .placemarkNotFound ? .noResults : .failed
        }
        if !Task.isCancelled { state = found }
    }

    private static func findPlaces(
        matching text: String, near region: MKCoordinateRegion?
    ) async throws -> [MKMapItem] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = text
        if let region { request.region = region }
        return try await MKLocalSearch(request: request).start().mapItems
    }
}
