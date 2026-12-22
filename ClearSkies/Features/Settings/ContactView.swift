import SwiftUI

// Contact us (Figma 17d). Until there is a real support email in AppConfig, it shows a placeholder
// and the button stays off, so nobody writes to an address that doesn't exist.

struct ContactView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        CardPage(title: "Contact us") {
            CardRow(picture: .line(.envelope), title: Text("Email us"),
                    detail: AppConfig.supportEmail.map { Text(verbatim: $0) } ?? Text("PLACEHOLDER: support email"),
                    ending: .none)
            Text("Report a problem or say hello.")
                .font(.csBody)
                .foregroundStyle(Color.csInkMuted)
            Button("Open Mail") {
                if let email = AppConfig.supportEmail, let url = URL(string: "mailto:\(email)") { openURL(url) }
            }
            .buttonStyle(CSButtonStyle(kind: .primary, fullWidth: true))
            .disabled(AppConfig.supportEmail == nil)
        }
    }
}
