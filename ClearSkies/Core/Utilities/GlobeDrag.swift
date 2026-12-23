import Foundation
import CoreGraphics
import simd

// Turning the globe with your finger, like a real ball: the spot you touch stays under your finger.
//
// When a drag begins we note which spot on the ball is under the finger. Every time the finger moves,
// we work out the two angles (yaw and pitch) that put that same spot under the finger again.
//
// Sometimes that is impossible: the finger is off the ball, or so close to a pole that the globe would
// whip around. Then the globe simply rolls along by the distance the finger moved, and takes hold of
// the new spot under it.

struct GlobeDrag {
    static let maxPitch = 1.3                // stops the globe from tipping upside down

    private var held: SIMD3<Double>?         // the spot on the ball being held (before turning)
    private(set) var finger: CGPoint

    init(at finger: CGPoint, camera: GlobeCamera, size: CGSize) {
        self.finger = finger
        held = Self.spot(under: finger, camera: camera, size: size)
    }

    /// The camera after the finger moved to `new`.
    mutating func move(to new: CGPoint, camera: GlobeCamera, size: CGSize) -> GlobeCamera {
        let radius = max(1, Double(GlobeMath.screenRadius(distance: camera.distance(in: size), size: size)))
        let dx = Double(new.x - finger.x) / radius, dy = Double(new.y - finger.y) / radius
        finger = new

        // 1. The exact way: keep the held spot under the finger. A turn much bigger than the finger's own
        //    movement means we're too close to a pole. (0.3 leaves room for pinching at the same time.)
        if let held, let target = GlobeMath.pointOnBall(under: new, camera: camera, size: size),
           let turned = Self.camera(putting: held, at: target, from: camera),
           max(abs(turned.yaw - camera.yaw), abs(turned.pitch - camera.pitch)) < 0.3 + 4 * hypot(dx, dy) {
            return turned
        }

        // 2. The simple way: roll along, then hold whatever is under the finger now.
        var rolled = camera
        rolled.yaw += dx
        rolled.pitch = min(Self.maxPitch, max(-Self.maxPitch, camera.pitch + dy))
        held = Self.spot(under: new, camera: rolled, size: size)
        return rolled
    }

    /// Which spot on the ball (before turning) is under a point on the screen.
    private static func spot(under point: CGPoint, camera: GlobeCamera, size: CGSize) -> SIMD3<Double>? {
        GlobeMath.pointOnBall(under: point, camera: camera, size: size)
            .map { GlobeMath.unrotate($0, yaw: camera.yaw, pitch: camera.pitch) }
    }

    /// The angles that turn `spot` to `target`. There are two ways to do it: we take the one closest to
    /// where the globe is now. Nil when it can't be done without leaning the globe sideways.
    private static func camera(putting spot: SIMD3<Double>, at target: SIMD3<Double>, from now: GlobeCamera) -> GlobeCamera? {
        let ring = hypot(spot.x, spot.z)     // how far the spot is from the globe's axis (0 at a pole)
        guard ring > 0.0001, abs(target.x) < ring else { return nil }
        let depth = (ring * ring - target.x * target.x).squareRoot()

        return [depth, -depth].map { z -> GlobeCamera in
            var c = now
            c.yaw = nearest(atan2(target.x, z) - atan2(spot.x, spot.z), to: now.yaw)
            c.pitch = nearest(atan2(spot.y, z) - atan2(target.y, target.z), to: now.pitch)
            return c
        }
        .filter { abs($0.pitch) <= maxPitch }
        .min { abs($0.yaw - now.yaw) + abs($0.pitch - now.pitch) < abs($1.yaw - now.yaw) + abs($1.pitch - now.pitch) }
    }

    /// The same angle, written with whole turns added or removed so it is closest to `other`.
    private static func nearest(_ angle: Double, to other: Double) -> Double {
        angle + ((other - angle) / (2 * .pi)).rounded() * 2 * .pi
    }
}

extension GlobeMath {
    /// The point on the ball (as you see it now) under a point on the screen: `project` the other way round.
    /// Nil off the ball, and on its very edge, where a tiny finger movement would mean a huge turn.
    static func pointOnBall(under point: CGPoint, camera: GlobeCamera, size: CGSize) -> SIMD3<Double>? {
        let d = camera.distance(in: size)
        let halfH = Double(size.height) / 2
        guard halfH > 0 else { return nil }
        let right = Double(point.x) - Double(size.width) / 2, up = halfH - Double(point.y)
        guard hypot(right, up) < Double(screenRadius(distance: d, size: size)) * 0.96 else { return nil }

        // Follow a straight line from the camera through the finger until it meets the ball.
        let k = tan(GlobeCamera.fovY / 2) / halfH
        let line = SIMD3<Double>(right * k, up * k, -1)
        let a = simd_dot(line, line)
        let inside = d * d - a * (d * d - 1)
        guard inside > 0 else { return nil }
        let t = (d - inside.squareRoot()) / a
        return SIMD3<Double>(line.x * t, line.y * t, d - t)
    }

    /// Undoes `rotate`.
    static func unrotate(_ v: SIMD3<Double>, yaw: Double, pitch: Double) -> SIMD3<Double> {
        let y = v.y * cos(pitch) + v.z * sin(pitch)
        let z = -v.y * sin(pitch) + v.z * cos(pitch)
        return SIMD3<Double>(v.x * cos(yaw) - z * sin(yaw), y, v.x * sin(yaw) + z * cos(yaw))
    }
}
