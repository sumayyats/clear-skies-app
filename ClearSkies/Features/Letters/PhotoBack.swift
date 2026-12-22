import SwiftUI

// The back of the polaroid (Figma 05): where, when, and what the weather was when it was posted.
// A fact we don't have is left out. Nothing is ever guessed.

struct PhotoBack: View {
    let sky: Sky

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                place
                    .foregroundStyle(PaperInk.letter)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                // No clock time: we don't know the time zone it was posted in.
                Text("\(sky.createdAt.formatted(.dateTime.day().month(.wide))) · \(SkyText.postedAgo(sky.createdAt))")
                    .font(.csCaption)
                    .foregroundStyle(PaperInk.muted)
                    .padding(.top, 4)
                    .padding(.bottom, CSSpace.l)

                row("Sky", sky.condition.spokenName)
                if let degrees = sky.temperatureC { row("Temperature", LocalWeatherPill.temperature(degrees)) }
                if let aqi = sky.aqi { row("Air quality", "\(aqi) · \(SkyText.airQualityLevel(for: aqi).name)") }

                Text("City only. No exact location is saved.")
                    .font(.csCaption)
                    .foregroundStyle(PaperInk.muted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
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
            Text("\(sky.city), \(country)").font(.csTitle).csTightHeading().lineLimit(1)
            Text("\(sky.city), \(country)").font(.system(.title2, design: .rounded, weight: .bold)).lineLimit(1)
            Text("\(sky.city), \(country)").font(.csSubtitle).lineLimit(1)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: sky.city).font(.csTitle).csTightHeading()
                Text(verbatim: country).font(.csSubtitle)
            }
        }
    }

    private func row(_ title: LocalizedStringKey, _ value: String) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.csCaption).foregroundStyle(PaperInk.muted)
                Spacer(minLength: CSSpace.s)
                Text(value).font(.csBody).foregroundStyle(Color(csHex: 0x2B1A10))
                    .multilineTextAlignment(.trailing)
            }
            .frame(minHeight: 51)
            Rectangle().fill(PaperInk.rule.opacity(0.7)).frame(height: 1)
        }
        .accessibilityElement(children: .combine)
    }
}
