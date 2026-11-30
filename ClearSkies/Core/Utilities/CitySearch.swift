import Foundation

// Search-as-you-type over the bundled cities file (Resources/cities.json).
// Works offline. ("Use my location" is separate: see CityLocator.) Matching ignores case and accents ("rondonia" finds "Rondônia").
// Order: city names that START with what you typed, then names that CONTAIN it,
// then cities whose region or country matches.

struct CitySearch {
    let cities: [City]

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

        let scored: [(score: Int, city: City)] = cities.compactMap { city in
            let name = Self.normalize(city.name)
            if name.hasPrefix(q) { return (0, city) }
            if name.contains(q) { return (1, city) }
            let region = Self.normalize(city.region ?? "")
            let country = Self.normalize(Self.countryName(city.countryCode))
            if region.hasPrefix(q) || country.hasPrefix(q) || Self.normalize(city.countryCode) == q {
                return (2, city)
            }
            return nil
        }
        return scored
            .sorted { $0.score != $1.score ? $0.score < $1.score : $0.city.name < $1.city.name }
            .prefix(limit)
            .map(\.city)
    }

    static func normalize(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// English country name, so typing "Indonesia" finds Indonesian cities.
    static func countryName(_ code: String) -> String {
        if let name = CountryNames.overrides[code.uppercased()] { return name }
        return Locale(identifier: "en").localizedString(forRegionCode: code) ?? code
    }
}
