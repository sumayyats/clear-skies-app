import SwiftUI

// Post your sky, full screen (Figma 06 to 09):
//   1. Photo: camera, or one from your library
//   2. How's your sky? Ten choices
//   3. Your letter, with your city on top (tap it to change it), then "Seal and send"
//   4. Sent for review

struct PostSkyView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppEnvironment.self) private var env
    @Environment(\.globeTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var model = PostSkyModel()
    @State private var sentCount = 0      // drives the success haptic

    var body: some View {
        ZStack {
            SceneBackground()

            switch model.step {
            case .photo: CaptureStepView(model: model) { dismiss() }.transition(sideways)
            case .condition: ConditionStepView(model: model).transition(sideways)
            case .letter: WriteLetterView(model: model, onSend: send).transition(sideways)
            // Fades in, so the only thing that moves is Orangi popping up.
            case .sent: SentView(condition: model.condition ?? .clear) { dismiss() }.transition(.opacity)
            }
        }
        .followsTheme()
        // The camera screen is dark in every theme, so the clock and battery at the top turn white there.
        .preferredColorScheme(model.step == .photo || theme.isDark ? .dark : .light)
        .animation(reduceMotion ? nil : .spring(duration: 0.35), value: model.step)
        .onAppear { if model.city == nil { model.city = env.homeCity.city } }
        .task(id: model.city) { await model.loadWeather() }
        .sensoryFeedback(.success, trigger: sentCount)
        .alert("Something went wrong", isPresented: Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } })
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    /// The next step comes in from the right. With Reduce Motion it fades.
    private var sideways: AnyTransition {
        reduceMotion ? .opacity : .asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal: .move(edge: .leading).combined(with: .opacity))
    }

    private func send() {
        Task {
            if await model.submit(using: env.skies) { sentCount += 1 }
        }
    }
}

#Preview {
    PostSkyView().environment(AppEnvironment.make())
}
