import Testing
import Foundation
import CoreGraphics
@testable import ClearSkies

// The promise when you drag the globe: the spot you touched stays under your finger, at every zoom.

@MainActor
struct GlobeDragTests {
    private let size = CGSize(width: 402, height: 650)

    private func screenPoint(lat: Double, lng: Double, _ c: GlobeCamera) -> CGPoint {
        GlobeMath.project(GlobeMath.rotate(GlobeMath.unitVector(lat: lat, lng: lng), yaw: c.yaw, pitch: c.pitch),
                          distance: c.distance(in: size), size: size).point
    }

    @Test(arguments: [0.6, 1, 2, 3.5])
    func theTouchedSpotStaysUnderTheFinger(zoom: Double) {
        for spot in [(lat: 0.0, lng: 114.0), (lat: 20.0, lng: 100.0), (lat: -20.0, lng: 125.0)] {
            // Start looking near Borneo, tipped a little, as the app does. Zoomed in, look at the spot itself.
            var camera = zoom > 1 ? GlobeCamera.centered(onLat: spot.lat, lng: spot.lng, zoom: zoom)
                                  : GlobeCamera.centered(onLat: 0.5, lng: 114, zoom: zoom)
            var finger = screenPoint(lat: spot.lat, lng: spot.lng, camera)
            var drag = GlobeDrag(at: finger, camera: camera, size: size)
            for _ in 0..<15 {
                finger.x += 2
                finger.y += 1.5
                camera = drag.move(to: finger, camera: camera, size: size)
                let now = screenPoint(lat: spot.lat, lng: spot.lng, camera)
                #expect(hypot(now.x - finger.x, now.y - finger.y) < 0.5)
            }
        }
    }

    @Test func draggingBackReturnsToWhereYouStarted() {
        let start = GlobeCamera.centered(onLat: 0.5, lng: 114)
        var camera = start
        var drag = GlobeDrag(at: CGPoint(x: 200, y: 325), camera: camera, size: size)
        for x in [230.0, 260, 290, 260, 230, 200] { camera = drag.move(to: CGPoint(x: x, y: 325), camera: camera, size: size) }
        #expect(abs(camera.yaw - start.yaw) < 0.001)
        #expect(abs(camera.pitch - start.pitch) < 0.001)
    }

    @Test func aDragBesideTheGlobeStillTurnsItCalmly() {
        var camera = GlobeCamera.centered(onLat: 0.5, lng: 114, zoom: 0.6)
        let before = camera.yaw
        var drag = GlobeDrag(at: CGPoint(x: 10, y: 40), camera: camera, size: size)
        camera = drag.move(to: CGPoint(x: 30, y: 40), camera: camera, size: size)
        #expect(camera.yaw > before)
        #expect(camera.yaw - before < 0.5)
    }

    @Test func theGlobeNeverTipsOverOrJumps() {
        var camera = GlobeCamera.centered(onLat: 60, lng: 0)
        var drag = GlobeDrag(at: CGPoint(x: 200, y: 200), camera: camera, size: size)
        for i in 1...200 {
            // A wild scribble across the pole and off the ball.
            let p = CGPoint(x: 200 + 190 * sin(Double(i) / 9), y: 325 + 300 * cos(Double(i) / 14))
            let next = drag.move(to: p, camera: camera, size: size)
            #expect(abs(next.pitch) <= GlobeDrag.maxPitch)
            #expect(abs(next.yaw - camera.yaw) < 1.5)
            #expect(next.yaw.isFinite && next.pitch.isFinite)
            camera = next
        }
    }
}
