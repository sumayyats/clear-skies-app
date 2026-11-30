import Foundation
import Observation

// The brain behind the little weather pill at the top of the globe.
//  - First time: shows "Use my location". Nothing is asked until you tap it.
//  - After you tap: finds your nearest city, remembers JUST that city on this phone, shows its weather.
//  - Later launches: shows the remembered city straight away; if you already allowed location it also
//    quietly refreshes the city (no new question).

@Observable
final class LocalWeatherModel {
    enum State: Equatable {
        case idle
        case locating
        case ready(City, CityWeather?)    // weather arrives a moment after the city
        case denied
        case noCity
        case failed
    }

    private(set) var state: State = .idle

    private let search = CitySearch.loadBundled()
    private let weather: WeatherProviding
    @ObservationIgnored private let defaults: UserDefaults
    private let key = "homeCity"
    private let refreshesLocation: Bool    // false in tests, so they don't depend on this phone's permission

    init(weather: WeatherProviding = OpenMeteoWeather(), defaults: UserDefaults = .standard, refreshesLocation: Bool = true) {
        self.refreshesLocation = refreshesLocation
        self.weather = weather
        self.defaults = defaults
        if let saved = Self.loadCity(defaults, key) { state = .ready(saved, nil) }
    }

    /// Called when the globe appears.
    func start() async {
        if case .ready(let city, _) = state { await loadWeather(for: city) }
        if refreshesLocation && CityLocator.isAlreadyAllowed { await detect() }
    }

    /// Called when the person taps the pill (or silently on launch if already allowed).
    func detect() async {
        if case .ready = state {} else { state = .locating }
        do {
            let city = try await CityLocator.currentCity(in: search)
            save(city)
            state = .ready(city, nil)
            await loadWeather(for: city)
        } catch CityLocator.Failure.denied {
            state = .denied
        } catch CityLocator.Failure.noCityNearby {
            state = .noCity
        } catch {
            // Keep showing the remembered city if we have one; otherwise offer a retry.
            if let saved = Self.loadCity(defaults, key) { state = .ready(saved, nil) } else { state = .failed }
        }
    }

    private func loadWeather(for city: City) async {
        guard let result = try? await weather.current(lat: city.lat, lng: city.lng) else { return }
        // Only apply it if the person is still looking at this same city.
        if case .ready(let current, _) = state, current == city { state = .ready(city, result) }
    }

    // City only, never coordinates. Wrapped so a bad saved value can never crash.
    private func save(_ city: City) {
        guard let data = try? JSONEncoder().encode(city) else { return }
        defaults.set(data, forKey: key)
    }

    private static func loadCity(_ defaults: UserDefaults, _ key: String) -> City? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(City.self, from: $0) }
    }
}
