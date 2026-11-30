import SwiftUI

// The pill at the top of the globe. It shows the weather in YOUR city, like "Kuching  31° Cloudy".
// Before you've shared your location it says "Use my location" (tap to allow).

struct LocalWeatherPill: View {
    var model: LocalWeatherModel
    var onFocus: (City) -> Void      // fly the globe to the city
    var onSearch: () -> Void         // no city nearby: open the search instead

    @Environment(\.openURL) private var openURL

    var body: some View {
        Button(action: tapped) {
            HStack(spacing: 8) { content }
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .csGlass(in: Capsule())
                .overlay(Capsule().strokeBorder(Color.csRim, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spoken)
        .accessibilityHint(hint)
        .sensoryFeedback(.selection, trigger: model.state)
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
                Image(systemName: weather.sky.symbol).foregroundStyle(weather.sky.color)
            } else {
                Image(systemName: "location.fill").foregroundStyle(Color.csPrimary)
            }
            Text(city.name)
                .font(.system(.footnote, design: .rounded, weight: .heavy))
                .foregroundStyle(Color.csInk)
                .lineLimit(1)
            if let weather {
                Text("\(Self.temperature(weather.temperatureC)) \(Text(weather.sky.title))")
                    .font(.system(.footnote, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.csInkMuted)
                    .lineLimit(1)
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
            .font(.system(.footnote, design: .rounded, weight: .heavy))
            .foregroundStyle(Color.csInk)
            .lineLimit(1)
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
            onFocus(city)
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
            weather.map { "\(city.name). \(Self.temperature($0.temperatureC)), \($0.sky.spokenName)" } ?? city.name
        case .denied: String(localized: "Location is off")
        case .noCity: String(localized: "No city near you yet")
        case .failed: String(localized: "Couldn't find your location")
        }
    }

    private var hint: String {
        switch model.state {
        case .idle: String(localized: "Finds your nearest city. Your exact position is never saved.")
        case .ready: String(localized: "Shows your city on the globe")
        case .denied: String(localized: "Opens Settings")
        case .noCity: String(localized: "Opens city search")
        case .failed: String(localized: "Tries again")
        case .locating: ""
        }
    }
}
