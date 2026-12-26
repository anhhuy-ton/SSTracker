//
//  ContentView.swift
//  SSTracker
//
//  Created by Huy Ton on 22/12/26.
//

import MapKit
import SwiftUI

struct ContentView: View {
    @Environment(TrackerModel.self) private var model
    @Environment(LocationProvider.self) private var location
    @Environment(\.scenePhase) private var scenePhase

    @State private var camera: MapCameraPosition
    @State private var visibleRegion: MKCoordinateRegion?
    @State private var draft: Destination?
    @State private var selectedID: Destination.ID?
    /// The name the app gave the draft, to tell it apart from one the user typed.
    @State private var suggestedName: String?
    /// The pin being dragged, at the position it's being held over.
    @State private var dragged: Destination?
    /// From the pin's tip to the finger, so the pin doesn't jump when it's picked up.
    @State private var dragOffset = CGSize.zero
    @State private var isSearching = false

    private static let unnamed = "Dropped Pin"

    /// Opens on the saved destinations, or on the user when there aren't any yet.
    init(startingAt destinations: [Destination] = []) {
        _camera = State(initialValue: Self.camera(showing: destinations))
    }

    private var canMonitor: Bool { location.isAllowed && location.isPrecise }

    /// The saved places, with the one being edited (or added) shown as it is in the draft.
    private var shownDestinations: [Destination] {
        guard let changed = dragged ?? draft else { return model.destinations }
        return model.destinations.filter { $0.id != changed.id } + [changed]
    }

    var body: some View {
        @Bindable var model = model

        MapReader { proxy in
            Map(position: $camera) {
                UserAnnotation()
                ForEach(shownDestinations) { shown in
                    let isActive = shown.isOn || shown.id == draft?.id
                    Annotation(shown.name, coordinate: shown.coordinate, anchor: .bottom) {
                        PinView(color: isActive ? .red : .gray, isLifted: shown.id == dragged?.id)
                            // The map doesn't get touches that land on an annotation.
                            .onTapGesture { if draft == nil { select(shown) } }
                            .gesture(PinDragGesture(
                                onBegan: { beginDrag(of: shown, at: $0, in: proxy) },
                                onMoved: { drag(to: $0, in: proxy) },
                                onEnded: endDrag
                            ))
                            .accessibilityElement()
                            .accessibilityLabel(shown.name)
                            .accessibilityAddTraits(.isButton)
                    }
                    MapCircle(center: shown.coordinate, radius: shown.radius)
                        .foregroundStyle((isActive ? Color.accentColor : .gray).opacity(0.18))
                        .stroke(isActive ? Color.accentColor : .gray, lineWidth: 2)
                }
            }
            .mapControls {
                MapUserLocationButton()
                MapCompass()
            }
            .onMapCameraChange { visibleRegion = $0.region }
            .onTapGesture { point in
                if let coordinate = proxy.convert(point, from: .local) { dropPin(at: coordinate) }
            }
            .sensoryFeedback(.impact, trigger: dragged?.id)
        }
        .safeAreaInset(edge: .top) { searchButton }
        .safeAreaInset(edge: .bottom) { bottomPanel }
        .sheet(isPresented: $isSearching) {
            PlaceSearchView(near: visibleRegion) { item in
                let picked = Destination(name: item.name ?? Self.unnamed, coordinate: item.location.coordinate)
                draft = picked
                suggestedName = picked.name
                show(picked)
            }
        }
        .alert("Couldn't set the alert", isPresented: Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
        .onAppear { location.requestPermission() }
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active:
                location.start()
                refresh()
            case .background:
                location.stop()
            default:
                break
            }
        }
        .onChange(of: canMonitor) { refresh() }
    }

    private var searchButton: some View {
        Button { isSearching = true } label: {
            Label("Search for a place", systemImage: "magnifyingglass")
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 6)
        }
        .buttonStyle(.glass)
        .padding(.leading)
        // Leaves room for the map's own controls in the top-right corner.
        .padding(.trailing, 72)
    }

    private var bottomPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let current = draft {
                DraftPanel(
                    draft: Binding(get: { draft ?? current }, set: { draft = $0 }),
                    onCancel: { draft = nil },
                    onSave: save
                )
            } else if let destination = model.destination(id: selectedID) {
                DestinationPanel(
                    destination: destination,
                    userLocation: location.location,
                    isOn: Binding(
                        get: { destination.isOn },
                        set: { setOn($0, for: destination) }
                    ),
                    onClose: { selectedID = nil },
                    onEdit: {
                        draft = destination
                        show(destination)
                    },
                    onRemove: { model.remove(destination.id) }
                )
                if destination.isOn, let warning { PermissionWarning(message: warning) }
            } else if !model.destinations.isEmpty {
                DestinationList(
                    destinations: model.destinations,
                    userLocation: location.location,
                    onSelect: select,
                    onToggle: { setOn($1, for: $0) }
                )
                if model.destinations.contains(where: \.isOn), let warning {
                    PermissionWarning(message: warning)
                }
            } else {
                Text("Where are you going?").font(.title3.bold())
                Text("Tap the map or search to pick a place. You'll get a notification when you're close.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: 500, alignment: .leading)
        .padding(20)
        .glassEffect(.regular, in: .rect(cornerRadius: 28))
        // Keep taps on the panel from reaching the map and dropping a pin.
        .contentShape(.rect(cornerRadius: 28))
        .onTapGesture {}
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    private var warning: String? {
        if location.status == .denied || location.status == .restricted {
            return "Location is off, so alerts can't work."
        }
        if location.isAllowed && !location.isPrecise {
            return "Turn on Precise Location so the app can tell when you're close."
        }
        if !model.notificationsAllowed {
            return "Notifications are off, so you won't be alerted."
        }
        return nil
    }

    private func refresh() {
        Task { await model.refresh(locationAllowed: canMonitor) }
    }

    private func setOn(_ isOn: Bool, for destination: Destination) {
        Task { await model.setOn(isOn, for: destination.id, locationAllowed: canMonitor) }
    }

    private func select(_ destination: Destination) {
        selectedID = destination.id
        show(destination)
    }

    /// While a place is being added or edited, only its own pin can be dragged.
    private func beginDrag(of picked: Destination, at point: CGPoint, in proxy: MapProxy) {
        guard draft == nil || draft?.id == picked.id,
              let tip = proxy.convert(picked.coordinate, to: .global) else { return }
        dragOffset = CGSize(width: point.x - tip.x, height: point.y - tip.y)
        dragged = picked
    }

    private func drag(to point: CGPoint, in proxy: MapProxy) {
        let tip = CGPoint(x: point.x - dragOffset.width, y: point.y - dragOffset.height)
        guard dragged != nil, let coordinate = proxy.convert(tip, from: .global) else { return }
        dragged?.coordinate = coordinate
    }

    private func endDrag(completed: Bool) {
        guard let moved = dragged else { return }
        dragged = nil
        guard completed else { return }
        if let draft {
            if moved != draft { dropPin(at: moved.coordinate) }
        } else if let saved = model.destination(id: moved.id), moved != saved {
            model.move(moved.id, to: moved.coordinate)
            refresh()
        }
    }

    private func save() {
        guard var destination = draft else { return }
        destination.name = destination.name.trimmingCharacters(in: .whitespaces)
        let message = destination.message?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        destination.message = message.isEmpty ? nil : message
        destination.isOn = true
        draft = nil
        selectedID = nil
        location.requestPermission()
        Task { await model.save(destination, locationAllowed: canMonitor) }
    }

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

    private func dropPin(at coordinate: CLLocationCoordinate2D) {
        // Moving a saved place keeps its identity, so it isn't saved again as a second one.
        if var moved = draft, model.destination(id: moved.id) != nil {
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

        Task {
            let point = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            guard let name = try? await MKReverseGeocodingRequest(location: point)?.mapItems.first?.name
            else { return }
            // Skip if the user moved the pin or typed a name while this was loading.
            if draft?.id == pin.id, draft?.latitude == pin.latitude, draft?.longitude == pin.longitude,
               draft?.name == Self.unnamed {
                draft?.name = name
                suggestedName = name
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(TrackerModel())
        .environment(LocationProvider())
}
