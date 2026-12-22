import SwiftUI
import MapKit
import CoreLocation

// Apple Maps, shown once you are closer than the globe can go. It has the same photo bubbles.
// Zoom far out and it hands you back to the globe.
// Bubbles sit on the CITY CENTRE: we never know, or show, the street a photo came from.

struct PlaceMapView: View {
    var skies: [Sky]
    /// Where the map opens. A new value moves the map there.
    var focus: MapFocus
    var onOpen: ([Sky]) -> Void
    /// Zoomed out past what the map is for: go back to the globe, looking at this spot.
    var onLeave: (_ lat: Double, _ lng: Double) -> Void
    var onList: () -> Void

    @Environment(AppEnvironment.self) private var env
    @Environment(\.globeTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var position: MapCameraPosition
    @State private var region: MKCoordinateRegion?      // what the map shows right now
    @State private var size: CGSize = .zero

    private static let widestSpan = 40.0                // degrees across; wider than this is the globe's job

    init(skies: [Sky], focus: MapFocus, onOpen: @escaping ([Sky]) -> Void,
         onLeave: @escaping (_ lat: Double, _ lng: Double) -> Void, onList: @escaping () -> Void) {
        self.skies = skies
        self.focus = focus
        self.onOpen = onOpen
        self.onLeave = onLeave
        self.onList = onList
        // Start on the right place, so the map never flashes the whole world first.
        _position = State(initialValue: .region(focus.region))
    }

    var body: some View {
        Map(position: $position, interactionModes: [.pan, .zoom]) {
            ForEach(bubbles) { bubble in
                Annotation(bubble.skies[0].city, coordinate: bubble.coordinate) {
                    StoryBubble(skies: bubble.skies, unseen: bubble.skies.filter { !env.seen.contains($0.id) }.count) {
                        open(bubble)
                    }
                    .environment(env)                       // annotations live inside Apple's map, so hand
                    .environment(\.globeTheme, theme)       // them our toolbox and theme ourselves
                }
                .annotationTitles(.hidden)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Map of posted skies")     // before the buttons are added, so they keep their own names
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
        .mapControlVisibility(.hidden)
        .safeAreaPadding(.top, 104)          // keeps Apple's own map labels clear of our bars
        .safeAreaPadding(.bottom, 140)
        .ignoresSafeArea()
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
        .onMapCameraChange(frequency: .onEnd) { context in
            region = context.region
            if context.region.span.longitudeDelta > Self.widestSpan {
                onLeave(context.region.center.latitude, context.region.center.longitude)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            ZoomControls(onZoomIn: { zoom(by: 0.4) }, onZoomOut: { zoom(by: 2.5) }, onList: onList)
                .padding(.trailing, 13)
                .padding(.bottom, 129)
        }
        .onChange(of: focus) { _, new in move(to: new.region, animated: true) }
    }

    // MARK: Moving

    private func zoom(by factor: Double) {
        guard var target = region else { return }
        target.span.latitudeDelta = min(60, max(0.02, target.span.latitudeDelta * factor))
        target.span.longitudeDelta = min(60, max(0.02, target.span.longitudeDelta * factor))
        move(to: target, animated: true)
    }

    private func move(to target: MKCoordinateRegion, animated: Bool) {
        withAnimation(animated && !reduceMotion ? .easeInOut(duration: 0.5) : nil) { position = .region(target) }
    }

    // MARK: Bubbles

    struct Bubble: Identifiable {
        let skies: [Sky]                    // newest first
        let coordinate: CLLocationCoordinate2D
        var id: UUID { skies[0].id }
    }

    /// Photos that would overlap at this zoom share one bubble.
    private var bubbles: [Bubble] {
        let span = region?.span ?? .init(latitudeDelta: focus.span, longitudeDelta: focus.span)
        let newestFirst = skies.sorted { $0.createdAt > $1.createdAt }
        let byID = Dictionary(newestFirst.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        // Turn degrees into rough screen points, then group exactly like the globe does.
        let perLng = Double(max(size.width, 300)) / span.longitudeDelta
        let perLat = Double(max(size.height, 600)) / span.latitudeDelta
        let points: [(id: UUID, point: CGPoint)] = newestFirst.map { sky in
            (id: sky.id, point: CGPoint(x: sky.lng * perLng, y: -sky.lat * perLat))
        }
        return GlobeMath.cluster(points, radius: 62).map { cluster in
            let group = cluster.members.compactMap { byID[$0] }
            return Bubble(skies: group, coordinate: .init(latitude: group[0].lat, longitude: group[0].lng))
        }
    }

    private func open(_ bubble: Bubble) {
        let summary = AreaSummary(skies: bubble.skies)
        // Several cities in one bubble: zoom in so you can pick one.
        if summary.cityCount > 1, let now = region?.span.latitudeDelta, now > 0.4 {
            let c = summary.center
            move(to: .init(center: .init(latitude: c.lat, longitude: c.lng),
                           span: .init(latitudeDelta: now * 0.35, longitudeDelta: now * 0.35)), animated: true)
        } else {
            onOpen(bubble.skies)
        }
    }
}

/// Where to open the map, and how much of it to show (degrees of latitude).
struct MapFocus: Equatable {
    let id = UUID()
    let lat: Double
    let lng: Double
    var span = 0.25        // about one city
    /// True when a place sheet opens at the same time: the spot then sits above the sheet, not behind it.
    var aboveSheet = false

    var region: MKCoordinateRegion {
        MKCoordinateRegion(center: .init(latitude: lat - (aboveSheet ? span * 0.3 : 0), longitude: lng),
                           span: .init(latitudeDelta: span, longitudeDelta: span))
    }
}
