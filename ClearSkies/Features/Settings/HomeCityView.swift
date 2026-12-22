import SwiftUI

// Settings > Home city (Figma 18). Pick the city the weather pill shows and the "km away" line measures from.
//  - "Use my location": finds your nearest listed city once (your exact position is thrown away).
//  - Or search / scroll the list and tap a city. A city picked by hand stays put, even when you travel.
//  - "Remove home city" forgets it; the pill goes back to "Use my location".
// City level only, saved on this phone only.

struct HomeCityView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var query = ""
    @State private var search = CitySearch.loadBundled()
    @State private var locating = false
    @State private var message: String?      // a kind sentence when "Use my location" didn't work
    @State private var picked = 0            // bumps on every pick, for the haptic
    @FocusState private var focused: Bool

    private var model: LocalWeatherModel { env.localWeather }
    private var home: City? { env.homeCity.city }

    var body: some View {
        CardPage(title: "Home city") {
            PlaceSearchField(text: $query, focused: $focused)
            if query.isEmpty {
                if let home { card(home, chosen: true) }
                locationButton
                if let message { note(Text(message)) }
                note(Text("All cities"))
                // "Lazy" = a row is only made when you scroll to it.
                LazyVStack(spacing: CSSpace.s) {
                    ForEach(allCities) { city in button(city) }
                }
                if home != nil { removeButton }
            } else {
                let results = search.search(query, limit: 50)
                if results.isEmpty { note(Text("No city found. Try a bigger city nearby.")) }
                ForEach(results) { city in button(city) }
            }
        }
        .sensoryFeedback(.selection, trigger: picked)
    }

    /// Every listed city from A to Z, without the one shown on top.
    private var allCities: [City] {
        search.cities.filter { $0 != home }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private func card(_ city: City, chosen: Bool) -> some View {
        CardRow(picture: .flag(city.countryCode), title: Text(verbatim: city.name),
                detail: Text(verbatim: [city.region, CitySearch.countryName(city.countryCode)]
                    .compactMap { $0 }.joined(separator: ", ")),
                ending: .none, highlighted: chosen)
            .accessibilityAddTraits(chosen ? .isSelected : [])
    }

    private func button(_ city: City) -> some View {
        Button { pick(city) } label: { card(city, chosen: city == home) }
            .buttonStyle(PressableStyle())
    }

    private func note(_ text: Text) -> some View {
        text.font(.csCaption).foregroundStyle(Color.csInkMuted)
    }

    private var locationButton: some View {
        Button {
            Task { await useLocation() }
        } label: {
            CardRow(picture: .icon("IconHome"),
                    title: Text(locating ? "Finding your city…" : "Use my location"),
                    detail: Text("Finds your nearest city. Your exact position is never saved."),
                    ending: locating ? .busy : .arrow)
        }
        .buttonStyle(PressableStyle())
        .disabled(locating)
    }

    private var removeButton: some View {
        Button("Remove home city") {
            message = nil
            model.forget()
        }
        .font(.csButton)
        .foregroundStyle(Color.csAlert)
        .frame(maxWidth: .infinity, minHeight: 56)
    }

    private func pick(_ city: City) {
        message = nil
        query = ""
        focused = false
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

#Preview {
    NavigationStack { HomeCityView() }
        .environment(AppEnvironment.make())
}
