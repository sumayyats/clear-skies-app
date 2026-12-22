import Testing
import Foundation
import ImageIO
@testable import ClearSkies

// Tests for writing, sending and finding letters.

@MainActor
struct LetterTests {
    private let london = City(name: "London", region: "England", countryCode: "GB", lat: 51.5074, lng: -0.1278)
    private let kuching = City(name: "Kuching", region: "Sarawak", countryCode: "MY", lat: 1.55, lng: 110.34)

    private func sky(in city: City, note: String?, hoursAgo: Double = 0) -> Sky {
        Sky(id: UUID(), createdAt: Date().addingTimeInterval(-hoursAgo * 3600), authorId: UUID(),
            city: city.name, region: city.region, countryCode: city.countryCode, lat: city.lat, lng: city.lng,
            photoPath: "x.jpg", condition: .cloudy, note: note, aqi: nil, tags: [], status: .approved)
    }

    // MARK: The 400 character limit

    @Test func shortLettersStayAsTheyAre() {
        #expect(LetterText.limited("Grey all day.") == "Grey all day.")
    }

    @Test func longLettersAreCutAtTheLimit() {
        #expect(LetterText.limited(String(repeating: "a", count: 500)).count == LetterText.limit)
    }

    @Test func emojiAreCountedLikeTheDatabaseAndNeverCutInHalf() {
        let family = "👨‍👩‍👧"      // looks like one character, stored as five
        #expect(LetterText.length(family) == 5)
        let text = String(repeating: "a", count: 398) + family
        #expect(LetterText.limited(text) == String(repeating: "a", count: 398))
    }

    // MARK: Which letters you get

    @Test func onlyLettersFromSavedPlacesNewestFirst() {
        let old = sky(in: london, note: "Old", hoursAgo: 5), new = sky(in: london, note: "New", hoursAgo: 1)
        let elsewhere = sky(in: kuching, note: "Hot"), photoOnly = sky(in: london, note: "  \n")
        #expect([old, elsewhere, photoOnly, new].letters(from: [london]).map(\.id) == [new.id, old.id])
        #expect([old, new].letters(from: []).isEmpty)
    }

    // MARK: Writing and sending

    private func modelReadyToSend(weather: PlaceWeather?) throws -> PostSkyModel {
        let model = PostSkyModel { _ in weather }
        model.usePhoto(try ImageProcessorTests.makeJPEGWithGPS(width: 1200, height: 900))
        model.condition = .cloudy
        model.city = london
        model.step = .letter
        return model
    }

    @Test func sendingKeepsTheLetterAndTheWeather() async throws {
        let weather = PlaceWeather(now: CityWeather(temperatureC: 8, sky: .cloudy), airQuality: 42)
        let model = try modelReadyToSend(weather: weather)
        await model.loadWeather()
        model.letter = "  Take a light coat.\n"
        let repo = MockSkyRepository(autoApprove: true)
        #expect(await model.submit(using: repo))
        #expect(model.step == .sent)
        #expect(repo.skies[0].letter == "Take a light coat.")
        #expect(repo.skies[0].temperatureC == 8)
        #expect(repo.skies[0].aqi == 42)
    }

    @Test func aPhotoWithoutALetterOrWeatherStillSends() async throws {
        let model = try modelReadyToSend(weather: nil)
        await model.loadWeather()
        let repo = MockSkyRepository(autoApprove: true)
        #expect(await model.submit(using: repo))
        #expect(repo.skies[0].letter == nil)
        #expect(repo.skies[0].temperatureC == nil)
    }

    @Test func changingTheCityForgetsTheOldWeather() async throws {
        let model = try modelReadyToSend(weather: PlaceWeather(now: CityWeather(temperatureC: 8, sky: .cloudy)))
        await model.loadWeather()
        #expect(model.weather != nil)
        model.city = kuching
        #expect(model.weather == nil)
    }

    @Test func aLetterNeedsACity() async throws {
        let model = try modelReadyToSend(weather: nil)
        model.city = nil
        #expect(!model.canGoOn)
        #expect(await model.submit(using: MockSkyRepository()) == false)
    }

    @Test func theSmallPhotoIsSmallAndHasNoLocation() throws {
        let small = try ImageProcessor.thumbnail(ImageProcessorTests.makeJPEGWithGPS(width: 1600, height: 1200))
        let facts = ImageProcessorTests.properties(of: small)
        #expect((facts[kCGImagePropertyPixelWidth] as? Int) == 400)
        #expect(facts[kCGImagePropertyGPSDictionary] == nil)
    }
}
