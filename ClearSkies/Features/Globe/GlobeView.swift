import SwiftUI

// The interactive globe: the 3D ball (GlobeSceneView) with SwiftUI pins floating on top.
//  - Drag to turn it, pinch to zoom, tap a photo bubble. Going closer than the globe can opens the map.
//  - It opens on London and slowly turns by itself until you touch it.
//    Auto-turn is OFF when Reduce Motion is on, and comes back 5 seconds after you let go.
//  - Pins are SwiftUI views (not 3D objects) so they stay crisp, cute, 44pt tappable and
//    readable by VoiceOver. RealityKit tells us exactly where each city is on screen.

struct GlobeView: View {
    var skies: [Sky]
    /// Called with the skies of the place that was tapped (newest first).
    var onOpen: ([Sky]) -> Void
    /// Called when the person wants to go closer than the globe can: time for the map.
    var onCloser: (_ lat: Double, _ lng: Double) -> Void
    var onList: () -> Void
    /// False while the map or the list covers the globe. It then rests, but is never thrown away:
    /// a rebuilt 3D view could freeze while the photo bubbles kept moving.
    var isActive = true
    /// A new value puts the globe there at once (used when you come back from the map).
    var lookAt: GlobeFocus?

    @Environment(AppEnvironment.self) private var env
    @Environment(\.globeTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var motion = GlobeMotion()
    @State private var drag: GlobeDrag?          // the spot your finger is holding
    @State private var dragBegan: CGPoint?       // where that drag started, to recognise a new one
    @State private var zoomStart: Double?
    @State private var resumeTask: Task<Void, Never>?
    @State private var lookup: [UUID: Sky] = [:]      // id -> sky, built once per change (not every frame)

    private let maxVisiblePins = 300      // keeps older iPhones smooth

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // A new theme only swaps the texture on the same ball (don't add .id here: see GlobeSceneView).
                GlobeSceneView(motion: motion, textureName: theme.textureName)
                GlobeShading(motion: motion, size: geo.size, theme: theme)
                    .opacity(mapOpacity)
                // Pins redraw ~30 times a second while the globe moves. They live in their own view
                // so ONLY they redraw, not the 3D view, shading and gestures.
                PinsLayer(motion: motion, lookup: lookup, onOpen: onOpen, zoomIn: zoomIn)
                    .opacity(mapOpacity)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            // Zoomed in, the ball is bigger than this area: fade its edges instead of cutting them.
            .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.07),
                                         .init(color: .black, location: 0.93), .init(color: .clear, location: 1)],
                                 startPoint: .top, endPoint: .bottom))
            // Zoom and list buttons in the corner (outside the fade, so they never dim).
            .overlay(alignment: .bottomTrailing) {
                ZoomControls(canZoomOut: motion.base.zoom > Self.buttonMinZoom + 0.05,
                             onZoomIn: { zoomStep(by: 1.5) }, onZoomOut: { zoomStep(by: 1 / 1.5) }, onList: onList)
                    .padding(.trailing, 13)
            }
            .contentShape(Rectangle())
            // One combined gesture: drag to turn AND pinch to zoom, together, any time. High priority so a
            // pin or bubble button under your fingers can't swallow it. A quick tap still opens the pin,
            // because the drag only starts after your finger has moved a little.
            .highPriorityGesture(SimultaneousGesture(zoomGesture, turnGesture))
            .background { GlobeGlow(motion: motion, size: geo.size, theme: theme).opacity(mapOpacity) }
            .animation(.easeOut(duration: 0.4), value: motion.hasMap)
            .onAppear {
                motion.size = geo.size
                updateTargets()
                if reduceMotion { motion.autoTurning = false } else { motion.resumeAutoTurn() }
            }
            .onChange(of: geo.size) { motion.size = geo.size }
            .onChange(of: lookAt) { _, new in
                guard let new else { return }
                motion.freeze()
                motion.base = .centered(onLat: new.lat, lng: new.lng, tilt: 0, zoom: 2)
                scheduleResume()
            }
            .onChange(of: isActive) { _, active in
                if active {
                    scheduleResume()
                } else {
                    resumeTask?.cancel()
                    motion.freeze()
                }
            }
            .onChange(of: skies.map(\.id)) { updateTargets() }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Globe of posted skies")
    }

    /// At launch the map takes a moment to load: everything around the ball fades in with it.
    private var mapOpacity: Double { motion.hasMap ? 1 : 0 }

    /// Tell the 3D scene which places to track (newest first, capped for older phones).
    private func updateTargets() {
        let capped = skies.prefix(maxVisiblePins)
        lookup = Dictionary(capped.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        motion.targets = capped.map { sky in
            let v = GlobeMath.unitVector(lat: sky.lat, lng: sky.lng)
            return (id: sky.id, point: SIMD3<Float>(Float(v.x), Float(v.y), Float(v.z)))
        }
    }

    // MARK: Gestures
    // These sit on the WHOLE globe (not on an invisible layer under the pins). A drag that starts on a
    // pin or bubble would otherwise be eaten by that pin's button, and with many pins that made large
    // parts of the globe impossible to turn or pinch. A quick tap on a pin still opens it.

    private var turnGesture: some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                // iOS can cancel a drag without telling us (a call comes in), so also check it is the same drag.
                if drag == nil || dragBegan != value.startLocation {
                    beginInteraction()
                    dragBegan = value.startLocation
                    // Hold the spot you first touched, not the one reached once iOS was sure it was a drag.
                    drag = GlobeDrag(at: value.startLocation, camera: motion.base, size: motion.size)
                }
                follow(value.location)
            }
            .onEnded { _ in
                drag = nil
                scheduleResume()
            }
    }

    /// Turns the globe so the spot you're holding is under your finger (the maths is in GlobeDrag).
    private func follow(_ finger: CGPoint) {
        guard var held = drag else { return }
        motion.base = held.move(to: finger, camera: motion.base, size: motion.size)
        drag = held
    }

    private var zoomGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                if zoomStart == nil { beginInteraction(); zoomStart = motion.base.zoom }
                motion.base.zoom = min(Self.maxZoom, max(Self.minZoom, (zoomStart ?? 1) * value.magnification))
                if let finger = drag?.finger { follow(finger) }     // keep holding the same spot while it grows
            }
            .onEnded { _ in
                zoomStart = nil
                if motion.base.zoom >= Self.maxZoom - 0.05 { goCloser() } else { scheduleResume() }
            }
    }

    /// The corner buttons: zoom a step in or out, smoothly.
    private func zoomStep(by factor: Double) {
        let from = motion.live(at: Date())
        if factor > 1, from.zoom >= Self.mapZoom { motion.freeze(); goCloser(); return }
        var to = from
        to.zoom = min(Self.maxZoom, max(Self.buttonMinZoom, from.zoom * factor))
        fly(from: from, to: to)
    }

    /// Tapping a bubble of several places zooms in on it, so you can pick the exact area.
    /// After two gentle steps the map takes over.
    private func zoomIn(lat: Double, lng: Double) {
        if motion.base.zoom < Self.mapZoom { flyTo(lat: lat, lng: lng) } else { onCloser(lat, lng) }
    }

    /// Opens the map on the spot in the middle of the globe.
    private func goCloser() {
        let spot = motion.base.centre
        onCloser(spot.lat, spot.lng)
    }

    /// Smoothly move to a place and zoom in, so you can pick a smaller area.
    private func flyTo(lat: Double, lng: Double) {
        let from = motion.live(at: Date())
        var to = GlobeCamera.centered(onLat: lat, lng: lng, tilt: 0, zoom: min(Self.maxZoom - 0.3, max(1.8, from.zoom * 1.7)))
        // Turn the short way round.
        while to.yaw - from.yaw > .pi { to.yaw -= 2 * .pi }
        while from.yaw - to.yaw > .pi { to.yaw += 2 * .pi }
        fly(from: from, to: to)
    }

    private func fly(from: GlobeCamera, to: GlobeCamera) {
        resumeTask?.cancel()
        motion.autoTurning = false
        motion.base = to
        if reduceMotion {
            motion.flight = nil
        } else {
            motion.flight = .init(from: from, to: to, start: Date(), duration: 0.7)
            Task {
                try? await Task.sleep(for: .seconds(0.75))
                motion.flight = nil
            }
        }
        scheduleResume()
    }

    static let minZoom = 0.6
    static let maxZoom = 3.5
    static let buttonMinZoom = 0.7
    static let mapZoom = 2.5        // from here, going closer opens the map

    private func beginInteraction() {
        resumeTask?.cancel()
        motion.freeze()
        motion.isTouched = true
    }

    private func scheduleResume() {
        resumeTask?.cancel()
        motion.isTouched = drag != nil || zoomStart != nil     // one finger may still be down
        guard !motion.isTouched else { return }
        // Once you've zoomed in to pick an area, the globe stays put (turning would slide pins from under your finger).
        guard isActive, !reduceMotion, motion.base.zoom <= 1.3 else { return }
        resumeTask = Task {
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            motion.resumeAutoTurn()
        }
    }
}
