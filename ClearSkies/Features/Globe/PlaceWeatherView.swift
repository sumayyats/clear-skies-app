import SwiftUI

// "Today's weather" on the place sheet: the bookmark, the main card and the four small ones.

struct PlaceWeatherView: View {
    let city: City

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var weather: PlaceWeather?
    @State private var failed = false
    @State private var attempt = 0          // goes up when you tap "Try again"

    var body: some View {
        VStack(alignment: .leading, spacing: CSSpace.m) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Today’s weather")
                        .font(.csSubtitle)
                        .foregroundStyle(Color.csInk)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    bookmark
                }
                card
            }
            if let weather { details(weather) }
        }
        .task(id: "\(city.id) \(attempt)") { await load() }
    }

    private func load() async {
        failed = false
        do { weather = try await OpenMeteoWeather().place(lat: city.lat, lng: city.lng) }
        catch { if !Task.isCancelled { failed = true } }
    }

    private var bookmark: some View {
        let saved = env.saved.contains(city)
        return Button { env.saved.toggle(city) } label: {
            // Filled when the place is saved.
            Group {
                if saved { Image(systemName: "bookmark.fill").font(.system(size: 17)) } else { CSIcon(.bookmark) }
            }
            .foregroundStyle(saved ? Color.csPrimary : Color.csInk)
            .frame(width: 44, height: 44, alignment: .trailing)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(saved ? Text("Remove from saved places") : Text("Save this place"))
        .sensoryFeedback(.selection, trigger: saved)
    }

    // MARK: Cards

    private var card: some View {
        HStack(spacing: CSSpace.s) {
            if let weather {
                ConditionIcon(condition: weather.now.sky, size: 30)
                    .frame(width: 44, height: 44)
                    .background(CSPalette.sky100, in: Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(LocalWeatherPill.temperature(weather.now.temperatureC)) \(weather.now.name)")
                        .font(.csSubtitle)
                        .foregroundStyle(Color.csInk)
                    Text(airLine(weather.airQuality))
                        .font(.csCaption)
                        .foregroundStyle(Color.csInkMuted)
                }
                .accessibilityElement(children: .combine)
            } else if failed {
                Text("Couldn’t load the weather.")
                    .font(.csCaption)
                    .foregroundStyle(Color.csInk)
                Spacer(minLength: 0)
                Button("Try again") { attempt += 1 }
                    .buttonStyle(CSButtonStyle(kind: .text, size: .small))
            } else {
                ProgressView().frame(width: 44, height: 44)
                Text("Checking the weather…")
                    .font(.csCaption)
                    .foregroundStyle(Color.csInkMuted)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, CSSpace.s)
        .padding(.vertical, 10)
        .frame(minHeight: 66)
        .background(Color.csSurface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.csDisabledBackground, lineWidth: 1.5))
    }

    private func airLine(_ aqi: Int?) -> String {
        guard let aqi else { return String(localized: "Air quality not available") }
        return String(localized: "Air quality \(aqi) · \(SkyText.airQualityLevel(for: aqi).name)")
    }

    private func details(_ weather: PlaceWeather) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: textSize.isAccessibilitySize ? 1 : 2),
                  spacing: 10) {
            detail("Feels like", weather.feelsLikeC.map { LocalWeatherPill.temperature($0) })
            detail("Wind", weather.windKmh.map { Self.wind($0) })
            detail("Humidity", weather.humidity.map { Self.percent($0) })
            detail("Rain chance", weather.rainChance.map { Self.percent($0) })
        }
    }

    private func detail(_ title: LocalizedStringKey, _ value: String?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.csCaption).foregroundStyle(Color.csInkMuted)
            Text(value ?? "–").font(.csSubtitle).foregroundStyle(Color.csInk)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, CSSpace.xs)
        .background(Color.csSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    /// "14 km/h", or miles per hour where people use those.
    private static func wind(_ kmh: Double) -> String {
        Measurement(value: kmh, unit: UnitSpeed.kilometersPerHour)
            .formatted(.measurement(width: .abbreviated, usage: .general, numberFormatStyle: .number.precision(.fractionLength(0))))
    }

    private static func percent(_ value: Int) -> String {
        (Double(value) / 100).formatted(.percent.precision(.fractionLength(0)))
    }
}
