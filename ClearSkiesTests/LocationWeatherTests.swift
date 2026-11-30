import Testing
import Foundation
@testable import ClearSkies

struct NearestCityTests {
    private let search = CitySearch(cities: [
        City(name: "Kuching", region: "Sarawak", countryCode: "MY", lat: 1.5535, lng: 110.3593),
        City(name: "Pontianak", region: "West Kalimantan", countryCode: "ID", lat: -0.0263, lng: 109.3425),
    ])

    @Test func findsTheClosestCity() {
        // A few km outside Kuching.
        #expect(search.nearest(lat: 1.60, lng: 110.40, maxKm: 200)?.name == "Kuching")
        #expect(search.nearest(lat: -0.2, lng: 109.3, maxKm: 200)?.name == "Pontianak")
    }

    @Test func nothingWhenTooFarFromEveryCity() {
        // Middle of the Pacific.
        #expect(search.nearest(lat: 0, lng: -150, maxKm: 200) == nil)
    }

    @Test func realCitiesFileFindsJakarta() {
        let all = CitySearch.loadBundled()
        #expect(all.nearest(lat: -6.2, lng: 106.85, maxKm: 200)?.name == "Jakarta")
    }
}

struct WeatherTests {
    @Test func weatherCodesBecomeSkyTags() {
        #expect(OpenMeteoWeather.sky(forWMO: 0) == .clear)
        #expect(OpenMeteoWeather.sky(forWMO: 3) == .cloudy)
        #expect(OpenMeteoWeather.sky(forWMO: 45) == .hazy)
        #expect(OpenMeteoWeather.sky(forWMO: 61) == .rainy)
        #expect(OpenMeteoWeather.sky(forWMO: 95) == .rainy)
        #expect(OpenMeteoWeather.sky(forWMO: 73) == .cloudy)   // snow falls back to cloudy
    }

    @Test func readsAnOpenMeteoReply() throws {
        let json = #"{"latitude":1.55,"longitude":110.36,"current":{"time":"2026-11-25T11:00","temperature_2m":31.4,"weather_code":2}}"#
        let weather = try OpenMeteoWeather.parse(Data(json.utf8))
        #expect(weather == CityWeather(temperatureC: 31.4, sky: .cloudy))
    }

    @Test func aBrokenReplyThrowsInsteadOfCrashing() {
        #expect(throws: (any Error).self) { try OpenMeteoWeather.parse(Data("nope".utf8)) }
    }
}

struct LocalWeatherModelTests {
    private func freshDefaults() -> UserDefaults {
        let name = "test-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    private struct FakeWeather: WeatherProviding {
        func current(lat: Double, lng: Double) async throws -> CityWeather { CityWeather(temperatureC: 30, sky: .rainy) }
    }

    @Test func startsIdleUntilTheUserTaps() {
        #expect(LocalWeatherModel(weather: FakeWeather(), defaults: freshDefaults()).state == .idle)
    }

    @Test func showsTheRememberedCityAndItsWeather() async {
        let defaults = freshDefaults()
        let kuching = City(name: "Kuching", region: "Sarawak", countryCode: "MY", lat: 1.55, lng: 110.36)
        defaults.set(try? JSONEncoder().encode(kuching), forKey: "homeCity")
        let model = LocalWeatherModel(weather: FakeWeather(), defaults: defaults, refreshesLocation: false)
        #expect(model.state == .ready(kuching, nil))
        await model.start()
        #expect(model.state == .ready(kuching, CityWeather(temperatureC: 30, sky: .rainy)))
    }

    @Test func aCorruptSavedCityIsIgnored() {
        let defaults = freshDefaults()
        defaults.set(Data("junk".utf8), forKey: "homeCity")
        #expect(LocalWeatherModel(weather: FakeWeather(), defaults: defaults).state == .idle)
    }
}
