import SwiftUI

// Small pieces shared by the lists, the story viewer and the place sheet.

/// Why someone reports a sky or a letter.
enum ReportReason: String, CaseIterable, Identifiable {
    case personal, offensive, notSky, spam
    var id: String { rawValue }
    var title: String {
        switch self {
        case .personal: "Shows a face or personal info"
        case .offensive: "Offensive or unsafe"
        case .notSky: "Not a sky photo"
        case .spam: "Spam or misleading"
        }
    }
}

/// Marks the built-in example skies, so nobody takes them for real ones.
struct SampleBadge: View {
    var body: some View {
        Text("Sample")
            .font(.system(.caption2, design: .rounded, weight: .heavy))
            .fixedSize()              // one word, never broken in two
            .foregroundStyle(Color.csOnSecondaryFill)
            .padding(.horizontal, 8)
            .frame(minHeight: 20)
            .background(Color.csSecondaryFill, in: Capsule())
    }
}

/// One sky as a white card: photo, city, how it looked and when. Used by the list and by Your letters.
struct SkyRow: View {
    let sky: Sky
    var showsFlag = false

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        // With very large text the Sample tag goes under the words instead of beside them.
        let isHuge = textSize.isAccessibilitySize
        let details = isHuge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(spacing: 6))
        return HStack(spacing: CSSpace.s) {
            SkyThumb(sky: sky, url: env.skies.thumbURL(for: sky), symbolSize: 36)
                .frame(width: 62, height: 58)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(alignment: .topTrailing) {
                    if showsFlag { CountryFlag(code: sky.countryCode, size: 22).offset(x: 7, y: -7) }
                }
            VStack(alignment: .leading, spacing: 2) {
                Text(sky.city)
                    .font(.csSubtitle)
                    .foregroundStyle(Color.csInk)
                    .lineLimit(isHuge ? 2 : 1)
                details {
                    Text("\(sky.condition.spokenName) · \(SkyText.shortAgo(sky.createdAt))")
                        .font(.csCaption)
                        .foregroundStyle(Color.csInkMuted)
                    if sky.isSample { SampleBadge() }
                }
            }
            .padding(.leading, showsFlag ? CSSpace.xxs : 0)
            Spacer(minLength: 0)
            CSIcon(.chevron, size: 18).foregroundStyle(Color.csInkMuted)
        }
        .padding(.horizontal, CSSpace.s)
        .padding(.vertical, CSSpace.s)
        .background(Color.csBackground, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .cardOutline()
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SkyText.spokenSummary(sky))
        .accessibilityAddTraits(.isButton)
    }
}

/// "You're offline. Try again": a small white pill you can tap.
struct LoadProblemPill: View {
    let text: LocalizedStringKey
    var onRetry: () -> Void

    var body: some View {
        Button(action: onRetry) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.clockwise").foregroundStyle(Color.csPrimary).accessibilityHidden(true)
                Text(text).foregroundStyle(Color.csInk).multilineTextAlignment(.leading)
            }
            .font(.csCaption)
            .padding(.horizontal, CSSpace.m)
            .padding(.vertical, CSSpace.xs)
            .frame(minHeight: 44)
            .homeSurface(in: Capsule())
        }
        .buttonStyle(PressableStyle())
        .environment(\.colorScheme, .light)      // the pill is white in every theme, so its words stay dark
        .accessibilityHint("Tries again")
    }
}
