import SwiftUI

// The same skies as a list, newest first (Figma "10 List view"). Open it with the list button.
// It is also the easier way in with VoiceOver, and the fallback on slow phones.

struct SkyListView: View {
    var skies: [Sky]                    // newest first
    var onSelect: (Int) -> Void         // which row was tapped
    var onClose: () -> Void

    @Environment(AppEnvironment.self) private var env

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                Text("Latest skies")
                    .font(.csTitle).csTightHeading()
                    .foregroundStyle(Color.csInk)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.bottom, CSSpace.xxs)
                ForEach(Array(skies.enumerated()), id: \.element.id) { index, sky in
                    Button { onSelect(index) } label: { row(sky) }
                        .buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, CSSpace.m)
            .padding(.top, CSSpace.m)
            .padding(.bottom, 90)      // room for the round close button
        }
        .overlay(alignment: .bottom) {
            SheetRoundButton(icon: .close, label: "Show globe", diameter: 54, action: onClose)
                .padding(.bottom, CSSpace.xs)
        }
    }

    private func row(_ sky: Sky) -> some View {
        HStack(spacing: CSSpace.s) {
            SkyThumb(sky: sky, url: env.skies.photoURL(for: sky), symbolSize: 36)
                .frame(width: 62, height: 58)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(sky.city)
                    .font(.csSubtitle)
                    .foregroundStyle(Color.csInk)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text("\(sky.condition.spokenName) · \(SkyText.shortAgo(sky.createdAt))")
                        .font(.csCaption)
                        .foregroundStyle(Color.csInkMuted)
                    if sky.isSample { SampleBadge() }
                }
            }
            Spacer(minLength: 0)
            CSIcon(.chevron, size: 18).foregroundStyle(Color.csInkMuted)
        }
        .padding(.horizontal, CSSpace.s)
        .padding(.vertical, CSSpace.s)
        .background(Color.csBackground, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color.csSurface, lineWidth: 1.5))
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SkyText.spokenSummary(sky))
        .accessibilityAddTraits(.isButton)
    }
}
