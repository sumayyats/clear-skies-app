import SwiftUI

// HOME (Figma "01 Home"): the globe of posted skies.
//  - Top: the title, settings, and a pill with the weather in your city.
//  - Corner: zoom and list. Bottom (HomeBottomBar): Post your sky, search and filter.
//  - Zoom in far enough, or open a place, and the globe becomes Apple Maps. Zoom far out and it's back.
//  - Tapping a photo bubble opens the place sheet; tapping a photo there plays the skies as stories.

struct GlobeScreen: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.globeTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var allSkies: [Sky] = []
    @State private var hasLoaded = false       // so "No skies here yet" doesn't flash while they are on their way
    @State private var loadProblem: LocalizedStringKey?      // the skies couldn't be loaded
    @State private var filter = GlobeFilter()
    @State private var showList = false
    @State private var place: Place?           // the place sheet
    @State private var map: MapFocus?          // set = Apple Maps is showing instead of the globe
    @State private var globeFocus: GlobeFocus? // where the globe should look when it comes back
    @State private var listStory: StoryReel?   // stories opened from the list
    @State private var showSearch = false
    @State private var showPost = false
    @State private var showTerms = false
    @State private var showSettings = false

    private var skies: [Sky] { filter.apply(to: allSkies).sorted { $0.createdAt > $1.createdAt } }

    /// Countries that have at least one sky, for the filter menu.
    private var countries: [String] {
        Array(Set(allSkies.map(\.countryCode))).sorted { CountryFlag.name(for: $0) < CountryFlag.name(for: $1) }
    }

    var body: some View {
        ZStack {
            SceneBackground()
            // Home stays in place under the list, so the globe is exactly as you left it.
            home.allowsHitTesting(!showList)
            if showList {
                ZStack {
                    SceneBackground()
                    SkyListView(skies: skies, problem: loadProblem, onRetry: retry, onSelect: { listStory = StoryReel(skies: skies, start: $0) },
                                onClose: { showList = false })
                }
                .accessibilityElement(children: .contain)
                .accessibilityAddTraits(.isModal)       // VoiceOver stays in the list, not in Home under it
                .transition(.opacity)
            }
            if skies.isEmpty && map == nil && hasLoaded && loadProblem == nil { emptyState }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: showList)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: map == nil)
        .task { await load() }
        // The weather pill: checks when you open the app or come back to it, and now and then while it stays open.
        .task(id: phase) {
            while phase == .active && !Task.isCancelled {
                await env.localWeather.refreshIfOld()
                try? await Task.sleep(for: .seconds(LocalWeatherModel.freshFor))
            }
        }
        // Back in the app after it went wrong? Quietly try again.
        .onChange(of: phase) { _, new in if new == .active && loadProblem != nil { retry() } }
        .onAppear { if voiceOver { showList = true } }   // the list is easier with VoiceOver
        .sheet(item: $place) { place in
            PlaceSheet(place: place, loadProblem: loadProblem) { Task { await load() } }
        }
        .sheet(isPresented: $showSearch) {
            PlaceSearchSheet { city in
                showSearch = false
                after(0.4) { open(Place(city: city, among: skies)) }
            }
        }
        .fullScreenCover(item: $listStory) { reel in
            StoryViewer(reel: reel) { Task { await load() } }
        }
        .fullScreenCover(isPresented: $showPost, onDismiss: { Task { await load() } }) {
            PostSkyView()
        }
        .sheet(isPresented: $showTerms) {
            TermsSheet {
                env.terms.accept()
                showTerms = false
                after(0.4) { showPost = true }     // wait for the sheet to slide away
            } onCancel: {
                showTerms = false
            }
        }
        // Loads again on closing: someone may have been unblocked in Settings.
        .sheet(isPresented: $showSettings, onDismiss: { Task { await load() } }) {
            SettingsView()
        }
        .sensoryFeedback(.selection, trigger: place?.id)
        .sensoryFeedback(.impact(weight: .light), trigger: showPost)
    }

    // MARK: Pieces

    private var home: some View {
        ZStack {
            // The globe stays underneath the map and rests there (see `isActive` in GlobeView).
            ZStack {
                sparkles
                GlobeView(skies: skies, onOpen: openGroup,
                          onCloser: { lat, lng in map = MapFocus(lat: lat, lng: lng, span: 12) },
                          onList: { showList = true },
                          isActive: map == nil && !showList, lookAt: globeFocus)
                    .padding(.bottom, 129)       // puts the globe's middle where Figma has it
            }
            .allowsHitTesting(map == nil)
            // Must be the only accessibilityHidden around the globe: an outer "false" cancels an inner "true".
            .accessibilityHidden(map != nil || showList)

            if let map {
                PlaceMapView(skies: skies, focus: map, onOpen: openGroup,
                             onLeave: { lat, lng in
                                 globeFocus = GlobeFocus(lat: lat, lng: lng)
                                 self.map = nil
                             },
                             onList: { showList = true })
                    .transition(.opacity)
            }
        }
        .overlay(alignment: .top) { topBar }
        .overlay(alignment: .bottom) {
            HomeBottomBar(filter: $filter, countries: countries,
                          onPost: { closingPlace { startPost() } },
                          onSearch: { closingPlace { showSearch = true } })
        }
    }

    private var topBar: some View {
        VStack(spacing: CSSpace.xxs) {
            ZStack {
                Text("ClearSkies")
                    .font(.system(.footnote, design: .rounded, weight: .bold))
                    // The map has its own light and dark looks, so use the normal text colour there.
                    .foregroundStyle(map == nil ? theme.titleColor : Color.csInkMuted)
                    .accessibilityAddTraits(.isHeader)
                    // On the map the title sits on roads and place names, so it gets its own white pill.
                    .padding(.horizontal, CSSpace.s)
                    .padding(.vertical, 6)
                    .background { if map != nil { Color.clear.homeSurface(in: Capsule()) } }
                    .environment(\.colorScheme, map == nil ? scheme : .light)
                HStack {
                    Spacer()
                    Button { closingPlace { showSettings = true } } label: {
                        CSIcon(.settings, size: 22)
                            .foregroundStyle(Color.csInk)
                            .frame(width: 44, height: 44)
                            .homeSurface(in: Circle())
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("Settings and about")
                    .environment(\.colorScheme, .light)
                }
            }
            LocalWeatherPill(model: env.localWeather,
                             onOpen: { open(Place(city: $0, among: skies)) },
                             onSearch: { showSearch = true })
                .environment(\.colorScheme, .light)
            if let loadProblem {
                LoadProblemPill(text: loadProblem, onRetry: retry)
                    .environment(\.colorScheme, .light)
            }
        }
        .padding(.horizontal, CSSpace.m)
        // Bigger text than this would cover the globe. The list has no limit.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    /// The two gold sparkles beside the globe. Decoration only.
    private var sparkles: some View {
        ZStack {
            CSIcon(.sparkle, size: 18).offset(x: 164, y: -222)
            CSIcon(.sparkle, size: 18).offset(x: -156, y: 128)
        }
        .foregroundStyle(Color(csHex: 0xF2B33D))
        .allowsHitTesting(false)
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
        .homeSurface(in: RoundedRectangle(cornerRadius: CSRadius.card, style: .continuous))
        .environment(\.colorScheme, .light)
        .offset(y: 100)
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
    }

    // MARK: Actions

    /// A bubble was tapped.
    private func openGroup(_ group: [Sky]) {
        if let place = Place(skies: group) { open(place) }
    }

    /// Shows the place on the map, with its sheet over it.
    private func open(_ place: Place) {
        map = MapFocus(lat: place.city.lat, lng: place.city.lng, aboveSheet: true)
        showList = false
        self.place = place
    }

    private func startPost() {
        // First post: ask for agreement to the community rules before opening the camera.
        if env.terms.hasAccepted { showPost = true } else { showTerms = true }
    }

    /// iOS shows one sheet at a time: close the place sheet first if it is open.
    private func closingPlace(_ action: @escaping () -> Void) {
        guard place != nil else { return action() }
        place = nil
        after(0.4, action)
    }

    private func after(_ seconds: Double, _ action: @escaping () -> Void) {
        Task {
            try? await Task.sleep(for: .seconds(seconds))
            action()
        }
    }

    private func load() async {
        do {
            allSkies = try await env.skies.listApproved()
            loadProblem = nil
        } catch {
            if Task.isCancelled { return }
            // The skies you already had stay on the globe.
            loadProblem = Problem.isOffline(error) ? "You’re offline. Try again" : "Couldn’t load the skies. Try again"
        }
        hasLoaded = true
    }

    private func retry() {
        Task { await load() }
        Task { await env.localWeather.start() }
    }
}

#Preview {
    GlobeScreen().environment(AppEnvironment.make())
}
