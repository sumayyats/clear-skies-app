import Foundation

// Today's weather for a city, from Open-Meteo (open-meteo.com, free, no account, CC BY 4.0).
// Privacy: we send ONLY the city's centre point (rounded), never the phone's exact position.

struct CityWeather: Equatable {
    var temperatureC: Double
    var sky: HazeLevel      // clear / cloudy / rainy / hazy, so it shares the pin colours and icons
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
        return CityWeather(temperatureC: reply.current.temperature_2m, sky: sky(forWMO: reply.current.weather_code))
    }

    /// Open-Meteo uses the standard WMO weather codes. We squeeze them into our sky tags.
    static func sky(forWMO code: Int) -> HazeLevel {
        switch code {
        case 0, 1: .clear
        case 2, 3: .cloudy
        case 45, 48: .hazy                       // fog
        case 51...67, 80...82, 95...99: .rainy   // drizzle, rain, showers, thunderstorms
        default: .cloudy                         // snow and anything unusual
        }
    }
}
