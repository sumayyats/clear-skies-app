import SwiftUI

// The back of the polaroid (Figma 05): where, when, and what the weather was when it was posted.
// A fact we don't have is left out. Nothing is ever guessed.

struct PhotoBack: View {
    let sky: Sky
    var onFlip: () -> Void

    var body: some View {
        VStack(spacing: CSSpace.m) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(sky.city), \(CountryFlag.name(for: sky.countryCode))")
                        .font(.csTitle).csTightHeading()
                        .foregroundStyle(PaperInk.letter)
                        .accessibilityAddTraits(.isHeader)
                    // No clock time: we don't know the time zone it was posted in.
                    Text("\(sky.createdAt.formatted(.dateTime.day().month(.wide))) · \(SkyText.postedAgo(sky.createdAt))")
                        .font(.csCaption)
                        .foregroundStyle(PaperInk.muted)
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
                .padding(.bottom, 50)
            }
            .scrollBounceBehavior(.basedOnSize)

            Button(action: onFlip) {
                Text("Flip to photo")
                    .font(.csButton)
                    .foregroundStyle(Color.csInk)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Color.csBackground, in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.csBorder, lineWidth: 1))
                    .contentShape(Capsule())
            }
            .buttonStyle(PressableStyle())
            .padding(.horizontal, CSSpace.xl)
            .padding(.bottom, CSSpace.xl)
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
