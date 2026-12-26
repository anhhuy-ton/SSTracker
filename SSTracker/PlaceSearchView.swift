import MapKit
import SwiftUI

struct PlaceSearchView: View {
    /// Results near here are ranked first.
    let near: MKCoordinateRegion?
    let onPick: (MKMapItem) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [MKMapItem] = []
    @State private var hasSearched = false
    @State private var failed = false
    @State private var isSearchPresented = true

    var body: some View {
        NavigationStack {
            List(results, id: \.self) { item in
                Button {
                    onPick(item)
                    dismiss()
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name ?? "Unnamed place")
                            .foregroundStyle(Color.primary)
                        if let address = item.address?.shortAddress ?? item.address?.fullAddress {
                            Text(address)
                                .font(.subheadline)
                                .foregroundStyle(Color.secondary)
                        }
                    }
                }
            }
            .listStyle(.plain)
            .overlay {
                if failed {
                    ContentUnavailableView("Search isn't available", systemImage: "wifi.slash",
                                           description: Text("Check your connection and try again."))
                } else if hasSearched && results.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .navigationTitle("Find a Place")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, isPresented: $isSearchPresented, prompt: "Place or address")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
            .task(id: query) { await search() }
        }
    }

    private func search() async {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else {
            results = []
            hasSearched = false
            failed = false
            return
        }
        // Wait for a pause in typing; a new keystroke cancels this task.
        guard (try? await Task.sleep(for: .milliseconds(300))) != nil else { return }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = text
        if let near { request.region = near }
        do {
            let response = try await MKLocalSearch(request: request).start()
            guard !Task.isCancelled else { return }
            results = response.mapItems
            failed = false
        } catch {
            guard !Task.isCancelled else { return }
            results = []
            failed = (error as? MKError)?.code != .placemarkNotFound
        }
        hasSearched = true
    }
}
