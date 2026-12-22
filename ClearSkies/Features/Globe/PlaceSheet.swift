import SwiftUI

// The sheet for one place (Figma "02 Place preview", and "02b Place full info" when you drag it up):
// its photos, today's weather with a bookmark, four weather details and the latest skies.
// Tap a photo to watch the skies as stories, starting there.

struct PlaceSheet: View {
    let place: Place
    /// Called after someone was blocked, so Home can reload.
    var onBlocked: () -> Void

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss
    @State private var detent: PresentationDetent = PlaceSheet.small
    @State private var story: StoryReel?      // the skies full screen, on top of this sheet

    /// The small height shows everything down to the weather card, with the map above it.
    static let small = PresentationDetent.height(470)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CSSpace.m) {
                header.padding(.horizontal, CSSpace.m)
                if place.skies.isEmpty { noSkies } else { photos }
                PlaceWeatherView(city: place.city)
                    .padding(.horizontal, CSSpace.m)
                if !place.skies.isEmpty { latest.padding(.horizontal, CSSpace.m) }
                Text("Weather from Open-Meteo. Not an official forecast.")
                    .font(.csCaption)
                    .foregroundStyle(Color.csInkMuted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, CSSpace.m)
            }
            .padding(.top, 26)
            .padding(.bottom, CSSpace.xl)
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([Self.small, .large], selection: $detent)
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(38)
        .presentationBackground(Color.csBackground)
        // The map behind stays usable while the sheet is small.
        .presentationBackgroundInteraction(.enabled(upThrough: Self.small))
        .fullScreenCover(item: $story) { reel in
            StoryViewer(reel: reel) {
                dismiss()
                onBlocked()
            }
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .top, spacing: CSSpace.xs) {
            // Keeps the title in the middle. The envelope (Your letters) goes here in step 5.
            Color.clear.frame(width: 44, height: 44)
            VStack(spacing: 2) {
                Text(place.city.name)
                    .font(.csTitle).csTightHeading()
                    .foregroundStyle(Color.csInk)
                    .lineLimit(2).minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                Text(caption)
                    .font(.csCaption)
                    .foregroundStyle(Color.csInkMuted)
                if place.hasSamples { SampleBadge() }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            SheetRoundButton(icon: .close, label: "Close") { dismiss() }
        }
    }

    private var caption: String {
        let country = CountryFlag.name(for: place.city.countryCode)
        switch place.skies.count {
        case 0: return country
        case 1: return String(localized: "\(country) · 1 sky nearby")
        default: return String(localized: "\(country) · \(place.skies.count) skies nearby")
        }
    }

    private var noSkies: some View {
        VStack(spacing: 4) {
            Text("No skies here yet").font(.csSubtitle).foregroundStyle(Color.csInk)
            Text("Be the first to post one.").font(.csBody).foregroundStyle(Color.csInkMuted)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, CSSpace.xl)
        .accessibilityElement(children: .combine)
    }

    // MARK: Photos

    private var photos: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: CSSpace.s) {
                ForEach(Array(place.skies.enumerated()), id: \.element.id) { index, sky in
                    Button { story = StoryReel(skies: place.skies, start: index) } label: { photo(sky) }
                        .buttonStyle(PressableStyle())
                        .accessibilityLabel(SkyText.spokenSummary(sky))
                        .accessibilityHint("Opens the stories")
                }
            }
            .padding(.horizontal, CSSpace.m)
        }
        .frame(height: 262)
    }

    private func photo(_ sky: Sky) -> some View {
        SkyThumb(sky: sky, url: env.skies.photoURL(for: sky), symbolSize: 72, pixels: 900)
            .frame(width: 138, height: 262)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(alignment: .bottomLeading) {
                Text(SkyText.shortAgo(sky.createdAt))
                    .font(.csCaption)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .padding(.horizontal, CSSpace.s)
                    .frame(minWidth: 70, minHeight: 24)
                    .background(.black.opacity(0.45), in: Capsule())
                    .padding(10)
            }
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    // MARK: Latest skies

    private var latest: some View {
        VStack(alignment: .leading, spacing: CSSpace.xs) {
            Text("Latest skies")
                .font(.csSubtitle)
                .foregroundStyle(Color.csInk)
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(place.skies.prefix(10).enumerated()), id: \.element.id) { index, sky in
                Button { story = StoryReel(skies: place.skies, start: index) } label: { row(sky) }
                    .buttonStyle(PressableStyle())
                    .accessibilityHint("Opens the stories")
            }
        }
    }

    private func row(_ sky: Sky) -> some View {
        HStack(spacing: CSSpace.s) {
            SkyThumb(sky: sky, url: env.skies.photoURL(for: sky), symbolSize: 28)
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 0) {
                Text("\(sky.condition.spokenName) · \(SkyText.shortAgo(sky.createdAt))")
                    .foregroundStyle(Color.csInk)
                if let note = sky.note, !note.isEmpty {
                    Text(note).foregroundStyle(Color.csInkMuted).lineLimit(2)
                }
            }
            .font(.csCaption)
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, CSSpace.xs)
        .background(Color.csSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
