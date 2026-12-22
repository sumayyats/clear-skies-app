import SwiftUI

// Report a letter or a story (Figma 16b): pick a reason, send it, then a thank-you from Orangi (16c)
// where you can also block the person.

struct ReportSheet: View {
    let sky: Sky
    /// Called when "Also block this person" was tapped.
    var onBlock: () -> Void

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss
    @State private var reason: ReportReason?
    @State private var sending = false
    @State private var sent = false
    @State private var problem: String?
    @State private var height = PresentationDetent.height(470)

    var body: some View {
        ScrollView {
            if sent { thanks } else { question }
        }
        .scrollBounceBehavior(.basedOnSize)
        .background { if sent { SceneBackground() } }
        .presentationDetents([.height(470), .large], selection: $height)
        .presentationCornerRadius(32)
        .presentationBackground(Color.csSurface)
        .sensoryFeedback(.success, trigger: sent)
        .pageFollowsTheme()
    }

    private var question: some View {
        VStack(alignment: .leading, spacing: CSSpace.s) {
            Text("Report this post")
                .font(.csSubtitle)
                .foregroundStyle(Color.csInk)
                .accessibilityAddTraits(.isHeader)
            ForEach(ReportReason.allCases) { choice in
                Button { reason = choice } label: { row(choice) }
                    .buttonStyle(PressableStyle())
                    .accessibilityAddTraits(reason == choice ? .isSelected : [])
            }
            if let problem {
                Text(problem).font(.csCaption).foregroundStyle(Color.csAlert)
            }
            Button("Send report") { Task { await send() } }
                .buttonStyle(CSButtonStyle(kind: .primary, fullWidth: true))
                .disabled(reason == nil || sending)
        }
        .padding(CSSpace.l)
        .padding(.top, CSSpace.xs)
    }

    private func row(_ choice: ReportReason) -> some View {
        HStack {
            Text(LocalizedStringKey(choice.title))
                .font(.csSubtitle)
                .foregroundStyle(Color.csInk)
                .multilineTextAlignment(.leading)
            Spacer(minLength: CSSpace.s)
            Image(systemName: reason == choice ? "largecircle.fill.circle" : "circle")
                .foregroundStyle(Color.csPrimary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, CSSpace.m)
        .frame(minHeight: 60)
        .background(Color.csBackground, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var thanks: some View {
        VStack(spacing: CSSpace.s) {
            OrangiView(pose: .hello, mood: .still, height: 210)
            Text("Report sent")
                .font(.csTitle).csTightHeading()
                .foregroundStyle(Color.csInk)
                .accessibilityAddTraits(.isHeader)
            Text("Thank you. We will review this post.")
                .font(.csBody)
                .foregroundStyle(Color.csInkMuted)
                .multilineTextAlignment(.center)
            Button("Done") { dismiss() }
                .buttonStyle(CSButtonStyle(kind: .primary, fullWidth: true))
            Button {
                onBlock()
                dismiss()
            } label: {
                Text("Also block this person")
                    .font(.csButton)
                    .foregroundStyle(Color.csInk)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Color.csBackground, in: Capsule())
            }
            .buttonStyle(PressableStyle())
        }
        .padding(CSSpace.m)
        .padding(.top, 110)
    }

    private func send() async {
        guard let reason else { return }
        sending = true
        problem = nil
        do {
            try await env.skies.report(skyID: sky.id, reason: reason.title)
            sent = true
            height = .large
        } catch {
            problem = Problem.sentence(for: error)
        }
        sending = false
    }
}
