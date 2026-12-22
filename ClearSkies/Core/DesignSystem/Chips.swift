import SwiftUI

// Air-quality chips and the alert banner from the Figma "Components" page.

enum AirQualityLevel: String, CaseIterable {
    case good, moderate, sensitive, unhealthy, veryUnhealthy, hazardous

    /// The six official names of the US Air Quality Index.
    var name: String {
        switch self {
        case .good: String(localized: "Good")
        case .moderate: String(localized: "Moderate")
        case .sensitive: String(localized: "Unhealthy for sensitive groups")
        case .unhealthy: String(localized: "Unhealthy")
        case .veryUnhealthy: String(localized: "Very unhealthy")
        case .hazardous: String(localized: "Hazardous")
        }
    }

    var background: Color {
        switch self {
        case .good: CSPalette.leaf100
        case .moderate, .sensitive: CSPalette.chipModerateBackground
        case .unhealthy, .veryUnhealthy: CSPalette.ember100
        case .hazardous: CSPalette.haze700
        }
    }

    var textColor: Color {
        switch self {
        case .good: CSPalette.leaf700
        case .moderate, .sensitive: CSPalette.chipModerateText
        case .unhealthy, .veryUnhealthy: CSPalette.ember700
        case .hazardous: .white
        }
    }
}

struct AirQualityChip: View {
    let level: AirQualityLevel
    var text: String? = nil     // e.g. "AQI 186 · Unhealthy"

    var body: some View {
        Text(text ?? level.name)
            .font(.system(.subheadline, design: .rounded, weight: .bold))
            .foregroundStyle(level.textColor)
            .padding(.horizontal, 18)
            .frame(minHeight: 40)
            .background(level.background, in: Capsule())
    }
}

/// "Haze is unhealthy near you": a soft ember banner with a warning icon.
struct AlertBanner: View {
    let title: String
    let message: String

    var body: some View {
        HStack(spacing: CSSpace.m) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(.body, weight: .bold))
                .foregroundStyle(Color.csAlertForeground)
                .frame(width: 48, height: 48)
                .background(Color.csAlert, in: Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(.body, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.csAlert)
                Text(message)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(Color.csInk)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, CSSpace.xl)
        .padding(.vertical, CSSpace.l)
        .background(Color.csAlertFill, in: RoundedRectangle(cornerRadius: CSRadius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
