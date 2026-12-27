import AtlasDesign
import MapKit
import SwiftUI

public struct PlaceSearchView: View {
    private let onPick: (MKMapItem) -> Void

    @State private var viewModel: PlaceSearchViewModel
    @State private var isSearchPresented = true
    @Environment(\.dismiss) private var dismiss

    /// Results near the region are ranked first.
    public init(near region: MKCoordinateRegion?, onPick: @escaping (MKMapItem) -> Void) {
        self.onPick = onPick
        _viewModel = State(initialValue: PlaceSearchViewModel(near: region))
    }

    public var body: some View {
        NavigationStack {
            List(viewModel.results, id: \.self) { item in
                // Interpolated, so a name with symbols in it isn't read as Markdown.
                ADListRow("\(item.name ?? "Unnamed place")", subtitle: address(of: item).map { "\($0)" }) {
                    onPick(item)
                    dismiss()
                }
                .listRowBackground(Color.clear)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .overlay { emptyState }
            .navigationTitle("Find a Place")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $viewModel.query, isPresented: $isSearchPresented, prompt: "Place or address")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
            .task(id: viewModel.query) { await viewModel.search() }
        }
        .presentationBackground(.black)
    }

    @ViewBuilder
    private var emptyState: some View {
        switch viewModel.state {
        case .failed:
            ADEmptyState(systemImage: "wifi.slash", title: "Search isn't available",
                         message: "Check your connection and try again.")
        case .noResults:
            ADEmptyState(systemImage: "magnifyingglass", title: "No results for “\(viewModel.query)”",
                         message: "Check the spelling or try a new search.")
        case .idle, .results:
            EmptyView()
        }
    }

    private func address(of item: MKMapItem) -> String? {
        item.address?.shortAddress ?? item.address?.fullAddress
    }
}
