import Testing
import Foundation
import CoreGraphics
@testable import ClearSkies

// Tests for the globe maths (where pins go) and the filters.

struct GlobeMathTests {
    let size = CGSize(width: 400, height: 800)

    @Test func centeredPlaceLandsInTheMiddle() {
        let cam = GlobeCamera.centered(onLat: 0.5, lng: 114, tilt: 0)
        let v = GlobeMath.rotate(GlobeMath.unitVector(lat: 0.5, lng: 114), yaw: cam.yaw, pitch: cam.pitch)
        let p = GlobeMath.project(v, distance: cam.distance(in: size), size: size)
        #expect(p.visible)
        #expect(abs(p.point.x - 200) < 0.5)
        #expect(abs(p.point.y - 400) < 0.5)
    }

    @Test func farSideIsHidden() {
        let cam = GlobeCamera.centered(onLat: 0, lng: 114)
        // Directly opposite Borneo is the Pacific near Ecuador.
        let v = GlobeMath.rotate(GlobeMath.unitVector(lat: 0, lng: -66), yaw: cam.yaw, pitch: cam.pitch)
        #expect(!GlobeMath.project(v, distance: cam.distance(in: size), size: size).visible)
    }

    @Test func globeFillsAboutEightyFivePercentOfTheWidth() {
        let cam = GlobeCamera(yaw: 0, pitch: 0, zoom: 1)
        let r = GlobeMath.screenRadius(distance: cam.distance(in: size), size: size)
        #expect(abs(r - 168) < 2)     // 400 × 0.42
    }

    @Test func zoomingInMovesTheCameraCloser() {
        let near = GlobeCamera(yaw: 0, pitch: 0, zoom: 2).distance(in: size)
        let far = GlobeCamera(yaw: 0, pitch: 0, zoom: 1).distance(in: size)
        #expect(near < far)
    }

    @Test func eastIsToTheRight() {
        let cam = GlobeCamera.centered(onLat: 0, lng: 114, tilt: 0)
        let d = cam.distance(in: size)
        let west = GlobeMath.project(GlobeMath.rotate(GlobeMath.unitVector(lat: 0, lng: 100), yaw: cam.yaw, pitch: cam.pitch), distance: d, size: size)
        let east = GlobeMath.project(GlobeMath.rotate(GlobeMath.unitVector(lat: 0, lng: 130), yaw: cam.yaw, pitch: cam.pitch), distance: d, size: size)
        #expect(east.point.x > west.point.x)
    }

    @Test func northIsUp() {
        let cam = GlobeCamera.centered(onLat: 0, lng: 114, tilt: 0)
        let d = cam.distance(in: size)
        let north = GlobeMath.project(GlobeMath.rotate(GlobeMath.unitVector(lat: 20, lng: 114), yaw: cam.yaw, pitch: cam.pitch), distance: d, size: size)
        let south = GlobeMath.project(GlobeMath.rotate(GlobeMath.unitVector(lat: -20, lng: 114), yaw: cam.yaw, pitch: cam.pitch), distance: d, size: size)
        #expect(north.point.y < south.point.y)
    }

    @Test func nearbyPinsClusterAndFarOnesDont() {
        let points: [(id: Int, point: CGPoint)] = [
            (1, CGPoint(x: 100, y: 100)), (2, CGPoint(x: 110, y: 105)), (3, CGPoint(x: 300, y: 300)),
        ]
        let clusters = GlobeMath.cluster(points, radius: 30)
        #expect(clusters.count == 2)
        #expect(clusters.first { $0.members.contains(1) }?.members.sorted() == [1, 2])
    }
}

struct GlobeFilterTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func sky(hoursAgo: Double, country: String) -> Sky {
        Sky(id: UUID(), createdAt: now.addingTimeInterval(-hoursAgo * 3600), authorId: UUID(),
            city: "X", region: nil, countryCode: country, lat: 0, lng: 0, photoPath: "",
            condition: .clear, note: nil, aqi: nil, tags: [], status: .approved)
    }

    @Test func defaultShowsTheLastSevenDays() {
        let skies = [sky(hoursAgo: 1, country: "ID"), sky(hoursAgo: 100, country: "MY"), sky(hoursAgo: 200, country: "ID")]
        #expect(GlobeFilter().apply(to: skies, now: now).count == 2)
    }

    @Test func dayAndAllTimeWindows() {
        let skies = [sky(hoursAgo: 1, country: "ID"), sky(hoursAgo: 30, country: "ID"), sky(hoursAgo: 900, country: "ID")]
        #expect(GlobeFilter(window: .day).apply(to: skies, now: now).count == 1)
        #expect(GlobeFilter(window: .all).apply(to: skies, now: now).count == 3)
    }

    @Test func countryFilter() {
        let skies = [sky(hoursAgo: 1, country: "ID"), sky(hoursAgo: 2, country: "MY")]
        let result = GlobeFilter(window: .all, country: "MY").apply(to: skies, now: now)
        #expect(result.map(\.countryCode) == ["MY"])
    }

    @Test func aqiCategories() {
        #expect(SkyText.airQualityLevel(for: 30) == .good)
        #expect(SkyText.airQualityLevel(for: 80) == .moderate)
        #expect(SkyText.airQualityLevel(for: 186) == .unhealthy)
        #expect(SkyText.airQualityLevel(for: 320) == .hazardous)
    }
}

struct AreaSummaryTests {
    private func sky(_ level: SkyCondition, city: String = "Pekanbaru", aqi: Int? = nil, hoursAgo: Double = 1,
                     note: String? = nil, sample: Bool = false, lat: Double = 0.5, lng: Double = 101.4) -> Sky {
        Sky(id: UUID(), createdAt: Date().addingTimeInterval(-hoursAgo * 3600), authorId: UUID(), city: city, region: nil,
            countryCode: "ID", lat: lat, lng: lng, photoPath: "x", condition: level, note: note, aqi: aqi, tags: [],
            status: .approved, isSample: sample)
    }

    @Test func mostCommonLookWinsAndTiesGoToTheNewest() {
        #expect(AreaSummary(skies: [sky(.clear), sky(.fire), sky(.fire)]).dominant == .fire)
        #expect(AreaSummary(skies: [sky(.clear, hoursAgo: 5), sky(.rain, hoursAgo: 1)]).dominant == .rain)   // tie: newest wins
        #expect(!AreaSummary(skies: [sky(.clear), sky(.fire)]).hasMajority)               // a tie is not "mostly"
        #expect(AreaSummary(skies: [sky(.clear), sky(.fire), sky(.fire)]).hasMajority)
    }

    @Test func averagesOnlyThePostsThatHaveAnAQI() {
        let s = AreaSummary(skies: [sky(.haze, aqi: 100), sky(.haze, aqi: 200), sky(.haze)])
        #expect(s.averageAQI == 150)
        #expect(s.aqiCount == 2)
        #expect(AreaSummary(skies: [sky(.clear)]).averageAQI == nil)
    }

    @Test func titleIsTheMostCommonCityAndNotesSkipSamples() {
        let s = AreaSummary(skies: [sky(.haze, city: "Jambi"), sky(.haze, city: "Pekanbaru"), sky(.haze, city: "Pekanbaru"),
                                    sky(.haze, hoursAgo: 5, note: "Smells of smoke"), sky(.haze, note: "fake", sample: true)])
        #expect(s.title == "Pekanbaru")
        #expect(s.latestNote == "Smells of smoke")
    }

    @Test func centreSitsBetweenTheSkies() {
        let c = AreaSummary(skies: [sky(.haze, lat: 0, lng: 100), sky(.haze, lat: 0, lng: 110)]).center
        #expect(abs(c.lat) < 0.1)
        #expect(abs(c.lng - 105) < 0.2)
    }
}
