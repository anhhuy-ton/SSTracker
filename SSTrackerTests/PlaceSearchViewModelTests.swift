import MapKit
import Testing
@testable import PlaceSearch

@MainActor
struct PlaceSearchViewModelTests {
    private let cafe = MKMapItem(location: CLLocation(latitude: 10.77, longitude: 106.7), address: nil)

    @Test func showsWhatWasFound() async {
        let viewModel = PlaceSearchViewModel { [cafe] _ in [cafe] }
        viewModel.query = " cafe "
        await viewModel.search()
        #expect(viewModel.results == [cafe])
    }

    @Test func clearsResultsWithTheQuery() async {
        let viewModel = PlaceSearchViewModel { [cafe] _ in [cafe] }
        viewModel.query = "cafe"
        await viewModel.search()
        viewModel.query = " "
        await viewModel.search()
        #expect(viewModel.state == .idle)
    }

    @Test func tellsNoResultsFromFailure() async {
        let nothing = PlaceSearchViewModel { _ in throw MKError(.placemarkNotFound) }
        nothing.query = "zzz"
        await nothing.search()
        #expect(nothing.state == .noResults)

        let offline = PlaceSearchViewModel { _ in throw URLError(.notConnectedToInternet) }
        offline.query = "cafe"
        await offline.search()
        #expect(offline.state == .failed)
    }

    @Test func ignoresACancelledSearch() async {
        let viewModel = PlaceSearchViewModel { [cafe] _ in [cafe] }
        viewModel.query = "cafe"
        let search = Task { await viewModel.search() }
        search.cancel()
        await search.value
        #expect(viewModel.state == .idle)
    }
}
