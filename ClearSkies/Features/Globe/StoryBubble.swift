import SwiftUI

// The round "preview" on the map where several skies sit close together (like Snapchat's map).
//  - It shows ONE icon for the majority sky condition there, using its painted icon.
//  - The orange number is how many of them are NEW to you. It disappears once you've watched them.
//  - Tap it to open the skies full screen as stories (StoryViewer).

/// A small picture of one sky: the photo, or (for sample skies) a soft coloured tile with its icon.
struct SkyThumb: View {
    let sky: Sky
    var url: URL?
    var symbolSize: CGFloat = 20

    var body: some View {
        ZStack {
            LinearGradient(colors: [sky.condition.color.opacity(0.75), sky.condition.color.opacity(0.35)],
                           startPoint: .top, endPoint: .bottom)
            if let url {
                AsyncImage(url: url) { phase in
                    if let image = phase.image { image.resizable().scaledToFill() }
                }
            } else {
                ConditionIcon(condition: sky.condition, size: symbolSize)
            }
        }
    }
}

struct StoryBubble: View {
    let dominant: SkyCondition       // the sky condition most skies here share
    let count: Int                // how many skies are in this bubble
    let unseen: Int
    let action: () -> Void

    @Environment(\.globeTheme) private var theme

    var body: some View {
        Button(action: action) {
            icon
                .frame(width: 46, height: 46)
                .clipShape(Circle())
                // Accent ring = there is something new here. White ring = you've seen it all.
                .overlay(Circle().strokeBorder(unseen > 0 ? theme.accent : Color.white, lineWidth: 3))
                .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
                .overlay(alignment: .topTrailing) { badge.offset(x: 8, y: -8) }
                .frame(width: 56, height: 56)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(unseen > 0 ? "\(unseen) new skies here, including \(dominant.spokenName)"
                                        : "\(count) skies here, including \(dominant.spokenName)")
        .accessibilityHint("Opens a preview")
    }

    /// The painted icon of the majority condition.
    private var icon: some View {
        ZStack {
            Color.white
            ConditionIcon(condition: dominant, size: 32)
        }
    }

    @ViewBuilder
    private var badge: some View {
        if unseen > 0 {
            Text(unseen > 99 ? "99+" : "\(unseen)")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .foregroundStyle(theme.onAccent)
                .padding(.horizontal, 6)
                .frame(minWidth: 22, minHeight: 22)
                .background(theme.accent, in: Capsule())
                .overlay(Capsule().strokeBorder(.white, lineWidth: 2))
        }
    }
}
