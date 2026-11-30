import SwiftUI

// The interactive globe: the 3D ball (GlobeSceneView) with SwiftUI pins floating on top.
//  - Drag to turn it, pinch to zoom, tap a pin (or a cluster bubble).
//  - It opens on Borneo, tipped a little, and slowly turns by itself until you touch it.
//    Auto-turn is OFF when Reduce Motion is on, and comes back 5 seconds after you let go.
//  - Pins are SwiftUI views (not 3D objects) so they stay crisp, cute, 44pt tappable and
//    readable by VoiceOver. RealityKit tells us exactly where each city is on screen.

struct GlobeView: View {
    var skies: [Sky]
    /// Called with the skies to play as stories (one for a single pin, several for a bubble).
    var onOpen: (StoryReel) -> Void
    /// Set this to fly the globe to a place (used by search).
    @Binding var focus: GlobeFocus?
    /// An extra button shown under the zoom buttons (the list toggle).
    var extra: AnyView = AnyView(EmptyView())

    @Environment(AppEnvironment.self) private var env
    @Environment(\.globeTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var motion = GlobeMotion()
    @State private var dragStart: GlobeCamera?
    @State private var zoomStart: Double?
    @State private var resumeTask: Task<Void, Never>?
    @State private var lookup: [UUID: Sky] = [:]      // id -> sky, built once per change (not every frame)

    private let maxVisiblePins = 300      // keeps older iPhones smooth

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // A new theme means a new texture: .id rebuilds the 3D view (the camera is kept in `motion`).
                GlobeSceneView(motion: motion, textureName: theme.textureName)
                    .id(theme)
                GlobeShading(motion: motion, size: geo.size, isDark: theme.isDark)
                // Pins redraw ~30 times a second while the globe moves. They live in their own view
                // so ONLY they redraw, not the 3D view, shading and gestures.
                PinsLayer(motion: motion, lookup: lookup, onOpen: onOpen, zoomIn: zoomIn)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            // Zoomed in, the ball is bigger than this area: fade its edges instead of cutting them.
            .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.07),
                                         .init(color: .black, location: 0.93), .init(color: .clear, location: 1)],
                                 startPoint: .top, endPoint: .bottom))
            // Zoom buttons in the corner (outside the fade, so they never dim).
            .overlay(alignment: .bottomTrailing) {
                VStack(spacing: CSSpace.xs) {
                    Button { zoomStep(by: 1.5) } label: { Image(systemName: "plus.magnifyingglass") }
                        .buttonStyle(CSGlassButtonStyle())
                        .disabled(motion.base.zoom >= Self.maxZoom - 0.05)
                        .accessibilityLabel("Zoom in")
                    Button { zoomStep(by: 1 / 1.5) } label: { Image(systemName: "minus.magnifyingglass") }
                        .buttonStyle(CSGlassButtonStyle())
                        .disabled(motion.base.zoom <= Self.buttonMinZoom + 0.05)
                        .accessibilityLabel("Zoom out")
                    extra
                }
                .padding(.trailing, CSSpace.m)
                .padding(.bottom, CSSpace.xs)
            }
            .contentShape(Rectangle())
            // One combined gesture: drag to turn AND pinch to zoom, together, any time. High priority so a
            // pin or bubble button under your fingers can't swallow it. A quick tap still opens the pin,
            // because the drag only starts after your finger has moved a little.
            .highPriorityGesture(SimultaneousGesture(zoomGesture, turnGesture))
            .background { GlobeShadow(motion: motion, size: geo.size) }
            .onAppear {
                motion.size = geo.size
                updateTargets()
                if reduceMotion { motion.autoTurning = false } else { motion.resumeAutoTurn() }
            }
            .onChange(of: geo.size) { motion.size = geo.size }
            .onChange(of: theme) { motion.needsProjection = true }
            .onChange(of: focus) { _, new in
                guard let new else { return }
                flyTo(lat: new.lat, lng: new.lng)
                focus = nil
            }
            .onChange(of: skies.map(\.id)) { updateTargets() }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Globe of posted skies")
    }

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
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                if dragStart == nil { beginInteraction(); dragStart = motion.base }
                guard let start = dragStart else { return }
                // Smaller turns when zoomed in, so the ground under your finger keeps up.
                let k = 0.006 / start.zoom
                motion.base.yaw = start.yaw + Double(value.translation.width) * k
                motion.base.pitch = min(1.3, max(-1.3, start.pitch + Double(value.translation.height) * k))
            }
            .onEnded { _ in
                dragStart = nil
                scheduleResume()
            }
    }

    private var zoomGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                if zoomStart == nil { beginInteraction(); zoomStart = motion.base.zoom }
                motion.base.zoom = min(Self.maxZoom, max(Self.minZoom, (zoomStart ?? 1) * value.magnification))
            }
            .onEnded { _ in
                zoomStart = nil
                scheduleResume()
            }
    }

    /// The corner buttons: zoom a step in or out, smoothly.
    private func zoomStep(by factor: Double) {
        let from = motion.live(at: Date())
        var to = from
        to.zoom = min(Self.maxZoom, max(Self.buttonMinZoom, from.zoom * factor))
        fly(from: from, to: to)
    }

    /// Tapping a bubble of several places zooms in on it, so you can pick the exact area.
    /// Returns false once you're as close as we go (then the preview opens instead).
    private func zoomIn(lat: Double, lng: Double) -> Bool {
        guard motion.base.zoom < 2.5 else { return false }   // two gentle steps, then the preview opens
        flyTo(lat: lat, lng: lng)
        return true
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

    private func beginInteraction() {
        resumeTask?.cancel()
        motion.freeze()
    }

    private func scheduleResume() {
        resumeTask?.cancel()
        // Once you've zoomed in to pick an area, the globe stays put (turning would slide pins from under your finger).
        guard !reduceMotion, motion.base.zoom <= 1.3 else { return }
        resumeTask = Task {
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            motion.resumeAutoTurn()
        }
    }
}
