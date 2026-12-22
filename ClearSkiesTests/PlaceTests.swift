import Testing
import Foundation
@testable import ClearSkies

// Tests for the place sheet: which skies belong to a place, saved places, short times and the weather details.

@MainActor
struct PlaceTests {
    private func sky(_ city: String, lat: Double, lng: Double, hoursAgo: Double = 1) -> Sky {
        Sky(id: UUID(), createdAt: Date().addingTimeInterval(-hoursAgo * 3600), authorId: UUID(), city: city, region: nil,
            countryCode: "GB", lat: lat, lng: lng, photoPath: "x", condition: .cloudy, note: nil, aqi: nil, tags: [],
            status: .approved)
    }
    private let london = City(name: "London", region: "England", countryCode: "GB", lat: 51.51, lng: -0.13)

    @Test func aSearchedCityOnlyGetsSkiesNearby() {
        let skies = [sky("London", lat: 51.51, lng: -0.13, hoursAgo: 5), sky("Edinburgh", lat: 55.95, lng: -3.19),
                     sky("London", lat: 51.51, lng: -0.13, hoursAgo: 2)]
        let place = Place(city: london, among: skies)
        #expect(place.skies.map(\.id) == [skies[2].id, skies[0].id])      // newest first, no Edinburgh
        #expect(Place(city: london, among: []).skies.isEmpty)
    }

    @Test func aBubbleIsNamedAfterItsMostCommonCity() {
        let skies = [sky("Watford", lat: 51.66, lng: -0.39), sky("London", lat: 51.51, lng: -0.13), sky("London", lat: 51.51, lng: -0.13)]
        #expect(Place(skies: skies)?.city.name == "London")
        #expect(Place(skies: []) == nil)
    }

    @Test func savedPlacesAreRememberedAndCanBeRemoved() {
        let defaults = UserDefaults(suiteName: "tests.\(UUID().uuidString)")!
        let saved = SavedPlaces(defaults: defaults)
        saved.toggle(london)
        #expect(SavedPlaces(defaults: defaults).contains(london))
        saved.toggle(london)
        #expect(SavedPlaces(defaults: defaults).cities.isEmpty)
    }

    @Test func aBrokenSavedValueMeansNothingSaved() {
        let defaults = UserDefaults(suiteName: "tests.\(UUID().uuidString)")!
        defaults.set(Data("nope".utf8), forKey: "savedPlaces")
        #expect(SavedPlaces(defaults: defaults).cities.isEmpty)
    }

    @Test func shortTimes() {
        let now = Date()
        func ago(_ minutes: Double) -> String { SkyText.shortAgo(now.addingTimeInterval(-minutes * 60), now: now) }
        #expect(ago(0) == "Just now")
        #expect(ago(5) == "5m ago")
        #expect(ago(125) == "2h ago")
        #expect(ago(27 * 60) == "Yesterday")
        #expect(ago(75 * 60) == "3d ago")
    }

    @Test func readsThePlaceWeather() throws {
        let json = #"{"current":{"temperature_2m":8.2,"weather_code":3,"apparent_temperature":5.9,"wind_speed_10m":14.4,"relative_humidity_2m":81},"daily":{"precipitation_probability_max":[20]}}"#
        let weather = try OpenMeteoWeather.parsePlace(Data(json.utf8))
        #expect(weather.now == CityWeather(temperatureC: 8.2, sky: .cloudy))
        #expect(weather.feelsLikeC == 5.9)
        #expect(weather.windKmh == 14.4)
        #expect(weather.humidity == 81)
        #expect(weather.rainChance == 20)
        #expect(weather.airQuality == nil)       // comes separately
        #expect(try OpenMeteoWeather.parseAirQuality(Data(#"{"current":{"us_aqi":32}}"#.utf8)) == 32)
    }

    @Test func missingDetailsStayEmptyInsteadOfGuessed() throws {
        let json = #"{"current":{"temperature_2m":8,"weather_code":0},"daily":{"precipitation_probability_max":[null]}}"#
        let weather = try OpenMeteoWeather.parsePlace(Data(json.utf8))
        #expect(weather.humidity == nil)
        #expect(weather.rainChance == nil)
    }

    @Test func theCameraKnowsWhatItIsLookingAt() {
        for spot in [(lat: 51.5, lng: -0.1), (lat: -33.9, lng: 151.2), (lat: 34.0, lng: -118.2)] {
            let c = GlobeCamera.centered(onLat: spot.lat, lng: spot.lng, tilt: 0, zoom: 2).centre
            #expect(abs(c.lat - spot.lat) < 0.001)
            #expect(abs(c.lng - spot.lng) < 0.001)
        }
    }
}
