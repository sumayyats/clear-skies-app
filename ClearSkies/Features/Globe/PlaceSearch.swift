import SwiftUI

// Search for a city and fly the globe to it (like the search field at the top of Apple Maps).
// It searches our bundled city list: the same cities people can pick when they post.

/// The rounded search field. `onClose` adds a round X on the right (used in the preview panel).
struct PlaceSearchField: View {
    @Binding var text: String
    var focused: FocusState<Bool>.Binding
    var onClose: (() -> Void)?

    var body: some View {
        HStack(spacing: CSSpace.xs) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.csInk)
                    .accessibilityHidden(true)
                // A darker placeholder so it can be read (it was too pale on the panel).
                TextField("Search a city", text: $text,
                          prompt: Text("Search a city").foregroundStyle(Color.csInkMuted))
                    .font(.csBody)
                    .foregroundStyle(Color.csInk)
                    .tint(Color.csPrimary)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .focused(focused)
                if !text.isEmpty {
                    Button { text = "" } label: { Image(systemName: "xmark.circle.fill") }
                        .foregroundStyle(Color.csInkMuted)
                        .accessibilityLabel("Clear search")
                }
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 52)
            // A solid fill and a clear outline (orange while typing), like the other inputs in the app.
            .background(Color.csBackground, in: Capsule())
            .overlay {
                // White outline while idle; a clear orange outline while you're typing.
                if focused.wrappedValue {
                    Capsule().strokeBorder(Color.csPrimary, lineWidth: 2.5)
                } else {
                    Capsule().strokeBorder(Color.csRim, lineWidth: 1.5)
                }
            }

            if let onClose {
                Button(action: onClose) { Image(systemName: "xmark") }
                    .buttonStyle(CSGlassButtonStyle())
                    .accessibilityLabel("Close")
            }
        }
    }
}

/// The matching cities, as rows. Tap one to go there.
struct PlaceResults: View {
    let query: String
    let search: CitySearch
    var onPick: (City) -> Void

    var body: some View {
        let results = search.search(query)
        LazyVStack(spacing: CSSpace.xs) {
            ForEach(results) { city in
                Button { onPick(city) } label: { CityRow(city: city) }
                    .buttonStyle(.plain)
            }
            if !query.isEmpty && results.isEmpty {
                Text("No city found. Try a bigger city nearby.")
                    .font(.csBody)
                    .foregroundStyle(Color.csInkMuted)
                    .padding(.top, CSSpace.l)
            }
        }
    }
}

/// The search opened from the magnifier button on the globe.
struct PlaceSearchSheet: View {
    var onPick: (City) -> Void

    @State private var query = ""
    @State private var search = CitySearch.loadBundled()
    @FocusState private var focused: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CSSpace.m) {
                PlaceSearchField(text: $query, focused: $focused) { dismiss() }
                if query.isEmpty {
                    Text("Type a city to fly the globe there, then tap the area to see its skies.")
                        .font(.csBody)
                        .foregroundStyle(Color.csInkMuted)
                } else {
                    PlaceResults(query: query, search: search, onPick: onPick)
                }
            }
            .padding(.horizontal, CSSpace.m)
            .padding(.top, 40)
        }
        .scrollDismissesKeyboard(.interactively)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(.regularMaterial)
        .onAppear { focused = true }
    }
}

/// A place to fly the globe to. `id` makes asking twice for the same place still count.
struct GlobeFocus: Equatable {
    let id = UUID()
    let lat: Double
    let lng: Double
}
