import Foundation

// Today's weather for a city, from Open-Meteo (open-meteo.com, free, no account, CC BY 4.0).
// Privacy: we send ONLY the city's centre point (rounded), never the phone's exact position.

struct CityWeather: Equatable {
    var temperatureC: Double
    var sky: SkyCondition          // the closest of our ten choices, for the icon
    /// Set when the weather has no matching choice, so we say the true word instead of a wrong one.
    var special: Special? = nil

    enum Special { case fog, snow }

    /// What to write: "Snow", or simply the condition's name.
    var name: String {
        switch special {
        case .fog: String(localized: "Fog")
        case .snow: String(localized: "Snow")
        case nil: sky.spokenName
        }
    }
}

protocol WeatherProviding {
    func current(lat: Double, lng: Double) async throws -> CityWeather
}

struct OpenMeteoWeather: WeatherProviding {
    func current(lat: Double, lng: Double) async throws -> CityWeather {
        var parts = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        parts.queryItems = [
            .init(name: "latitude", value: String(format: "%.2f", lat)),
            .init(name: "longitude", value: String(format: "%.2f", lng)),
            .init(name: "current", value: "temperature_2m,weather_code"),
            .init(name: "timezone", value: "auto"),
        ]
        let request = URLRequest(url: parts.url!, timeoutInterval: 10)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try Self.parse(data)
    }

    private struct Reply: Decodable {
        struct Current: Decodable {
            let temperature_2m: Double
            let weather_code: Int
        }
        let current: Current
    }

    static func parse(_ data: Data) throws -> CityWeather {
        let reply = try JSONDecoder().decode(Reply.self, from: data)
        return CityWeather(temperatureC: reply.current.temperature_2m, sky: sky(forWMO: reply.current.weather_code),
                           special: special(forWMO: reply.current.weather_code))
    }

    /// Open-Meteo uses the standard WMO weather codes. We match each to the closest of our choices.
    /// It never says Haze, Smoke, Fire or Flood: a weather code can't tell us that.
    static func sky(forWMO code: Int) -> SkyCondition {
        switch code {
        case 0, 1: .clear
        case 65, 67, 82, 95...99: .heavyRain     // heavy rain, violent showers, thunderstorms
        case 51...66, 80, 81: .rain              // drizzle, rain, showers
        default: .cloudy                         // clouds, fog, snow and anything unusual
        }
    }

    /// Fog and snow have no choice of their own: they use the cloud icon with their real name.
    static func special(forWMO code: Int) -> CityWeather.Special? {
        switch code {
        case 45, 48: .fog
        case 71...77, 85, 86: .snow
        default: nil
        }
    }
}
