import SwiftUI

// "Your letters" (Figma 12): the letters people posted from your saved places, newest first.
// It opens from the envelope button on a place.

struct YourLettersView: View {
    var onBlocked: () -> Void = {}

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: CSSpace.l) {
                    VStack(alignment: .leading, spacing: CSSpace.xs) {
                        Text("Your letters")
                            .font(.csTitle).csTightHeading()
                            .foregroundStyle(Color.csInk)
                            .accessibilityAddTraits(.isHeader)
                        Text("From people at your saved places")
                            .font(.csCaption)
                            .foregroundStyle(Color.csInkMuted)
                    }
                    if env.saved.cities.isEmpty {
                        LetterNote(title: "No saved places yet",
                                   text: "Save a city to get letters from people who post their sky there.")
                    } else {
                        LetterRows(cities: env.saved.cities, onBlocked: onBlocked)
                    }
                    NavigationLink {
                        SavedPlacesView()
                    } label: {
                        Text(env.saved.cities.isEmpty ? "Add a place" : "Saved places")
                            .foregroundStyle(env.saved.cities.isEmpty ? Color.csPrimaryForeground : .csPrimary)   // orange link, not blue
                    }
                    .buttonStyle(CSButtonStyle(kind: env.saved.cities.isEmpty ? .primary : .text, fullWidth: true))
                }
                .padding(.horizontal, CSSpace.m)
                .padding(.top, CSSpace.xxl)
                .padding(.bottom, 90)          // room for the round close button
            }
            .background { SceneBackground() }
            .overlay(alignment: .bottom) {
                SheetRoundButton(icon: .close, label: "Close", diameter: 54) { dismiss() }
                    .padding(.bottom, CSSpace.xs)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

/// The letters from some cities, as cards. Loads them, and says so when there are none or no internet.
struct LetterRows: View {
    let cities: [City]
    var onBlocked: () -> Void = {}

    @Environment(AppEnvironment.self) private var env
    @State private var skies: [Sky]?         // nil until loaded
    @State private var failed = false
    @State private var open: Sky?

    var body: some View {
        VStack(spacing: CSSpace.m) {
            if let skies {
                let letters = skies.letters(from: cities)
                if letters.isEmpty {
                    LetterNote(title: "No letters yet", text: "When someone writes from here, their letter shows up on this page.")
                }
                ForEach(letters) { sky in
                    Button { open = sky } label: { SkyRow(sky: sky, showsFlag: true) }
                        .buttonStyle(PressableStyle())
                        .overlay(alignment: .topLeading) { newDot(sky) }
                }
            } else if failed {
                LetterNote(title: "Couldn’t load your letters", text: "Check your internet connection and try again.")
                Button("Try again") { Task { await load() } }
                    .buttonStyle(CSButtonStyle(kind: .secondary, size: .medium))
            } else {
                ProgressView().frame(maxWidth: .infinity).padding(CSSpace.xl)
            }
        }
        .task { await load() }
        .fullScreenCover(item: $open) { sky in
            LetterView(sky: sky) {
                Task { await load() }          // their letters disappear from this page
                onBlocked()
            }
        }
    }

    /// A small orange dot on letters you haven't opened.
    @ViewBuilder
    private func newDot(_ sky: Sky) -> some View {
        if !env.seen.contains(sky.id) {
            Circle().fill(Color.csPrimary).frame(width: 12, height: 12)
                .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                .offset(x: 6, y: 6)
                .accessibilityLabel("New")
        }
    }

    private func load() async {
        failed = false
        do { skies = try await env.skies.listApproved() }
        catch { if skies == nil { failed = true } }
    }
}

/// A white card with a short message, for empty and offline moments.
struct LetterNote: View {
    let title: LocalizedStringKey
    let text: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.csSubtitle).foregroundStyle(Color.csInk)
            Text(text).font(.csCaption).foregroundStyle(Color.csInkMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(CSSpace.m)
        .background(Color.csBackground, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
