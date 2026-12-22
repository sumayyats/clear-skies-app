import Foundation

// Fake backend that lives in memory. Used when there is no Config.plist, and in tests.
// Everything disappears when the app quits, which is exactly what you want while designing.

final class MockSkyRepository: SkyRepository {
    private(set) var skies: [Sky]
    private(set) var reports: [(skyID: UUID, reason: String)] = []
    private let blocks: BlockList
    /// In mock mode there is no moderator, so new posts can approve themselves to be visible.
    private let autoApprove: Bool

    init(skies: [Sky] = [], blocks: BlockList = BlockList(), autoApprove: Bool = false) {
        self.skies = skies
        self.blocks = blocks
        self.autoApprove = autoApprove
    }

    func listApproved() async throws -> [Sky] {
        try rehearseOffline()
        return skies
            .filter { $0.status == .approved && !blocks.contains($0.authorId) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func create(_ draft: NewSky) async throws {
        try rehearseOffline()
        // Keep the photo in a temporary file so the sheet and list can show it.
        let path = "mock-\(UUID().uuidString).jpg"
        try? draft.photoJPEG.write(to: Self.photoFolder.appendingPathComponent(path))
        let sky = Sky(
            id: UUID(),
            createdAt: Date(),
            authorId: Self.deviceAuthorID,
            city: draft.city.name,
            region: draft.city.region,
            countryCode: draft.city.countryCode,
            lat: draft.city.lat,
            lng: draft.city.lng,
            photoPath: path,
            condition: draft.condition,
            note: draft.note,
            aqi: draft.aqi,
            tags: [],
            status: autoApprove ? .approved : .pending,
            temperatureC: draft.temperatureC
        )
        skies.append(sky)
    }

    func report(skyID: UUID, reason: String) async throws {
        try rehearseOffline()
        reports.append((skyID, reason))
    }

    /// To see the "You're offline" messages with sample data: start the app with the argument `-rehearseOffline`
    /// (Xcode: Product > Scheme > Edit Scheme > Run > Arguments). Only in builds from Xcode.
    private func rehearseOffline() throws {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-rehearseOffline") { throw URLError(.notConnectedToInternet) }
        #endif
    }

    func block(authorID: UUID) async {
        blocks.add(authorID)
    }

    func photoURL(for sky: Sky) -> URL? {
        let url = Self.photoFolder.appendingPathComponent(sky.photoPath)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    private static var photoFolder: URL { FileManager.default.temporaryDirectory }

    /// Stands in for the anonymous user id the real backend would give us.
    static let deviceAuthorID = UUID(uuidString: "00000000-0000-0000-0000-00000000A11C")!
}

// MARK: Sample skies (debug only, always labelled "Sample")

/// The sample pictures, taken from the Figma screens.
private enum SamplePhoto: String {
    case cloudy = "SamplePhotoCloudy", clear = "SamplePhotoClear", red = "SamplePhotoRed", haze = "SamplePhotoHaze"
}

extension City {
    /// The home city while the app runs with sample skies, until you choose your own.
    static let sampleHome = City(name: "London", region: "England", countryCode: "GB", lat: 51.5074, lng: -0.1278)
}

extension Sky {
    static func samples(now: Date = Date()) -> [Sky] {
        func make(_ city: String, _ region: String, _ cc: String, _ lat: Double, _ lng: Double,
                  _ level: SkyCondition, hoursAgo: Double, photo: SamplePhoto? = nil, note: String? = nil,
                  temperature: Double? = nil, aqi: Int? = nil) -> Sky {
            Sky(id: UUID(), createdAt: now.addingTimeInterval(-hoursAgo * 3600),
                authorId: UUID(), city: city, region: region, countryCode: cc, lat: lat, lng: lng,
                photoPath: "sample", condition: level, note: note, aqi: aqi, tags: [],
                status: .approved, isSample: true, samplePhoto: photo?.rawValue, temperatureC: temperature)
        }
        return [
            // The three London skies are the ones in the Figma place sheet.
            make("London", "England", "GB", 51.51, -0.13, .cloudy, hoursAgo: 2, photo: .cloudy, note: "Heavy clouds and gloomy.", temperature: 8),
            make("London", "England", "GB", 51.51, -0.13, .clear, hoursAgo: 5, photo: .clear, note: "Blue all afternoon."),
            make("London", "England", "GB", 51.51, -0.13, .clear, hoursAgo: 27, photo: .red),
            make("Palangka Raya", "Central Kalimantan", "ID", -2.21, 113.92, .smokeOrAsh, hoursAgo: 2, photo: .haze,
                 // The letter from the Figma letter screen.
                 note: "The sun has been a small orange coin all morning.\n\nIf you fly in this week, bring a mask. The river is still lovely.",
                 temperature: 27, aqi: 118),
            make("Sampit", "Central Kalimantan", "ID", -2.53, 112.95, .fire, hoursAgo: 3),
            make("Pontianak", "West Kalimantan", "ID", -0.03, 109.34, .smokeOrAsh, hoursAgo: 8, photo: .haze),
            make("Pekanbaru", "Riau", "ID", 0.51, 101.45, .haze, hoursAgo: 5, photo: .haze),
            make("Jambi", "Jambi", "ID", -1.61, 103.61, .haze, hoursAgo: 30, photo: .haze),
            make("Palembang", "South Sumatra", "ID", -2.98, 104.78, .smokeOrAsh, hoursAgo: 50, photo: .haze),
            make("Singapore", "", "SG", 1.35, 103.82, .haze, hoursAgo: 9, photo: .haze),
            make("Kuala Lumpur", "Kuala Lumpur", "MY", 3.14, 101.69, .haze, hoursAgo: 12, photo: .haze),
            make("Jayapura", "Papua", "ID", -2.53, 140.72, .clear, hoursAgo: 70, photo: .red),
            make("Jakarta", "Jakarta", "ID", -6.21, 106.85, .haze, hoursAgo: 1, photo: .haze),
            make("Sydney", "New South Wales", "AU", -33.87, 151.21, .clear, hoursAgo: 40, photo: .red),
            make("Manaus", "Amazonas", "BR", -3.12, -60.02, .smokeOrAsh, hoursAgo: 100, photo: .haze),
            make("Edinburgh", "Scotland", "GB", 55.95, -3.19, .haze, hoursAgo: 15, photo: .haze),
            make("Los Angeles", "California", "US", 34.05, -118.24, .haze, hoursAgo: 260, photo: .haze),
        ]
    }
}
