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
        #expect(OpenMeteoWeather.sky(forWMO: 45) == .cloudy)
        #expect(OpenMeteoWeather.sky(forWMO: 61) == .rain)
        #expect(OpenMeteoWeather.sky(forWMO: 65) == .heavyRain)
        #expect(OpenMeteoWeather.sky(forWMO: 95) == .heavyRain)
        #expect(OpenMeteoWeather.sky(forWMO: 73) == .cloudy)   // snow falls back to cloudy
    }

    @Test func fogAndSnowKeepTheirRealNames() {
        // Fog must never be called Haze, and snow must not read as "Cloudy".
        #expect(OpenMeteoWeather.special(forWMO: 45) == .fog)
        #expect(OpenMeteoWeather.special(forWMO: 73) == .snow)
        #expect(OpenMeteoWeather.special(forWMO: 3) == nil)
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
        func current(lat: Double, lng: Double) async throws -> CityWeather { CityWeather(temperatureC: 30, sky: .rain) }
    }

    private let kuching = City(name: "Kuching", region: "Sarawak", countryCode: "MY", lat: 1.55, lng: 110.36)
    private let pontianak = City(name: "Pontianak", region: "West Kalimantan", countryCode: "ID", lat: -0.03, lng: 109.34)
    private let rainy = CityWeather(temperatureC: 30, sky: .rain)

    private func makeModel(_ defaults: UserDefaults) -> LocalWeatherModel {
        LocalWeatherModel(home: HomeCityStore(defaults: defaults), weather: FakeWeather())
    }

    @Test func startsIdleUntilTheUserTaps() {
        #expect(makeModel(freshDefaults()).state == .idle)
    }

    @Test func showsTheRememberedCityAndItsWeather() async {
        let defaults = freshDefaults()
        // Saved the way older versions of the app saved it (same "homeCity" key).
        defaults.set(try? JSONEncoder().encode(kuching), forKey: "homeCity")
        let model = makeModel(defaults)
        #expect(model.state == .ready(kuching, nil))
        await model.start()
        #expect(model.state == .ready(kuching, rainy))
    }

    private final class CountingWeather: WeatherProviding {
        var calls = 0
        func current(lat: Double, lng: Double) async throws -> CityWeather {
            calls += 1
            return CityWeather(temperatureC: Double(calls), sky: .clear)
        }
    }

    @Test func oldWeatherIsLoadedAgainButFreshWeatherIsNot() async {
        let defaults = freshDefaults()
        defaults.set(try? JSONEncoder().encode(kuching), forKey: "homeCity")
        let weather = CountingWeather()
        let model = LocalWeatherModel(home: HomeCityStore(defaults: defaults), weather: weather)
        await model.refreshIfOld()                                   // nothing yet: loads
        await model.refreshIfOld()                                   // just loaded: doesn't
        #expect(weather.calls == 1)
        await model.refreshIfOld(now: Date().addingTimeInterval(LocalWeatherModel.freshFor + 60))
        #expect(weather.calls == 2)
        #expect(model.state == .ready(kuching, CityWeather(temperatureC: 2, sky: .clear)))
    }

    @Test func aCorruptSavedCityIsIgnored() {
        let defaults = freshDefaults()
        defaults.set(Data("junk".utf8), forKey: "homeCity")
        #expect(makeModel(defaults).state == .idle)
    }

    @Test func choosingACityShowsItsWeatherAndSavesIt() async {
        let defaults = freshDefaults()
        let model = makeModel(defaults)
        await model.choose(pontianak)
        #expect(model.state == .ready(pontianak, rainy))
        #expect(model.home.city == pontianak)
        #expect(model.home.isPickedByHand)
        // A fresh launch still shows it.
        #expect(makeModel(defaults).state == .ready(pontianak, nil))
    }

    @Test func switchingCitiesReplacesTheOldOne() async {
        let model = makeModel(freshDefaults())
        await model.choose(kuching)
        await model.choose(pontianak)
        #expect(model.state == .ready(pontianak, rainy))
    }

    @Test func forgettingGoesBackToUseMyLocation() async {
        let defaults = freshDefaults()
        let model = makeModel(defaults)
        await model.choose(kuching)
        model.forget()
        #expect(model.state == .idle)
        #expect(model.home.city == nil)
        #expect(makeModel(defaults).state == .idle)
    }
}

struct HomeCityStoreTests {
    private func freshDefaults() -> UserDefaults {
        let name = "test-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    private let kuching = City(name: "Kuching", region: "Sarawak", countryCode: "MY", lat: 1.55, lng: 110.36)

    @Test func emptyByDefault() {
        let store = HomeCityStore(defaults: freshDefaults())
        #expect(store.city == nil)
        #expect(!store.isPickedByHand)
    }

    @Test func remembersTheCityAndHowItWasSet() {
        let defaults = freshDefaults()
        HomeCityStore(defaults: defaults).set(kuching, byHand: true)
        let again = HomeCityStore(defaults: defaults)
        #expect(again.city == kuching)
        #expect(again.isPickedByHand)

        again.set(kuching, byHand: false)
        #expect(!HomeCityStore(defaults: defaults).isPickedByHand)
    }

    @Test func clearForgetsEverything() {
        let defaults = freshDefaults()
        let store = HomeCityStore(defaults: defaults)
        store.set(kuching, byHand: true)
        store.clear()
        #expect(store.city == nil)
        #expect(HomeCityStore(defaults: defaults).city == nil)
        #expect(!HomeCityStore(defaults: defaults).isPickedByHand)
    }

    @Test func aCityFromOlderVersionsCountsAsFoundByLocation() {
        // Before this setting existed, only "Use my location" saved a city, under the same key.
        let defaults = freshDefaults()
        defaults.set(try? JSONEncoder().encode(kuching), forKey: "homeCity")
        let store = HomeCityStore(defaults: defaults)
        #expect(store.city == kuching)
        #expect(!store.isPickedByHand)
    }
}

struct DistanceFromHomeTests {
    private let us = Locale(identifier: "en_US")
    private let kuching = City(name: "Kuching", region: "Sarawak", countryCode: "MY", lat: 1.5535, lng: 110.3593)

    private func sky(lat: Double, lng: Double) -> Sky {
        Sky(id: UUID(), createdAt: Date(), authorId: UUID(), city: "Somewhere", region: nil, countryCode: "ID",
            lat: lat, lng: lng, photoPath: "", condition: .clear, note: nil, aqi: nil, tags: [], status: .approved)
    }

    @Test func greatCircleDistanceIsRight() {
        // Kuching to Pontianak is about 210 km as the crow flies.
        let km = GeoDistance.km(lat1: 1.5535, lng1: 110.3593, lat2: -0.0263, lng2: 109.3425)
        #expect(km > 200 && km < 220)
        #expect(GeoDistance.km(lat1: 1, lng1: 2, lat2: 1, lng2: 2) == 0)
    }

    @Test func noHomeCityMeansNoLine() {
        #expect(SkyText.distanceFromHome(sky(lat: 0, lng: 0), home: nil) == nil)
    }

    @Test func sameCitySaysHome() {
        #expect(SkyText.distanceFromHome(sky(lat: 1.5535, lng: 110.3593), home: kuching, locale: us) == "In your home city")
    }

    @Test func farAwayIsRoundedToTensOfKm() {
        // Pontianak is about 209 km from Kuching, shown as 210.
        #expect(SkyText.distanceFromHome(sky(lat: -0.0263, lng: 109.3425), home: kuching, locale: us) == "About 210 km from Kuching")
    }

    @Test func nearbyIsRoundedToWholeKm() {
        // About 0.2° of latitude north of Kuching: roughly 22 km.
        #expect(SkyText.distanceFromHome(sky(lat: 1.7535, lng: 110.3593), home: kuching, locale: us) == "About 22 km from Kuching")
    }
}
