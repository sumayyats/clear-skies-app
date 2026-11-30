import SwiftUI

// A round country flag with a thin border, plus the "country tag" pill from Figma.
//
// The flag artwork will be the circle-flags SVGs (MIT licence) in the asset catalog,
// named "flag-id", "flag-my" and so on (lower-case ISO code). Until those are added,
// or if one is missing, we fall back to the emoji flag so nothing is ever blank.
//
// The accessibility label is the country name, e.g. "Indonesia".

struct CountryFlag: View {
    let code: String            // ISO 3166 code, e.g. "ID". Palestine is "PS".
    var size: CGFloat = 32

    private var assetName: String { "flag-\(code.lowercased())" }
    private var hasArtwork: Bool { UIImage(named: assetName) != nil }

    var body: some View {
        Group {
            if hasArtwork {
                Image(assetName)
                    .resizable()
                    .scaledToFill()
            } else {
                // Fallback: emoji flag on a soft circle.
                ZStack {
                    Color.csSurface
                    Text(Self.emoji(for: code))
                        .font(.system(size: size * 0.62))
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Color.csBorder, lineWidth: 1))
        .accessibilityElement()
        .accessibilityLabel(Self.name(for: code))
    }

    static func name(for code: String) -> String {
        if let name = CountryNames.overrides[code.uppercased()] { return name }
        return Locale.current.localizedString(forRegionCode: code.uppercased()) ?? code.uppercased()
    }

    /// Turns "ID" into the flag emoji by shifting each letter into the regional-indicator block.
    static func emoji(for code: String) -> String {
        code.uppercased().unicodeScalars.compactMap { scalar in
            UnicodeScalar(127397 + scalar.value).map(String.init)
        }.joined()
    }
}

/// Figma "Tag · Indonesia": a pill with a flag and the country name. `compact` is the small CA style.
struct CountryTag: View {
    let code: String
    var name: String? = nil
    var compact = false

    var body: some View {
        HStack(spacing: compact ? 6 : 10) {
            CountryFlag(code: code, size: compact ? 24 : 32)
            Text(compact ? code.uppercased() : (name ?? CountryFlag.name(for: code)))
                .font(.system(compact ? .footnote : .subheadline, design: .rounded, weight: .bold))
                .foregroundStyle(Color.csInk)
        }
        .padding(.leading, compact ? 4 : 6)
        .padding(.trailing, compact ? 12 : 16)
        .frame(minHeight: compact ? 32 : 44)
        .background(compact ? Color.csBackground : Color.csSurface, in: Capsule())
        .overlay {
            if compact { Capsule().strokeBorder(Color.csBorder, lineWidth: 1.5) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name ?? CountryFlag.name(for: code))
    }
}

/// Country names we show differently from iOS's built-in list.
enum CountryNames {
    static let overrides: [String: String] = [
        "PS": "Palestine",
    ]
}
