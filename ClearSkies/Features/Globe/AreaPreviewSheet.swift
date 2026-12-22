import SwiftUI

// The page you get when you tap a pin or bubble, BEFORE the stories. It works like the Apple Maps panel:
//  - A bottom sheet over the globe. The globe stays usable behind it (turn, pinch, tap another area).
//  - Drag it between three heights. Small: the place and a "Watch stories" row. Medium and large: sky
//    conditions as round icons, air quality, and the latest note. Swipe down (or tap X) to close.
//  - Tapping a bubble of several places zooms in first (see GlobeView), so this opens for one place
//    or for a group that can't be split further.

struct AreaPreviewSheet: View {
    let reel: StoryReel
    /// Called when a city is picked in the search field (the globe flies there).
    var onSearchPick: (City) -> Void
    var onWatch: () -> Void

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var search = CitySearch.loadBundled()
    @FocusState private var searching: Bool
    private var isSearching: Bool { searching || !query.isEmpty }

    /// Height of the small version (measured, so it always fits exactly and nothing is cropped).
    @State private var coreHeight: CGFloat = 250
    @State private var detent: PresentationDetent = .height(250 + topSpace + 8)

    private static let topSpace: CGFloat = 40
    private static let bottomSpace: CGFloat = 34
    private var topSpace: CGFloat { Self.topSpace }
    private var bottomSpace: CGFloat { Self.bottomSpace }
    // The sheet adds the home-indicator space itself, so only a small extra gap here.
    private var compactDetent: PresentationDetent { .height(coreHeight + topSpace + 8) }
    private var expanded: Bool { detent == .medium || detent == .large }

    private var summary: AreaSummary { AreaSummary(skies: reel.skies) }
    private var count: Int { reel.skies.count }
    private var unseen: Int { reel.skies.filter { !env.seen.contains($0.id) }.count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CSSpace.m) {
                // The small version. Always shown, always fully visible at the smallest height.
                VStack(alignment: .leading, spacing: CSSpace.s) {
                    PlaceSearchField(text: $query, focused: $searching) { dismiss() }
                    if !isSearching {
                    header
                    watchRow
                    }
                    if !expanded && !isSearching {
                        Button { detent = .medium } label: {
                            Label("See full information", systemImage: "chevron.up")
                        }
                        .buttonStyle(CSButtonStyle(kind: .text, size: .medium, fullWidth: true))
                    }
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                    // Only re-fit while small, so dragging to other heights can't fight the measurement.
                    guard !expanded else { coreHeight = height; return }
                    coreHeight = height
                    detent = .height(height + topSpace + 8)
                }

                if isSearching {
                    if query.isEmpty {
                        Text("Type a city to fly the globe there.")
                            .font(.csBody).foregroundStyle(Color.csInkMuted)
                    } else {
                        PlaceResults(query: query, search: search, onPick: onSearchPick)
                    }
                } else if expanded { moreInfo }
            }
            .padding(.horizontal, CSSpace.m)
            .padding(.top, topSpace)
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([compactDetent, .medium, .large], selection: $detent)
        .presentationDragIndicator(.visible)
        // The map behind stays interactive (like Apple Maps) and isn't dimmed.
        .presentationBackgroundInteraction(.enabled(upThrough: .medium))
        .presentationBackground(.regularMaterial)
        .animation(.spring(duration: 0.35), value: expanded)
        .onChange(of: searching) { _, now in if now { detent = .large } }
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: Small version

    private var header: some View {
        HStack(alignment: .top, spacing: CSSpace.xs) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    CountryFlag(code: summary.countryCodes.first ?? reel.skies[0].countryCode, size: 28)
                    Text(summary.title)
                        .font(.csTitle)
                        .foregroundStyle(Color.csInk)
                        .lineLimit(1)
                }
                HStack(spacing: 6) {
                    Text(placeLine)
                    if let latest = summary.latest { Text("·"); Text("Latest \(SkyText.postedAgo(latest))") }
                    if summary.allSamples { SampleBadge() }
                }
                .font(.csCaption)
                .foregroundStyle(Color.csInkMuted)
            }
            Spacer(minLength: 0)
        }
    }

    /// "Indonesia · 9 skies" or "Indonesia · 9 skies nearby" when they span several cities.
    private var placeLine: String {
        let country = CountryFlag.name(for: summary.countryCodes.first ?? reel.skies[0].countryCode)
        let skies = count == 1 ? "1 sky" : "\(count) skies"
        return summary.cityCount > 1 ? "\(country) · \(skies) nearby" : "\(country) · \(skies)"
    }

    /// The main action, as a Maps-style row: round icon, title, a line of detail, chevron.
    private var watchRow: some View {
        Button(action: onWatch) {
            SheetRow(icon: "play.fill", tint: Color.csPrimary,
                     title: count > 1 ? "Watch \(count) skies" : "Watch this sky",
                     detail: Text(headline)) {
                if unseen > 0 {
                    Text("\(unseen) new")
                        .font(.system(.footnote, design: .rounded, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 26)
                        .background(Color.csPrimary, in: Capsule())
                } else {
                    Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(Color.csInkMuted)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the stories")
    }

    /// "Mostly Haze, 6 of 10 skies", or "A mix of 3 sky conditions" when none is more than half.
    private var headline: LocalizedStringKey {
        if count == 1 { return "Sky: \(summary.dominant.spokenName)" }
        return summary.hasMajority
            ? "Mostly \(summary.dominant.spokenName), \(summary.dominantCount) of \(count) skies"
            : "A mix of \(summary.counts.count) sky conditions"
    }

    // MARK: Medium and large

    private var moreInfo: some View {
        VStack(alignment: .leading, spacing: CSSpace.m) {
            if count > 1 { conditions }

            VStack(spacing: CSSpace.xs) {
                SheetRow(icon: "aqi.medium", tint: CSPalette.sky400,
                         title: "Air quality",
                         detail: Text(aqiLine)) { EmptyView() }
                if let note = summary.latestNote {
                    SheetRow(icon: "text.bubble.fill", tint: CSPalette.leaf500,
                             title: "Latest note",
                             detail: Text(note), detailLines: 4) { EmptyView() }
                }
            }
        }
        .padding(.bottom, bottomSpace)
    }

    private var aqiLine: LocalizedStringKey {
        guard let aqi = summary.averageAQI else { return "No air quality numbers shared here yet." }
        let level = SkyText.airQualityLevel(for: aqi).rawValue
        return summary.aqiCount == 1 ? "AQI \(aqi) · \(level). From 1 post that shared a number."
                                     : "AQI \(aqi) · \(level). Average of \(summary.aqiCount) posts that shared a number."
    }

    /// The sky conditions as round icons with a name and a count, like "Places" in Apple Maps.
    private var conditions: some View {
        VStack(alignment: .leading, spacing: CSSpace.xs) {
            Text("Sky conditions")
                .font(.csSubtitle)
                .foregroundStyle(Color.csInk)
            // Ten conditions: two rows of five.
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: CSSpace.xs, alignment: .top), count: 5), spacing: CSSpace.s) {
                ForEach(SkyCondition.allCases) { level in
                    let n = summary.counts[level] ?? 0
                    VStack(spacing: 6) {
                        ConditionIcon(condition: level, size: 40)
                            .frame(width: 56, height: 56)
                            .background(level.color.opacity(0.16), in: Circle())
                        Text(level.title)
                            .font(.system(.caption, design: .rounded, weight: .bold))
                            .foregroundStyle(Color.csInk)
                            .lineLimit(2, reservesSpace: true)   // "Smoke or ash" needs two lines; same height for all
                            .minimumScaleFactor(0.8)
                            .multilineTextAlignment(.center)
                        Text("\(n)")
                            .font(.system(.caption, design: .rounded, weight: .bold))
                            .foregroundStyle(n > 0 ? Color.csPrimary : Color.csInkMuted)
                    }
                    .frame(maxWidth: .infinity)
                    .opacity(n > 0 ? 1 : 0.45)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(level.spokenName): \(n)")
                }
            }
        }
    }
}

/// A Maps-style row: a round coloured icon, a title with a line of detail, and something on the right.
struct SheetRow<Trailing: View>: View {
    let icon: String
    let tint: Color
    let title: LocalizedStringKey
    let detail: Text
    var detailLines = 2
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: CSSpace.s) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(tint, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(.headline, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.csInk)
                detail
                    .font(.csCaption)
                    .foregroundStyle(Color.csInkMuted)
                    .lineLimit(detailLines)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
            trailing
        }
        .padding(.horizontal, CSSpace.s)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.csBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.csBorder, lineWidth: 1.5))
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
