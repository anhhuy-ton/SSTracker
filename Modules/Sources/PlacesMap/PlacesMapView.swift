import AppTheme
import AtlasDesign
import MapKit
import PlaceSearch
import SwiftUI
import Tracking

/// The app's main screen: the map, its pins and the panel at the bottom.
public struct PlacesMapView: View {
    @Bindable private var viewModel: PlacesMapViewModel
    /// From the pin's tip to the finger, so the pin doesn't jump when it's picked up.
    @State private var dragOffset = CGSize.zero
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.adTheme) private var theme

    public init(viewModel: PlacesMapViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        map
            .safeAreaInset(edge: .top) { searchButton }
            .safeAreaInset(edge: .bottom) { bottomPanel }
            .sheet(isPresented: $viewModel.isSearching) {
                PlaceSearchView(near: viewModel.visibleRegion, onPick: viewModel.pick)
            }
            .alert("Couldn't set the alert", isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.dismissError() } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .onAppear { viewModel.requestLocationPermission() }
            .onChange(of: scenePhase, initial: true) { _, phase in
                switch phase {
                case .active: viewModel.becameActive()
                case .background: viewModel.enteredBackground()
                default: break
                }
            }
            .onChange(of: viewModel.canMonitor) { viewModel.refreshAlerts() }
    }

    private var map: some View {
        MapReader { proxy in
            Map(position: $viewModel.camera) {
                // Apple's dark map is blue-gray. This brings it down to Midnight's black.
                MapPolygon(MKPolygon(points: Self.worldCorners, count: Self.worldCorners.count))
                    .foregroundStyle(.black.opacity(0.5))
                UserAnnotation()
                ForEach(viewModel.shownDestinations) { shown in
                    let isActive = viewModel.isActive(shown)
                    Annotation(shown.name, coordinate: shown.coordinate, anchor: .bottom) {
                        pin(for: shown, isActive: isActive, in: proxy)
                    }
                    MapCircle(center: shown.coordinate, radius: shown.radius)
                        .foregroundStyle((isActive ? theme.tint : .gray).opacity(0.18))
                        .stroke(isActive ? theme.tint : .gray, lineWidth: theme.stroke.thick)
                        // Above the layer that darkens the map.
                        .mapOverlayLevel(level: .aboveLabels)
                }
            }
            .mapStyle(.standard(emphasis: .muted))
            .mapControls {
                MapUserLocationButton()
                MapCompass()
            }
            .onMapCameraChange { viewModel.visibleRegion = $0.region }
            .onTapGesture { point in
                if let coordinate = proxy.convert(point, from: .local) { viewModel.dropPin(at: coordinate) }
            }
            .sensoryFeedback(.impact, trigger: viewModel.dragged?.id)
        }
    }

    private func pin(for shown: Destination, isActive: Bool, in proxy: MapProxy) -> some View {
        PinView(color: isActive ? theme.tint : .gray, isLifted: shown.id == viewModel.dragged?.id)
            // The map doesn't get touches that land on an annotation.
            .onTapGesture { if viewModel.draft == nil { viewModel.select(shown) } }
            .gesture(PinDragGesture(
                onBegan: { beginDrag(of: shown, at: $0, in: proxy) },
                onMoved: { drag(to: $0, in: proxy) },
                onEnded: viewModel.endDrag
            ))
            .accessibilityElement()
            .accessibilityLabel(shown.name)
            .accessibilityAddTraits(.isButton)
    }

    private var searchButton: some View {
        Button { viewModel.isSearching = true } label: {
            Label("Search for a place", systemImage: "magnifyingglass")
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, theme.spacing.medium)
                .frame(minHeight: 44)
                .midnightSurface(in: .capsule)
        }
        .buttonStyle(.adPressable)
        .foregroundStyle(theme.tint)
        .padding(.leading)
        // Leaves room for the map's own controls in the top-right corner.
        .padding(.trailing, 72)
    }

    private var bottomPanel: some View {
        VStack(alignment: .leading, spacing: theme.spacing.medium) {
            if let current = viewModel.draft {
                DraftPanel(
                    draft: Binding(get: { viewModel.draft ?? current }, set: { viewModel.draft = $0 }),
                    canSave: viewModel.canSaveDraft,
                    onCancel: viewModel.cancelDraft,
                    onSave: { Task { await viewModel.save() } }
                )
            } else if let destination = viewModel.selected {
                DestinationPanel(
                    destination: destination,
                    detail: viewModel.selectedDetail(for: destination),
                    isOn: Binding(
                        get: { destination.isOn },
                        set: { viewModel.setOn($0, for: destination) }
                    ),
                    onClose: viewModel.deselect,
                    onEdit: { viewModel.edit(destination) },
                    onRemove: { viewModel.remove(destination) }
                )
                warning
            } else if !viewModel.destinations.isEmpty {
                DestinationList(
                    destinations: viewModel.destinations,
                    detail: viewModel.listDetail,
                    onSelect: viewModel.select,
                    onToggle: { viewModel.setOn($1, for: $0) }
                )
                warning
            } else {
                VStack(alignment: .leading, spacing: theme.spacing.extraSmall) {
                    ADText("Where are you going?", style: .title3)
                    ADText("Tap the map or search to pick a place. You'll get a notification when you're close.",
                           style: .subheadline, color: \.secondaryLabel)
                }
            }
        }
        .frame(maxWidth: 500, alignment: .leading)
        .padding(theme.spacing.medium)
        .midnightSurface(in: panelShape)
        // Keep taps on the panel from reaching the map and dropping a pin.
        .contentShape(panelShape)
        .onTapGesture {}
        .padding(.horizontal)
        .padding(.bottom, theme.spacing.small)
    }

    @ViewBuilder
    private var warning: some View {
        if let message = viewModel.warning { PermissionWarning(message: message) }
    }

    private var panelShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: theme.shapes.extraLarge, style: .continuous)
    }

    private static let worldCorners: [MKMapPoint] = {
        let world = MKMapRect.world
        return [
            MKMapPoint(x: world.minX, y: world.minY), MKMapPoint(x: world.maxX, y: world.minY),
            MKMapPoint(x: world.maxX, y: world.maxY), MKMapPoint(x: world.minX, y: world.maxY),
        ]
    }()

    // Only the view can turn points on the screen into places on the map.

    private func beginDrag(of picked: Destination, at point: CGPoint, in proxy: MapProxy) {
        guard viewModel.canDrag(picked),
              let tip = proxy.convert(picked.coordinate, to: .global) else { return }
        dragOffset = CGSize(width: point.x - tip.x, height: point.y - tip.y)
        viewModel.beginDrag(of: picked)
    }

    private func drag(to point: CGPoint, in proxy: MapProxy) {
        let tip = CGPoint(x: point.x - dragOffset.width, y: point.y - dragOffset.height)
        if let coordinate = proxy.convert(tip, from: .global) { viewModel.drag(to: coordinate) }
    }
}

#Preview {
    PlacesMapView(viewModel: PlacesMapViewModel())
        .appTheme()
}
