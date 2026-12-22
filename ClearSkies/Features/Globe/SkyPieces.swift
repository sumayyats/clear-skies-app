import SwiftUI

// Small pieces shared by the story viewer and the place sheet.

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
            .foregroundStyle(Color.csOnSecondaryFill)
            .padding(.horizontal, 8)
            .frame(minHeight: 20)
            .background(Color.csSecondaryFill, in: Capsule())
    }
}
