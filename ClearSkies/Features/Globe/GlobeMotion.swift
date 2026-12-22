import Foundation
import CoreGraphics
import Observation
import RealityKit

// The single "source of truth" for the globe.
//  - Where it points (base + slow auto-turn + short "flights" when you tap a cluster).
//  - Where each pin sits on screen. RealityKit works this out every frame for the exact ball
//    it is drawing, so pins always land on the right city, at any zoom or tilt.

@Observable
final class GlobeMotion {
    /// Where the globe points when it isn't turning by itself.
    var base = GlobeMotion.opening
    /// The app opens on London, sitting a little above the middle so the tropics show too.
    static let opening = GlobeCamera.centered(onLat: 51.5, lng: -0.13, tilt: -0.3)
    var autoTurning = true
    var autoStart = Date()
    var size: CGSize = .zero
    /// True once the ball wears its first map. Until then its glow, shading and photos stay hidden.
    var hasMap = false

    /// A short smooth move to a new view (used when you tap a cluster).
    struct Flight { var from: GlobeCamera; var to: GlobeCamera; var start: Date; var duration: Double }
    var flight: Flight?

    static let autoSpeed = 0.03   // radians per second (about 1.7° a second: gentle)

    // MARK: Pins

    struct ProjectedPin: Equatable {
        var point: CGPoint     // screen position inside the globe view
        var facing: Double     // 0 at the edge of the ball, 1 facing you (used to fade pins)
    }

    /// Screen positions of the visible pins, filled in by RealityKit each frame.
    var projected: [UUID: ProjectedPin] = [:]

    /// The places to project: each sky's id and its point on the ball (before turning).
    @ObservationIgnored var targets: [(id: UUID, point: SIMD3<Float>)] = [] {
        didSet { needsProjection = true; emptyRetries = 0 }
    }
    /// How many times in a row nothing could be placed (RealityKit may need a moment at launch).
    @ObservationIgnored var emptyRetries = 0
    @ObservationIgnored var needsProjection = true
    /// True while a finger is on the globe: the bubbles then update on every frame, so they stay on their cities.
    @ObservationIgnored var isTouched = false
    /// True when a pin update was skipped to save work, so the last movement is never missed.
    @ObservationIgnored var projectionIsLate = false
    @ObservationIgnored var lastProjected: (camera: GlobeCamera, size: CGSize, time: Date)?
    @ObservationIgnored var subscription: EventSubscription?

    // MARK: Camera

    /// The camera right now, including the slow auto-turn or a flight in progress.
    func live(at date: Date) -> GlobeCamera {
        if let flight {
            let t = min(1, max(0, date.timeIntervalSince(flight.start) / flight.duration))
            let e = t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2    // ease in-out
            return GlobeCamera(yaw: flight.from.yaw + (flight.to.yaw - flight.from.yaw) * e,
                               pitch: flight.from.pitch + (flight.to.pitch - flight.from.pitch) * e,
                               zoom: flight.from.zoom + (flight.to.zoom - flight.from.zoom) * e)
        }
        var c = base
        if autoTurning { c.yaw += date.timeIntervalSince(autoStart) * Self.autoSpeed }
        return c
    }

    /// Stop any movement exactly where it is, so nothing jumps when you touch the globe.
    func freeze(at date: Date = Date()) {
        base = live(at: date)
        flight = nil
        autoTurning = false
    }

    func resumeAutoTurn() {
        autoStart = Date()
        autoTurning = true
    }
}
