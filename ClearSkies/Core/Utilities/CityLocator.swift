import CoreLocation

// "Use my location": asks iOS where the phone is ONCE, then immediately turns that into the nearest city
// from our bundled list. The exact coordinates are used for that one lookup and thrown away: they are never
// saved, never uploaded, never attached to a post. Only the city (its centre point) goes on.
//
// iOS shows its own permission question the first time ("Allow While Using App"). We only call this
// after a tap, never silently.

enum CityLocator {
    enum Failure: Error {
        case denied          // location is off for this app
        case unavailable     // no fix in time (indoors, flight mode...)
        case noCityNearby    // further than `maxKm` from every city in our list
    }

    /// How far from a listed city we still say "this is your city".
    static let maxKm = 200.0

    static func currentCity(in search: CitySearch) async throws -> City {
        let here = try await oneLocation()
        guard let city = search.nearest(lat: here.latitude, lng: here.longitude, maxKm: maxKm) else {
            throw Failure.noCityNearby
        }
        return city
    }

    /// Waits for the first location iOS gives us (up to 20 seconds), then stops asking.
    private static func oneLocation() async throws -> CLLocationCoordinate2D {
        // The service session is what makes iOS show the permission question and keeps location "in use".
        let session = CLServiceSession(authorization: .whenInUse)
        defer { session.invalidate() }

        return try await withThrowingTaskGroup(of: CLLocationCoordinate2D.self) { group in
            group.addTask {
                for try await update in CLLocationUpdate.liveUpdates() {
                    if update.authorizationDenied || update.authorizationDeniedGlobally { throw Failure.denied }
                    if let location = update.location { return location.coordinate }
                }
                throw Failure.unavailable
            }
            group.addTask {
                try await Task.sleep(for: .seconds(20))
                throw Failure.unavailable
            }
            let first = try await group.next()!
            group.cancelAll()
            return first
        }
    }

    /// True when the person already said yes earlier, so detecting needs no new question.
    static var isAlreadyAllowed: Bool {
        let status = CLLocationManager().authorizationStatus
        return status == .authorizedWhenInUse || status == .authorizedAlways
    }

    /// A kind sentence for each failure, for the Post screen.
    static func message(for error: Error) -> String {
        switch error as? Failure {
        case .denied:
            String(localized: "Location is off for Clear Skies. You can turn it on in Settings, or search for your city instead.")
        case .noCityNearby:
            String(localized: "We couldn't find a listed city near you. Try searching for a bigger city nearby.")
        default:
            String(localized: "We couldn't find your location. Try again, or search for your city.")
        }
    }
}

extension CitySearch {
    /// The listed city closest to a point, if one is within `maxKm`. (Great-circle distance.)
    func nearest(lat: Double, lng: Double, maxKm: Double) -> City? {
        func km(_ c: City) -> Double {
            let r = 6371.0, rad = Double.pi / 180
            let dLat = (c.lat - lat) * rad, dLng = (c.lng - lng) * rad
            let a = sin(dLat / 2) * sin(dLat / 2) + cos(lat * rad) * cos(c.lat * rad) * sin(dLng / 2) * sin(dLng / 2)
            return 2 * r * asin(min(1, sqrt(a)))
        }
        guard let best = cities.min(by: { km($0) < km($1) }), km(best) <= maxKm else { return nil }
        return best
    }
}
