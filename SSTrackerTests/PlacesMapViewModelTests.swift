import CoreLocation
import Foundation
import Testing
@testable import PlacesMap
@testable import Tracking

@MainActor
struct PlacesMapViewModelTests {
    private let tracker = TrackerModel(alerts: FakeAlerts(), defaults: UserDefaults(suiteName: UUID().uuidString)!)
    private let here = CLLocationCoordinate2D(latitude: 10.77, longitude: 106.7)
    private let there = CLLocationCoordinate2D(latitude: 10.8, longitude: 106.65)

    private func makeViewModel(name: String? = "Cafe") -> PlacesMapViewModel {
        PlacesMapViewModel(tracker: tracker, location: LocationProvider(), placeName: { _ in name })
    }

    private func saveCafe() async -> Destination {
        let cafe = Destination(name: "Cafe", coordinate: here)
        await tracker.save(cafe, locationAllowed: true)
        return cafe
    }

    @Test func namesADroppedPin() async {
        let viewModel = makeViewModel()
        viewModel.dropPin(at: here)
        #expect(viewModel.draft?.name == "Dropped Pin")
        await viewModel.namingTask?.value
        #expect(viewModel.draft?.name == "Cafe")
    }

    @Test func keepsANameTypedDuringTheLookup() async {
        let viewModel = makeViewModel()
        viewModel.dropPin(at: here)
        viewModel.draft?.name = "Home"
        await viewModel.namingTask?.value
        #expect(viewModel.draft?.name == "Home")
    }

    @Test func movingAnUnsavedPinKeepsItsSetup() {
        let viewModel = makeViewModel()
        viewModel.dropPin(at: here)
        let id = viewModel.draft?.id
        viewModel.draft?.radius = 500
        viewModel.draft?.message = "Buy milk"
        viewModel.dropPin(at: there)
        #expect(viewModel.draft?.id == id)
        #expect(viewModel.draft?.radius == 500)
        #expect(viewModel.draft?.message == "Buy milk")
        #expect(viewModel.draft?.latitude == there.latitude)
    }

    @Test func savesATrimmedDraft() async {
        let viewModel = makeViewModel()
        viewModel.dropPin(at: here)
        viewModel.draft?.name = "  Home "
        viewModel.draft?.message = "   "
        await viewModel.save()
        #expect(viewModel.draft == nil)
        #expect(tracker.destinations.map(\.name) == ["Home"])
        #expect(tracker.destinations.first?.message == nil)
    }

    @Test func cannotSaveABlankName() {
        let viewModel = makeViewModel()
        #expect(!viewModel.canSaveDraft)
        viewModel.dropPin(at: here)
        #expect(viewModel.canSaveDraft)
        viewModel.draft?.name = "  "
        #expect(!viewModel.canSaveDraft)
    }

    @Test func editingShowsThePlaceOnce() async {
        let cafe = await saveCafe()
        let viewModel = makeViewModel()
        viewModel.edit(cafe)
        viewModel.dropPin(at: there)
        #expect(viewModel.shownDestinations.map(\.id) == [cafe.id])
        #expect(viewModel.shownDestinations.first?.latitude == there.latitude)
        #expect(tracker.destinations.first?.latitude == here.latitude)
    }

    @Test func finishedDragMovesASavedPlace() async {
        let cafe = await saveCafe()
        let viewModel = makeViewModel()
        viewModel.beginDrag(of: cafe)
        viewModel.drag(to: there)
        viewModel.endDrag(completed: true)
        #expect(viewModel.dragged == nil)
        #expect(tracker.destinations.first?.latitude == there.latitude)
    }

    @Test func interruptedDragPutsThePlaceBack() async {
        let cafe = await saveCafe()
        let viewModel = makeViewModel()
        viewModel.beginDrag(of: cafe)
        viewModel.drag(to: there)
        viewModel.endDrag(completed: false)
        #expect(viewModel.shownDestinations.first?.latitude == here.latitude)
    }

    @Test func otherPinsStayPutWhileEditing() async {
        let cafe = await saveCafe()
        let viewModel = makeViewModel()
        viewModel.dropPin(at: there)
        viewModel.beginDrag(of: cafe)
        #expect(viewModel.dragged == nil)
    }
}
