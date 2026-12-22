import Foundation

// The fuller weather for the place sheet: today's weather, air quality and four details.
// From Open-Meteo, like the weather pill. Only the city's centre point (rounded) is sent.
// A value that can't be loaded stays nil and the screen says so. Nothing is ever guessed.

struct PlaceWeather: Equatable {
    var now: CityWeather
    var feelsLikeC: Double?
    var windKmh: Double?
    var humidity: Int?         // percent
    var rainChance: Int?       // percent, the highest chance today
    var airQuality: Int?       // US AQI
}

extension OpenMeteoWeather {
    func place(lat: Double, lng: Double) async throws -> PlaceWeather {
        // Both questions are asked at the same time. Air quality may fail without losing the weather.
        async let air = try? airQuality(lat: lat, lng: lng)
        var weather = try await Self.parsePlace(fetch("https://api.open-meteo.com/v1/forecast", lat: lat, lng: lng, extra: [
            .init(name: "current", value: "temperature_2m,weather_code,apparent_temperature,wind_speed_10m,relative_humidity_2m"),
            .init(name: "daily", value: "precipitation_probability_max"),
            .init(name: "forecast_days", value: "1"),
        ]))
        weather.airQuality = await air
        return weather
    }

    private func airQuality(lat: Double, lng: Double) async throws -> Int {
        try await Self.parseAirQuality(fetch("https://air-quality-api.open-meteo.com/v1/air-quality", lat: lat, lng: lng,
                                             extra: [.init(name: "current", value: "us_aqi")]))
    }

    private func fetch(_ address: String, lat: Double, lng: Double, extra: [URLQueryItem]) async throws -> Data {
        var parts = URLComponents(string: address)!
        parts.queryItems = [
            .init(name: "latitude", value: String(format: "%.2f", lat)),
            .init(name: "longitude", value: String(format: "%.2f", lng)),
            .init(name: "timezone", value: "auto"),
        ] + extra
        let (data, response) = try await URLSession.shared.data(for: URLRequest(url: parts.url!, timeoutInterval: 10))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }

    // MARK: Reading the replies

    private struct PlaceReply: Decodable {
        struct Current: Decodable {
            let apparent_temperature: Double?
            let wind_speed_10m: Double?
            let relative_humidity_2m: Double?
        }
        struct Daily: Decodable { let precipitation_probability_max: [Double?]? }
        let current: Current
        let daily: Daily?
    }

    static func parsePlace(_ data: Data) throws -> PlaceWeather {
        let now = try parse(data)
        let reply = try JSONDecoder().decode(PlaceReply.self, from: data)
        let rain = reply.daily?.precipitation_probability_max?.first ?? nil
        return PlaceWeather(now: now,
                            feelsLikeC: reply.current.apparent_temperature,
                            windKmh: reply.current.wind_speed_10m,
                            humidity: reply.current.relative_humidity_2m.map { Int($0.rounded()) },
                            rainChance: rain.map { Int($0.rounded()) })
    }

    private struct AirReply: Decodable {
        struct Current: Decodable { let us_aqi: Double }
        let current: Current
    }

    static func parseAirQuality(_ data: Data) throws -> Int {
        Int(try JSONDecoder().decode(AirReply.self, from: data).current.us_aqi.rounded())
    }
}
