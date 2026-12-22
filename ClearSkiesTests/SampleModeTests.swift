import Testing
import Foundation
@testable import ClearSkies

// With sample skies, London is the example city.

@MainActor
struct SampleModeTests {
    private func freshDefaults() -> UserDefaults { UserDefaults(suiteName: "tests.\(UUID().uuidString)")! }

    @Test func londonIsTheSampleHomeCityButIsNeverSaved() {
        let defaults = freshDefaults()
        #expect(HomeCityStore(defaults: defaults, sample: .sampleHome).city?.name == "London")
        #expect(HomeCityStore(defaults: defaults).city == nil)
    }

    @Test func yourOwnCityWinsOverTheSample() {
        let defaults = freshDefaults()
        HomeCityStore(defaults: defaults).set(City(name: "Jakarta", region: nil, countryCode: "ID", lat: -6.21, lng: 106.85), byHand: false)
        let store = HomeCityStore(defaults: defaults, sample: .sampleHome)
        #expect(store.city?.name == "Jakarta")
        #expect(!store.isPickedByHand)
    }

    @Test func theGlobeOpensWithLondonInView() {
        let size = CGSize(width: 402, height: 650), c = GlobeMotion.opening
        let v = GlobeMath.rotate(GlobeMath.unitVector(lat: 51.51, lng: -0.13), yaw: c.yaw, pitch: c.pitch)
        let p = GlobeMath.project(v, distance: c.distance(in: size), size: size)
        #expect(p.visible)
        #expect(abs(p.point.x - 201) < 1)
        #expect(p.point.y < 325 && p.point.y > 200)
    }
}
