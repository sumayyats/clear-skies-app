import Foundation
import Observation

// The brain behind the little weather pill at the top of the globe (and the Home city screen in Settings).
//  - First time: shows "Use my location". Nothing is asked until you tap it (or pick a city in Settings).
//  - After you tap: finds your nearest city, saves it as your home city (HomeCityStore), shows its weather.
//  - Picked a city by hand in Settings: shows that city and never replaces it with your location.
//  - Later launches: shows the home city straight away; if it came from location and you already allowed
//    location, it also quietly refreshes the city (no new question).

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
    /// Why the last "Use my location" didn't work, when we kept showing your home city anyway.
    /// The Home city screen shows this as a kind sentence. Nil when the last try worked.
    private(set) var lastProblem: CityLocator.Failure?

    let home: HomeCityStore
    private let search = CitySearch.loadBundled()
    private let weather: WeatherProviding
    private let refreshesLocation: Bool    // false in tests, so they don't depend on this phone's permission

    init(home: HomeCityStore, weather: WeatherProviding = OpenMeteoWeather(), refreshesLocation: Bool = true) {
        self.home = home
        self.weather = weather
        self.refreshesLocation = refreshesLocation
        if let saved = home.city { state = .ready(saved, nil) }
    }

    /// Called when the globe appears.
    func start() async {
        if case .ready(let city, _) = state { await loadWeather(for: city) }
        // A city picked by hand stays put: no quiet location refresh.
        if refreshesLocation && !home.isPickedByHand && CityLocator.isAlreadyAllowed { await detect() }
    }

    /// Called when the person taps the pill or "Use my location" in Settings (or silently on launch if already allowed).
    func detect() async {
        if case .ready = state {} else { state = .locating }
        do {
            let city = try await CityLocator.currentCity(in: search)
            lastProblem = nil
            home.set(city, byHand: false)
            await show(city)
        } catch {
            let problem = (error as? CityLocator.Failure) ?? .unavailable
            lastProblem = problem
            // Keep showing the home city if we have one; otherwise say what went wrong.
            if let saved = home.city {
                state = .ready(saved, currentWeather(for: saved))
            } else {
                switch problem {
                case .denied: state = .denied
                case .noCityNearby: state = .noCity
                case .unavailable: state = .failed
                }
            }
        }
    }

    /// Called when the person picks a city in Settings > Home city.
    func choose(_ city: City) async {
        lastProblem = nil
        home.set(city, byHand: true)
        await show(city)
    }

    /// Called from Settings > Home city > "Remove home city". The pill goes back to "Use my location".
    func forget() {
        home.clear()
        lastProblem = nil
        state = .idle
    }

    // MARK: Private

    private func show(_ city: City) async {
        // Keep the weather we already have if it's the same city (no flicker).
        state = .ready(city, currentWeather(for: city))
        await loadWeather(for: city)
    }

    private func currentWeather(for city: City) -> CityWeather? {
        if case .ready(let shown, let weather) = state, shown == city { return weather }
        return nil
    }

    private func loadWeather(for city: City) async {
        guard let result = try? await weather.current(lat: city.lat, lng: city.lng) else { return }
        // Only apply it if the person is still looking at this same city.
        if case .ready(let current, _) = state, current == city { state = .ready(city, result) }
    }
}
