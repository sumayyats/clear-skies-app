import SwiftUI

// "Saved places" (Figma 14): the cities whose letters you get. Tap one to read its letters.
// Swipe a row to the left, or hold it, to remove the city.

struct SavedPlacesView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var skies: [Sky] = []
    @State private var removing: City?

    var body: some View {
        List {
            Group {
                if env.saved.cities.isEmpty {
                    LetterNote(title: "No saved places yet",
                               text: "Save a city to get letters from people who post their sky there.")
                } else {
                    Text("Letters from these cities show up in Your letters.")
                        .font(.csBody)
                        .foregroundStyle(Color.csInkMuted)
                    ForEach(env.saved.cities) { row($0) }
                }
                // The button is drawn on top of the link, so the row has no extra arrow.
                Text("Add a place")
                    .font(.csButton)
                    .foregroundStyle(Color.csPrimaryForeground)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(Color.csPrimary, in: Capsule())
                    .background { NavigationLink("Add a place") { AddPlaceView() }.opacity(0) }
                    .accessibilityAddTraits(.isButton)
            }
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 6, leading: CSSpace.m, bottom: 6, trailing: CSSpace.m))
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background { SceneBackground() }
        .followsTheme()
        .navigationTitle("Saved places")
        .navigationBarTitleDisplayMode(.inline)
        .task { skies = (try? await env.skies.listApproved()) ?? [] }
        .sheet(item: $removing) { city in
            RemovePlaceSheet(city: city) { env.saved.toggle(city) }
        }
    }

    private func row(_ city: City) -> some View {
        let new = skies.letters(from: [city]).filter { !env.seen.contains($0.id) }.count
        return SavedPlaceRow(city: city, newLetters: new)
            .background { NavigationLink(city.name) { CityLettersView(city: city) }.opacity(0) }
            .swipeActions(edge: .trailing, allowsFullSwipe: false) { removeButton(city) }
            .contextMenu { removeButton(city) }
    }

    private func removeButton(_ city: City) -> some View {
        Button { removing = city } label: { Label("Remove", systemImage: "trash") }
            .tint(Color.csAlert)
    }
}

/// Flag, city, "8° Cloudy · 3 new letters".
private struct SavedPlaceRow: View {
    let city: City
    let newLetters: Int
    @State private var weather: CityWeather?

    var body: some View {
        HStack(spacing: CSSpace.s) {
            CountryFlag(code: city.countryCode, size: 28).frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(city.name).font(.csSubtitle).foregroundStyle(Color.csInk)
                Text(line).font(.csCaption).foregroundStyle(Color.csInkMuted)
            }
            Spacer(minLength: 0)
            CSIcon(.chevron, size: 18).foregroundStyle(Color.csInkMuted)
        }
        .padding(CSSpace.m)
        .background(Color.csBackground, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .cardOutline()
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .task(id: city.id) { weather = try? await OpenMeteoWeather().current(lat: city.lat, lng: city.lng) }
    }

    private var line: String {
        let letters = SkyText.newLetters(newLetters)
        guard let weather else { return letters }
        return "\(LocalWeatherPill.temperature(weather.temperatureC)) \(weather.name) · \(letters)"
    }
}

/// The letters from one saved city.
private struct CityLettersView: View {
    let city: City

    var body: some View {
        ScrollView { LetterRows(cities: [city]).padding(CSSpace.m) }
            .background { SceneBackground() }
            .followsTheme()
            .navigationTitle(city.name)
            .navigationBarTitleDisplayMode(.inline)
    }
}

/// "Remove Kuching?" (Figma 14c)
private struct RemovePlaceSheet: View {
    let city: City
    var onRemove: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: CSSpace.s) {
            Text("Remove \(city.name)?")
                .font(.csSubtitle)
                .foregroundStyle(Color.csInk)
                .accessibilityAddTraits(.isHeader)
            Text("You will stop getting letters from this city.")
                .font(.csBody)
                .foregroundStyle(Color.csInkMuted)
            Button("Remove place") {
                onRemove()
                dismiss()
            }
            .buttonStyle(CSButtonStyle(kind: .primary, fullWidth: true))
            Button { dismiss() } label: {
                Text("Keep it")
                    .font(.csButton)
                    .foregroundStyle(Color.csInk)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Color.csBackground, in: Capsule())
            }
            .buttonStyle(PressableStyle())
        }
        .padding(CSSpace.l)
        .padding(.top, CSSpace.s)
        .frame(maxHeight: .infinity, alignment: .top)
        .presentationDetents([.height(260), .medium])       // .medium for very large text
        .presentationCornerRadius(32)
        .presentationBackground(Color.csSurface)
    }
}

/// Search a city and save it (Figma 14b).
struct AddPlaceView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var query = ""
    @State private var search = CitySearch.loadBundled()
    @FocusState private var focused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CSSpace.s) {
                PlaceSearchField(text: $query, focused: $focused)
                if !query.isEmpty {
                    let results = search.search(query)
                    Text(results.isEmpty ? "No city found. Try a bigger city nearby." : "Results for “\(query)”")
                        .font(.csCaption)
                        .foregroundStyle(Color.csInkMuted)
                    ForEach(results) { city in
                        let saved = env.saved.contains(city)
                        Button { env.saved.toggle(city) } label: {
                            CityRow(city: city, selected: saved, action: saved ? nil : "Save")
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
                Text("City level only. Saved places stay on this phone.")
                    .font(.csCaption)
                    .foregroundStyle(Color.csInkMuted)
            }
            .padding(CSSpace.m)
        }
        .scrollDismissesKeyboard(.interactively)
        .background { SceneBackground() }
        .followsTheme()
        .navigationTitle("Add a place")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: env.saved.cities.count)
        .onAppear { focused = true }
    }
}
