import SwiftUI

// Post your sky, full screen, in three short steps:
//   1. Capture: camera (or library) + swipe how the sky looks
//   2. City: where you are (city level only)
//   3. A little more (optional): note, tags, AQI, then send with the paper plane
// Then Orangi says thank you.

struct PostSkyView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppEnvironment.self) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var model = PostSkyModel()
    @State private var sentCount = 0      // drives the success haptic

    var body: some View {
        ZStack {
            SceneBackground()

            Group {
                switch model.step {
                case .capture:
                    CaptureStepView(model: model) { dismiss() }
                case .city:
                    stepPage { CityStepView(model: model) }
                case .details:
                    stepPage { DetailsStepView(model: model) }
                case .thanks:
                    ThankYouView(haze: model.haze ?? .clear) { dismiss() }
                }
            }
            .transition(reduceMotion ? .opacity : .asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)))
        }
        .animation(reduceMotion ? nil : .spring(duration: 0.35), value: model.step)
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

    // MARK: Steps 2 and 3 share this top bar

    private func stepPage<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0) {
            header
            content()
        }
        // Next / Send float at the bottom so your thumb can reach them. They ride up with the keyboard.
        .overlay(alignment: .bottom) {
            primaryButton
                .padding(.horizontal, CSSpace.m)
                .padding(.bottom, CSSpace.m)
        }
    }

    private var header: some View {
        ZStack {
            Text("Step \(model.stepNumber) of \(PostSkyModel.stepCount)")
                .font(.csCaption)
                .foregroundStyle(Color.csInkMuted)

            HStack(spacing: CSSpace.xs) {
                Button { model.back() } label: { Image(systemName: "chevron.left") }
                    .buttonStyle(CSGlassButtonStyle())
                    .accessibilityLabel("Back")
                Spacer()
            }
        }
        .frame(minHeight: 52)
        .padding(.horizontal, CSSpace.m)
        .padding(.top, CSSpace.m)
        .padding(.bottom, CSSpace.xs)
    }

    @ViewBuilder
    private var primaryButton: some View {
        if model.step == .details {
            Button {
                Task {
                    if await model.submit(using: env.skies) { sentCount += 1 }
                }
            } label: {
                if model.isSubmitting {
                    ProgressView().tint(Color.csPrimaryForeground)
                } else {
                    Image(systemName: "paperplane.fill")
                }
            }
            .buttonStyle(SendButtonStyle())
            .disabled(!model.canGoNext)
            .accessibilityLabel("Send")
            .frame(maxWidth: .infinity, alignment: .trailing)
        } else {
            Button("Next") { model.next() }
                .buttonStyle(CSFloatingButtonStyle())
                .disabled(!model.canGoNext)
                .frame(maxWidth: .infinity)
        }
    }
}

/// Round orange send button with a paper plane.
struct SendButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 24, weight: .bold))
            .foregroundStyle(isEnabled ? Color.csPrimaryForeground : Color.csDisabledText)
            .frame(width: 64, height: 64)
            .background(isEnabled ? (configuration.isPressed ? Color.csPrimaryPressed : Color.csPrimary) : Color.csDisabledBackground,
                        in: Circle())
            .shadow(color: CSPalette.orangi500.opacity(isEnabled ? 0.35 : 0), radius: 10, y: 4)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.94 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

/// Big friendly step title + optional line under it.
struct StepTitle: View {
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey? = nil

    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.csTitle)
                .foregroundStyle(Color.csInk)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(.csBody)
                    .foregroundStyle(Color.csInkMuted)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    PostSkyView().environment(AppEnvironment.make())
}
