import Foundation
import CoreGraphics
import simd

// The maths behind the globe, kept separate from the drawing so it can be tested.
//
// How we think about the globe:
//  - It is a ball of radius 1 sitting at the centre. "Up" is +y. The camera sits on the +z
//    axis looking at the ball, `distance` away.
//  - A place (latitude, longitude) is a point on the ball.
//  - We turn the ball with two angles: `yaw` spins it left/right around the up axis,
//    `pitch` tips it towards or away from you.
//  - To draw a pin we turn its point with the same angles, then "project" it onto the
//    screen, the same way a camera does. Points on the far side are hidden.

struct GlobeCamera: Equatable {
    var yaw: Double            // radians
    var pitch: Double          // radians
    var zoom: Double = 1       // 1 = globe fills ~87% of the screen width (340 of 390 in Figma)
    static let fovY: Double = 30 * .pi / 180   // the camera's vertical field of view

    /// How far the camera must be so the globe appears at the size `zoom` asks for.
    func distance(in size: CGSize) -> Double {
        guard size.width > 0, size.height > 0 else { return 10 }
        let radiusPoints = Double(size.width) * 0.436 * zoom
        let halfHeight = Double(size.height) / 2
        let angle = atan(radiusPoints / halfHeight * tan(Self.fovY / 2))
        return 1 / sin(max(angle, 0.0001))
    }

    /// Angles that put a place in the middle of the view, tipped slightly so you see from above.
    static func centered(onLat lat: Double, lng: Double, tilt: Double = 0.12, zoom: Double = 1) -> GlobeCamera {
        GlobeCamera(yaw: -lng * .pi / 180, pitch: lat * .pi / 180 + tilt, zoom: zoom)
    }

    /// The place (in degrees) in the middle of the view: `centered` the other way round.
    var centre: (lat: Double, lng: Double) {
        let turned = -yaw * 180 / .pi
        let lng = turned - 360 * ((turned + 180) / 360).rounded(.down)      // back into -180...180
        return (max(-85, min(85, pitch * 180 / .pi)), lng)
    }
}

enum GlobeMath {
    /// Point on the unit ball for a latitude and longitude (degrees). Longitude 0 faces the camera.
    static func unitVector(lat: Double, lng: Double) -> SIMD3<Double> {
        let φ = lat * .pi / 180, λ = lng * .pi / 180
        return SIMD3(cos(φ) * sin(λ), sin(φ), cos(φ) * cos(λ))
    }

    /// Turn a point: first spin around the up axis (yaw), then tip around the side axis (pitch).
    static func rotate(_ v: SIMD3<Double>, yaw: Double, pitch: Double) -> SIMD3<Double> {
        let x1 = v.x * cos(yaw) + v.z * sin(yaw)
        let z1 = -v.x * sin(yaw) + v.z * cos(yaw)
        let y2 = v.y * cos(pitch) - z1 * sin(pitch)
        let z2 = v.y * sin(pitch) + z1 * cos(pitch)
        return SIMD3(x1, y2, z2)
    }

    /// The same turn as a quaternion, for RealityKit to rotate the 3D ball identically.
    static func orientation(yaw: Double, pitch: Double) -> simd_quatf {
        simd_quatf(angle: Float(pitch), axis: [1, 0, 0]) * simd_quatf(angle: Float(yaw), axis: [0, 1, 0])
    }

    struct Projected {
        var point: CGPoint
        var visible: Bool
        /// 0 at the horizon, 1 facing you. Used to fade pins near the edge.
        var facing: Double
    }

    /// Where a (turned) point lands on screen.
    static func project(_ p: SIMD3<Double>, distance d: Double, size: CGSize) -> Projected {
        let depth = d - p.z
        let f = 1 / tan(GlobeCamera.fovY / 2)
        let halfH = Double(size.height) / 2
        let x = Double(size.width) / 2 + (p.x / depth) * f * halfH
        let y = halfH - (p.y / depth) * f * halfH
        // A point is on the visible side when it faces the camera: p · (camera − p) > 0, i.e. p.z > 1/d.
        let horizon = 1 / d
        let facing = (p.z - horizon) / (1 - horizon)
        return Projected(point: CGPoint(x: x, y: y), visible: facing > 0, facing: max(0, min(1, facing)))
    }

    /// Screen-space radius of the globe for a camera distance.
    static func screenRadius(distance d: Double, size: CGSize) -> CGFloat {
        let angle = asin(min(1, 1 / d))
        return CGFloat(tan(angle) / tan(GlobeCamera.fovY / 2) * Double(size.height) / 2)
    }

    // MARK: Clustering

    struct Cluster<ID: Hashable>: Identifiable {
        var members: [ID]
        var center: CGPoint
        var id: ID { members[0] }
    }

    /// Groups points that would overlap on screen. Greedy: each point joins the first group
    /// whose centre is within `radius`, otherwise starts a new group. Input order = priority.
    static func cluster<ID: Hashable>(_ points: [(id: ID, point: CGPoint)], radius: CGFloat) -> [Cluster<ID>] {
        var clusters: [Cluster<ID>] = []
        for item in points {
            if let i = clusters.firstIndex(where: { hypot($0.center.x - item.point.x, $0.center.y - item.point.y) < radius }) {
                clusters[i].members.append(item.id)
            } else {
                clusters.append(Cluster(members: [item.id], center: item.point))
            }
        }
        return clusters
    }
}
