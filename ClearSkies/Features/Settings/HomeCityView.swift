import SwiftUI

// Settings > Home city. Pick the city the weather pill shows and the "km away" line measures from.
//  - "Use my location": finds your nearest listed city once (your exact position is thrown away).
//  - Or search / scroll the list and tap a city. A city picked by hand stays put, even when you travel.
//  - "Remove home city" forgets it; the pill goes back to "Use my location".
// City level only, saved on this phone only.

struct HomeCityView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var query = ""
    @State private var locating = false
    @State private var message: String?      // a kind sentence when "Use my location" didn't work
    @State private var picked = 0            // bumps on every pick, for the haptic

    private let search = CitySearch.loadBundled()
    private var model: LocalWeatherModel { env.localWeather }
    private var home: City? { env.homeCity.city }

    /// While typing: matching cities. Otherwise: every listed city, A to Z.
    private var cities: [City] {
        query.isEmpty
            ? search.cities.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            : search.search(query, limit: 50)
    }

    var body: some View {
        List {
            if query.isEmpty {
                Section {
                    if let home {
                        CityLine(city: home, selected: true)
                    } else {
                        Text("No home city yet. Pick one below, or use your location.")
                            .foregroundStyle(Color.csInkMuted)
                    }
                    locationButton
                    if let message {
                        Text(message)
                            .font(.csCaption)
                            .foregroundStyle(Color.csInkMuted)
                    }
                } header: {
                    Text("Your home city")
                } footer: {
                    Text("Used for the weather at the top of the globe and to show how far away each sky is. City level only, saved on this phone.")
                }
            }

            Section(query.isEmpty ? LocalizedStringKey("All cities") : "Results") {
                ForEach(cities) { city in
                    Button { pick(city) } label: {
                        CityLine(city: city, selected: city == home)
                    }
                    .buttonStyle(.plain)
                }
                if cities.isEmpty {
                    Text("No city found. Try a bigger city nearby.")
                        .foregroundStyle(Color.csInkMuted)
                }
            }

            if home != nil && query.isEmpty {
                Section {
                    Button("Remove home city", role: .destructive) {
                        message = nil
                        model.forget()
                    }
                }
            }
        }
        .font(.csBody)
        .tint(Color.csPrimary)
        .scrollContentBackground(.hidden)
        .background(Color.csBackground)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search a city")
        .autocorrectionDisabled()
        .navigationTitle("Home city")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: picked)
    }

    private var locationButton: some View {
        Button {
            Task { await useLocation() }
        } label: {
            if locating {
                HStack(spacing: 8) { ProgressView(); Text("Finding your city…") }
            } else {
                Label("Use my location", systemImage: "location.fill")
            }
        }
        .frame(minHeight: 44)
        .disabled(locating)
        .accessibilityHint("Finds your nearest city. Your exact position is never saved.")
    }

    private func pick(_ city: City) {
        message = nil
        query = ""
        picked += 1
        Task { await model.choose(city) }
    }

    private func useLocation() async {
        locating = true
        message = nil
        await model.detect()
        locating = false
        if let problem = model.lastProblem { message = CityLocator.message(for: problem) }
    }
}

/// One city in the Home city list: flag, name, region and country, and a tick when it's your home city.
private struct CityLine: View {
    let city: City
    var selected = false

    var body: some View {
        HStack(spacing: CSSpace.s) {
            CountryFlag(code: city.countryCode, size: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(city.name)
                    .font(.system(.body, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.csInk)
                Text([city.region, CitySearch.countryName(city.countryCode)].compactMap { $0 }.joined(separator: ", "))
                    .font(.csCaption)
                    .foregroundStyle(Color.csInkMuted)
            }
            Spacer()
            if selected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Color.csAccent)
            }
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

#Preview {
    NavigationStack { HomeCityView() }
        .environment(AppEnvironment.make())
}
