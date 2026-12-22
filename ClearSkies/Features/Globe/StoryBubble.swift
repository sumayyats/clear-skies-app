import SwiftUI

// The round photo on the globe and the map (Figma "01 Home").
//  - It shows the newest sky there.
//  - Orange ring + number = skies you haven't watched yet. White ring = you've seen them all.
//  - Busier places are a little bigger.

/// One sky as a picture: the photo, or a soft coloured tile with the painted icon when there is none.
struct SkyThumb: View {
    let sky: Sky
    var url: URL?
    var symbolSize: CGFloat = 20
    /// How sharp the photo needs to be (long side, in pixels). Bubbles need little, stories need a lot.
    var pixels = 300

    @State private var loaded: UIImage?

    var body: some View {
        // The flexible clear view sets the size. The photo fills it and never pushes the layout around.
        Color.clear
            .overlay { picture }
            .clipped()
            .task(id: url) {
                guard let url else { return }
                loaded = await PhotoLoader.load(url, pixels: pixels)
            }
    }

    @ViewBuilder
    private var picture: some View {
        if let photo = loaded ?? url.flatMap({ PhotoLoader.cached($0, pixels: pixels) }) {
            Image(uiImage: photo).resizable().scaledToFill()
        } else if let sample = sky.samplePhoto.flatMap({ UIImage(named: $0) }) {
            Image(uiImage: sample).resizable().scaledToFill()
        } else {
            LinearGradient(colors: [sky.condition.color.opacity(0.75), sky.condition.color.opacity(0.35)],
                           startPoint: .top, endPoint: .bottom)
                .background(Color.white)
                .overlay { if url == nil { ConditionIcon(condition: sky.condition, size: symbolSize) } }
        }
    }
}

struct StoryBubble: View {
    let skies: [Sky]              // newest first, never empty
    let unseen: Int
    let action: () -> Void

    @Environment(AppEnvironment.self) private var env
    @Environment(\.globeTheme) private var theme

    /// 50pt when seen, then 54, 58, 62 as more new skies arrive (the sizes in Figma).
    static func diameter(unseen: Int) -> CGFloat {
        unseen == 0 ? 50 : min(62, 52 + CGFloat(unseen) * 2)
    }

    var body: some View {
        let size = Self.diameter(unseen: unseen)
        Button(action: action) {
            SkyThumb(sky: skies[0], url: env.skies.thumbURL(for: skies[0]), symbolSize: 34)
                .frame(width: size, height: size)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(unseen > 0 ? GlobeTheme.ring : Color.white, lineWidth: 4))
                .shadow(color: .black.opacity(0.25), radius: 5, y: 4)
                .overlay(alignment: .topTrailing) { badge.offset(x: 6, y: -6) }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spoken)
        .accessibilityHint("Opens this place")
    }

    private var spoken: String {
        if skies.count == 1 { return SkyText.spokenSummary(skies[0]) }
        let city = skies[0].city
        if unseen == 1 { return String(localized: "\(city), 1 new sky") }
        return unseen > 0 ? String(localized: "\(city), \(unseen) new skies") : String(localized: "\(city), \(skies.count) skies")
    }

    @ViewBuilder
    private var badge: some View {
        if unseen > 0 {
            Text(unseen > 99 ? "99+" : "\(unseen)")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(theme.onAccent)
                .padding(.horizontal, 5)
                .frame(minWidth: 22, minHeight: 22)
                .background(theme.accent, in: Capsule())
                .overlay(Capsule().strokeBorder(.white, lineWidth: 2))
        }
    }
}
