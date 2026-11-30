import SwiftUI

// HOME SCREEN: the globe of posted skies on a soft background, with almost no other UI.
//  - Top: tiny title and settings (glass). Bottom bar: search and the filter. Corner: zoom buttons and the list/globe toggle.
//  - Under it: a pill with the weather in YOUR city (tap "Use my location" once to allow).
//  - Bottom: the floating "Post your sky" button.
// Tap a pin or bubble to watch its skies as stories. The list view shows the same skies as cards.

struct GlobeScreen: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    @State private var allSkies: [Sky] = []
    @State private var filter = GlobeFilter()
    @State private var showList = false
    @State private var selected: Sky?          // list view: a sky opened as a sheet
    @State private var preview: StoryReel?     // map: the preview page shown first
    @State private var focus: GlobeFocus?      // fly the globe to a searched city
    @State private var showSearch = false
    @State private var story: StoryReel?       // ...then the skies full screen as stories
    @State private var showPost = false
    @State private var showTerms = false
    @State private var showSettings = false
    @State private var local = LocalWeatherModel()   // the weather pill: your city's weather

    private var skies: [Sky] { filter.apply(to: allSkies) }

    /// Countries that have at least one sky, for the filter menu.
    private var countries: [String] {
        Array(Set(allSkies.map(\.countryCode))).sorted { CountryFlag.name(for: $0) < CountryFlag.name(for: $1) }
    }

    var body: some View {
        ZStack {
            SceneBackground()
            decorations

            if showList {
                SkyListView(skies: skies) { selected = $0 }
                    .transition(.opacity)
            } else {
                GlobeView(skies: skies, onOpen: { preview = $0 }, focus: $focus, extra: AnyView(listToggle))
                    .padding(.top, 104)      // below the top bar and weather pill
                    .padding(.bottom, 150)   // above the Post button and the dock
                    .transition(.opacity)
            }

            // In list view the globe (and its zoom buttons) are hidden, so the toggle sits in the same corner.
            if showList {
                listToggle
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(.trailing, CSSpace.m)
                    .padding(.bottom, 150 + CSSpace.xs)
            }

            if skies.isEmpty {
                emptyState
            }
        }
        .overlay(alignment: .top) {
            VStack(spacing: CSSpace.s) {
                topBar
                LocalWeatherPill(model: local,
                                 onFocus: { focus = GlobeFocus(lat: $0.lat, lng: $0.lng); showList = false },
                                 onSearch: { showSearch = true })
            }
        }
        .overlay(alignment: .bottom) { bottomBar }
        .animation(.easeInOut(duration: 0.25), value: showList)
        .task { await load() }
        .task { await local.start() }
        .onAppear { if voiceOver { showList = true } }   // the list is easier with VoiceOver
        .sheet(item: $selected) { sky in
            SkyDetailSheet(sky: sky) { Task { await load() } }
        }
        .sheet(item: $preview) { reel in
            AreaPreviewSheet(reel: reel, onSearchPick: { city in
                preview = nil
                Task { try? await Task.sleep(for: .seconds(0.3)); focus = GlobeFocus(lat: city.lat, lng: city.lng) }
            }) {
                // Close the preview first, then open the stories once it has slid away.
                preview = nil
                Task { try? await Task.sleep(for: .seconds(0.4)); story = reel }
            }
        }
        .sheet(isPresented: $showSearch) {
            PlaceSearchSheet { city in
                showSearch = false
                showList = false
                Task { try? await Task.sleep(for: .seconds(0.3)); focus = GlobeFocus(lat: city.lat, lng: city.lng) }
            }
        }
        .fullScreenCover(item: $story) { reel in
            StoryViewer(reel: reel) { Task { await load() } }
        }
        .fullScreenCover(isPresented: $showPost, onDismiss: { Task { await load() } }) {
            PostSkyView()
        }
        .sheet(isPresented: $showTerms) {
            TermsSheet {
                env.terms.accept()
                showTerms = false
                // Wait for the sheet to slide away before opening the camera.
                Task { try? await Task.sleep(for: .seconds(0.4)); showPost = true }
            } onCancel: {
                showTerms = false
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .sensoryFeedback(.selection, trigger: selected?.id)
    }

    // MARK: Pieces

    private var topBar: some View {
        ZStack {
            Text("Clear Skies")
                .font(.system(.footnote, design: .rounded, weight: .bold))
                .foregroundStyle(Color.csInkMuted)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: CSSpace.xs) {
                Spacer()
                Button { showSettings = true } label: { Image(systemName: "gearshape") }
                    .buttonStyle(CSGlassButtonStyle())
                    .accessibilityLabel("Settings and about")
            }
        }
        .padding(.horizontal, CSSpace.m)
        .padding(.top, CSSpace.xs)
    }

    /// The filter, as a white round button next to the search field.
    private var filterMenu: some View {
        Menu {
            Picker("Time", selection: $filter.window) {
                ForEach(GlobeFilter.Window.allCases) { Text($0.title).tag($0) }
            }
            Picker("Country", selection: $filter.country) {
                Text("All countries").tag(String?.none)
                ForEach(countries, id: \.self) { code in
                    Text(CountryFlag.name(for: code)).tag(Optional(code))
                }
            }
            if !filter.isDefault {
                Button("Reset filters") { filter = GlobeFilter() }
            }
        } label: {
            Image(systemName: filter.isDefault ? "line.3.horizontal.decrease" : "line.3.horizontal.decrease.circle.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(filter.isDefault ? Color.csInk : Color.csPrimary)
                .frame(width: 44, height: 44)
                .background(Color.csBackground, in: Circle())
                .overlay(Circle().strokeBorder(Color.csRim, lineWidth: 1.5))
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .accessibilityLabel("Filter skies")
        .accessibilityValue(filter.window.title)
    }

    /// Switches between the globe and the list. Sits under the zoom buttons.
    private var listToggle: some View {
        Button { showList.toggle() } label: {
            Image(systemName: showList ? "globe.asia.australia" : "list.bullet")
        }
        .buttonStyle(CSGlassButtonStyle())
        .accessibilityLabel(showList ? "Show globe" : "Show list")
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Text("No skies here yet")
                .font(.csSubtitle)
                .foregroundStyle(Color.csInk)
            Text(filter.isDefault ? "Be the first to post your sky." : "Try a longer time or another country.")
                .font(.csBody)
                .foregroundStyle(Color.csInkMuted)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, CSSpace.l)
        .padding(.vertical, CSSpace.s)
        .csFrozen(in: RoundedRectangle(cornerRadius: CSRadius.card, style: .continuous))
        .offset(y: 170)
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
    }

    /// Tiny clouds and sparkles around the globe. Decoration only: they never catch touches.
    private var decorations: some View {
        ZStack {
            FloatingDecor(systemImage: "cloud.fill", size: 34).offset(x: -140, y: -230)
            FloatingDecor(systemImage: "sparkle", size: 18, color: CSPalette.sun400, delay: 0.6).offset(x: 150, y: -250)
            FloatingDecor(systemImage: "heart.fill", size: 14, color: CSPalette.orangi400, delay: 1.1).offset(x: 155, y: 170)
            FloatingDecor(systemImage: "cloud.fill", size: 24, delay: 1.6).offset(x: -150, y: 190)
        }
        .allowsHitTesting(false)
    }

    /// The Post button, with the docked bar under it (like the bar at the bottom of Apple Maps).
    private var bottomBar: some View {
        VStack(spacing: 10) {
            postButton
            dock
        }
        .padding(.bottom, CSSpace.xxs)
    }

    /// A slim glass bar along the bottom, about the size of the one in Apple Maps: grab handle,
    /// search field on the left, settings on the right. Tap the field or swipe the bar up to search.
    private var dock: some View {
        VStack(spacing: 5) {
            Capsule()
                .fill(Color.csInkMuted.opacity(0.45))
                .frame(width: 36, height: 4)
                .accessibilityHidden(true)
            HStack(spacing: 8) {
                Button { showSearch = true } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").font(.system(size: 16, weight: .semibold))
                        Text("Search a city").foregroundStyle(Color.csInkMuted)
                        Spacer(minLength: 0)
                    }
                    .font(.system(.callout, design: .rounded))
                    .foregroundStyle(Color.csInk)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)          // 44pt: the smallest comfortable tap target
                    .background(Color.csBackground, in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.csRim, lineWidth: 1.5))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Search a city")
                .accessibilityHint("Flies the globe to the city you pick")

                filterMenu
            }
        }
        .padding(.top, 7)
        .padding(.horizontal, 10)
        .padding(.bottom, 10)
        .csGlass(in: RoundedRectangle(cornerRadius: 32, style: .continuous))
        .padding(.horizontal, 28)            // room on both sides, so the bar floats like in Apple Maps
        .gesture(DragGesture(minimumDistance: 12).onEnded { if $0.translation.height < -20 { showSearch = true } })
    }

    private var postButton: some View {
        Button {
            // First post: ask for agreement to the community rules before opening the camera.
            if env.terms.hasAccepted { showPost = true } else { showTerms = true }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "camera.fill")
                Text("Post your sky")
            }
        }
        .buttonStyle(CSFloatingButtonStyle())
        .sensoryFeedback(.impact(weight: .light), trigger: showPost)
    }

    private func load() async {
        allSkies = (try? await env.skies.listApproved()) ?? []
    }
}

#Preview {
    GlobeScreen().environment(AppEnvironment.make())
}
