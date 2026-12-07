import Foundation

// How far apart two points on Earth are, "as the crow flies" (great-circle / haversine distance).
// Used to find the nearest city (CityLocator) and for the "120 km from Kuching" line on a sky.

enum GeoDistance {
    /// Distance in kilometres between two latitude/longitude points.
    static func km(lat1: Double, lng1: Double, lat2: Double, lng2: Double) -> Double {
        let r = 6371.0, rad = Double.pi / 180      // Earth's radius in km; degrees to radians
        let dLat = (lat2 - lat1) * rad, dLng = (lng2 - lng1) * rad
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1 * rad) * cos(lat2 * rad) * sin(dLng / 2) * sin(dLng / 2)
        return 2 * r * asin(min(1, sqrt(a)))
    }

    /// Distance in kilometres from a city to a point.
    static func km(from city: City, toLat lat: Double, lng: Double) -> Double {
        km(lat1: city.lat, lng1: city.lng, lat2: lat, lng2: lng)
    }
}
