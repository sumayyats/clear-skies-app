import Foundation

// Search-as-you-type over the bundled cities file (Resources/cities.json, about 9,000 GeoNames cities made by
// Tools/make_cities.py, the biggest city first).
// Works offline. ("Use my location" is separate: see CityLocator.) Matching ignores case, accents, hyphens and
// apostrophes ("rondonia" finds "Rondônia", "xian" finds "Xi’an").
// Order: city names that START with what you typed, then names that CONTAIN it,
// then cities whose region or country matches. Within each group the biggest city comes first.

struct CitySearch {
    let cities: [City]
    /// The simplified name and region of every city, worked out once so typing stays quick.
    private let simple: [(name: String, region: String)]

    init(cities: [City]) {
        self.cities = cities
        simple = cities.map { (Self.normalize($0.name), Self.normalize($0.region ?? "")) }
    }

    /// The list in the app, read once and shared by every screen that searches.
    static let bundled = loadBundled()

    static func loadBundled(_ bundle: Bundle = .main) -> CitySearch {
        guard
            let url = bundle.url(forResource: "cities", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let cities = try? JSONDecoder().decode([City].self, from: data)
        else { return CitySearch(cities: []) }
        return CitySearch(cities: cities)
    }

    func search(_ query: String, limit: Int = 25) -> [City] {
        let q = Self.normalize(query)
        guard !q.isEmpty else { return [] }

        var starts: [City] = [], contains: [City] = [], around: [City] = []
        var countryMatches: [String: Bool] = [:]       // each country name is only looked up once
        for (city, text) in zip(cities, simple) {
            if text.name.hasPrefix(q) {
                starts.append(city)
                if starts.count == limit { break }      // nothing further down the list can come before these
            } else if text.name.contains(q) {
                contains.append(city)
            } else if text.region.hasPrefix(q) {
                around.append(city)
            } else {
                let code = city.countryCode
                let matches = countryMatches[code]
                    ?? (Self.normalize(Self.countryName(code)).hasPrefix(q) || Self.normalize(code) == q)
                countryMatches[code] = matches
                if matches { around.append(city) }
            }
        }
        return Array((starts + contains + around).prefix(limit))
    }

    static func normalize(_ text: String) -> String {
        var simple = text.lowercased()
        if !simple.utf8.allSatisfy({ $0 < 128 }) {
            simple = simple.folding(options: .diacriticInsensitive, locale: nil)
            // Letters iOS doesn't see as "a letter with an accent".
            for (special, plain) in [("ł", "l"), ("ø", "o"), ("đ", "d"), ("ı", "i"), ("æ", "ae"), ("œ", "oe"),
                                     ("ß", "ss"), ("ð", "d"), ("þ", "th"), ("’", ""), ("‘", ""), ("–", " ")] {
                simple = simple.replacingOccurrences(of: special, with: plain)
            }
        }
        return simple.replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "-", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// English country name, so typing "Indonesia" finds Indonesian cities.
    static func countryName(_ code: String) -> String {
        if let name = CountryNames.overrides[code.uppercased()] { return name }
        return Locale(identifier: "en").localizedString(forRegionCode: code) ?? code
    }
}
