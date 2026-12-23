import SwiftUI

// The back of the polaroid (Figma 05): where, when, and what the weather was when it was posted.
// A fact we don't have is left out. Nothing is ever guessed.
// Everything on this paper is in the typewriter face, like the letter.

struct PhotoBack: View {
    let sky: Sky

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                place
                    .foregroundStyle(PaperInk.letter)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                // No clock time: we don't know the time zone it was posted in.
                Text("\(sky.createdAt.formatted(.dateTime.day().month(.wide))) · \(SkyText.postedAgo(sky.createdAt))")
                    .font(.csLetterCaption)
                    .foregroundStyle(PaperInk.muted)
                    .padding(.top, 4)
                    .padding(.bottom, CSSpace.l)

                row("Sky", sky.condition.spokenName)
                if let degrees = sky.temperatureC { row("Temperature", LocalWeatherPill.temperature(degrees)) }
                if let aqi = sky.aqi { row("Air quality", "\(aqi) · \(SkyText.airQualityLevel(for: aqi).name)") }

                VStack(alignment: .leading, spacing: 4) {
                    Text("For a sky like this").font(.csLetterCaption).foregroundStyle(PaperInk.muted)
                    Text(verbatim: WeatherTip.text(for: sky)).font(.csLetterSmall)
                        .foregroundStyle(Color(csHex: 0x2B1A10))
                }
                .fixedSize(horizontal: false, vertical: true)       // always all of its lines
                .padding(.top, CSSpace.l)
                .accessibilityElement(children: .combine)

                Text("City only. No exact location is saved.")
                    .font(.csLetterCaption)
                    .foregroundStyle(PaperInk.muted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, CSSpace.l)
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 32)
            .background { PaperSheet() }
            .padding(.horizontal, 30)
            .padding(.top, 28)
            .padding(.bottom, 130)          // room for "Flip to photo"
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    /// "London, United Kingdom" on one line, a little smaller if needed. Only a very long name,
    /// or very large text, goes on two lines: the city, then the country.
    private var place: some View {
        let country = CountryFlag.name(for: sky.countryCode)
        return ViewThatFits(in: .horizontal) {
            Text("\(sky.city), \(country)").font(.csLetterTitle).lineLimit(1)
            Text("\(sky.city), \(country)").font(.custom(LetterFont.name, size: 25, relativeTo: .title2)).lineLimit(1)
            Text("\(sky.city), \(country)").font(.custom(LetterFont.name, size: 20, relativeTo: .title3)).lineLimit(1)
            VStack(alignment: .leading, spacing: 0) {
                wholeWords(sky.city).font(.csLetterTitle)
                wholeWords(country).font(.custom(LetterFont.name, size: 20, relativeTo: .title3))
            }
        }
    }

    /// Typewriter letters are wide. A single long word gets smaller instead of being broken in two.
    private func wholeWords(_ words: String) -> some View {
        Text(verbatim: words)
            .lineLimit(words.contains(" ") ? nil : 1)
            .minimumScaleFactor(0.5)
    }

    private func row(_ title: LocalizedStringKey, _ value: String) -> some View {
        // Label and value side by side, or under each other when the text is very large.
        let isHuge = textSize.isAccessibilitySize
        let layout = isHuge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
                            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: CSSpace.s))
        return VStack(spacing: 0) {
            layout {
                Text(title).font(.csLetterCaption).foregroundStyle(PaperInk.muted)
                    .lineLimit(1).minimumScaleFactor(0.6)
                wholeWords(value).font(.csLetter).foregroundStyle(Color(csHex: 0x2B1A10))
                    .multilineTextAlignment(isHuge ? .leading : .trailing)
                    .frame(maxWidth: .infinity, alignment: isHuge ? .leading : .trailing)
            }
            .padding(.vertical, isHuge ? CSSpace.s : 0)
            .frame(minHeight: 51)
            Rectangle().fill(PaperInk.rule.opacity(0.7)).frame(height: 1)
        }
        .accessibilityElement(children: .combine)
    }
}
