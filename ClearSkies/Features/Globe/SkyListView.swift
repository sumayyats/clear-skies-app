import SwiftUI

// The same skies as a scrolling list of cards. Toggle it with the list button on the Globe.
// It is also the accessible alternative to the globe, and the fallback on slow devices.

struct SkyListView: View {
    var skies: [Sky]
    var onSelect: (Sky) -> Void

    @Environment(AppEnvironment.self) private var env

    var body: some View {
        ScrollView {
            LazyVStack(spacing: CSSpace.s) {
                ForEach(skies) { sky in
                    Button { onSelect(sky) } label: { card(sky) }
                        .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, CSSpace.m)
            .padding(.top, 120)        // room for the top bar and legend
            .padding(.bottom, 190)     // room for the Post button and the dock
        }
    }

    private func card(_ sky: Sky) -> some View {
        HStack(spacing: CSSpace.s) {
            SkyPhoto(sky: sky, url: env.skies.photoURL(for: sky), compact: true)
                .frame(width: 72, height: 72)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    CountryFlag(code: sky.countryCode, size: 20)
                    Text(sky.city)
                        .font(.system(.body, design: .rounded, weight: .bold))
                        .foregroundStyle(Color.csInk)
                        .lineLimit(1)
                }
                HStack(spacing: 6) {
                    ConditionChip(level: sky.condition)
                    if sky.isSample { SampleBadge() }
                }
                Text(SkyText.postedAgo(sky.createdAt))
                    .font(.csCaption)
                    .foregroundStyle(Color.csInkMuted)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Color.csInkMuted)
        }
        .padding(CSSpace.s)
        .background(Color.csSurface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SkyText.spokenSummary(sky))
        .accessibilityAddTraits(.isButton)
    }
}
