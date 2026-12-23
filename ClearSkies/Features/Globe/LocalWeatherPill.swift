import SwiftUI

// The pill at the top of the globe. It shows the weather in YOUR city, like "London  8° Cloudy".
// Before you've shared your location it says "Use my location" (tap to allow).

struct LocalWeatherPill: View {
    var model: LocalWeatherModel
    var onOpen: (City) -> Void       // open the city: its skies and weather
    var onSearch: () -> Void         // no city nearby: open the search instead

    @Environment(\.openURL) private var openURL

    var body: some View {
        Button(action: tapped) {
            HStack(spacing: 8) { content }
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
                .homeSurface(in: Capsule())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(spoken)
        .accessibilityHint(hint)
        // A small tap in the hand for a new city or an answer, not each time the temperature is updated.
        .sensoryFeedback(.selection, trigger: model.state) { old, new in
            if case .ready(let before, _) = old, case .ready(let after, _) = new { return before != after }
            return true
        }
    }

    // MARK: What it shows

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .idle:
            Image(systemName: "location.fill").foregroundStyle(Color.csPrimary)
            label("Use my location")
        case .locating:
            ProgressView().controlSize(.small)
            label("Finding your city…")
        case .ready(let city, let weather):
            if let weather {
                ConditionIcon(condition: weather.sky, size: 32)
            } else {
                Image(systemName: "location.fill").foregroundStyle(Color.csPrimary)
            }
            Text(city.name)
                .font(.system(.body, design: .rounded, weight: .bold))
                .foregroundStyle(Color.csInk)
                .lineLimit(1).minimumScaleFactor(0.7)
            if let weather {
                Text("\(Self.temperature(weather.temperatureC)) \(weather.name)")
                    .font(.csBody)
                    .foregroundStyle(Color.csInk)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
        case .denied:
            Image(systemName: "location.slash.fill").foregroundStyle(Color.csInkMuted)
            label("Location is off. Open Settings")
        case .noCity:
            Image(systemName: "magnifyingglass").foregroundStyle(Color.csInkMuted)
            label("No city near you yet. Search")
        case .failed:
            Image(systemName: "arrow.clockwise").foregroundStyle(Color.csInkMuted)
            label("Couldn't find you. Try again")
        }
    }

    private func label(_ key: LocalizedStringKey) -> some View {
        Text(key)
            .font(.csButton)
            .foregroundStyle(Color.csInk)
            .lineLimit(1).minimumScaleFactor(0.7)
    }

    /// "31°" in the unit your region uses (Celsius or Fahrenheit).
    static func temperature(_ celsius: Double) -> String {
        Measurement(value: celsius, unit: UnitTemperature.celsius)
            .formatted(.measurement(width: .narrow, usage: .weather, numberFormatStyle: .number.precision(.fractionLength(0))))
    }

    // MARK: Action

    private func tapped() {
        switch model.state {
        case .idle, .failed:
            Task { await model.detect() }
        case .locating:
            break
        case .ready(let city, _):
            onOpen(city)
        case .denied:
            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
        case .noCity:
            onSearch()
        }
    }

    private var spoken: String {
        switch model.state {
        case .idle: String(localized: "Use my location")
        case .locating: String(localized: "Finding your city")
        case .ready(let city, let weather):
            weather.map { "\(city.name). \(Self.temperature($0.temperatureC)), \($0.name)" } ?? city.name
        case .denied: String(localized: "Location is off")
        case .noCity: String(localized: "No city near you yet")
        case .failed: String(localized: "Couldn't find your location")
        }
    }

    private var hint: String {
        switch model.state {
        case .idle: String(localized: "Finds your nearest city. Your exact position is never saved.")
        case .ready: String(localized: "Opens your city")
        case .denied: String(localized: "Opens Settings")
        case .noCity: String(localized: "Opens city search")
        case .failed: String(localized: "Tries again")
        case .locating: ""
        }
    }
}
