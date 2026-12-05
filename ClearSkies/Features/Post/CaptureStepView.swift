import SwiftUI
import PhotosUI

// The first screen of Post your sky, opened straight from the globe.
//
// Before the photo: the live camera sits inside a polaroid on the soft sky background.
//   Under it: your photo library (left), a big orange "sun" shutter (middle), flip camera (right).
// After the photo: the polaroid shows your shot, the "Sky!" sticker pops, and the four sky
//   tags (Clear, Hazy, Heavy haze, Red sky) appear underneath to swipe through.
//   Then Retake or Next.

struct CaptureStepView: View {
    @Bindable var model: PostSkyModel
    var onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var camera = CameraService()
    @State private var libraryItem: PhotosPickerItem?
    @State private var flash = false
    @State private var isCapturing = false

    private var hasPhoto: Bool { model.previewImage != nil }

    var body: some View {
        ZStack {
            // Dark screen for the whole capture step: live camera, then your photo.
            Color.black.ignoresSafeArea()
            content
        }
        .environment(\.colorScheme, .dark)
    }

    private var content: some View {
        VStack(spacing: CSSpace.m) {
            topBar
            Spacer(minLength: 0)
            polaroid
            if hasPhoto {
                VStack(spacing: 6) {
                    HazeDots(selection: model.haze)
                    Text("Swipe the photo to change the sky tag")
                        .font(.csCaption)
                        .foregroundStyle(Color.csInkMuted)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                controls
            }
            Spacer(minLength: 0)
            bottomRow
        }
        .padding(.horizontal, CSSpace.m)
        .padding(.top, CSSpace.s)
        .padding(.bottom, CSSpace.m)
        .animation(reduceMotion ? nil : .spring(duration: 0.4), value: hasPhoto)
        .task { if !hasPhoto { await camera.start() } }
        .onDisappear { camera.stop() }
        .onChange(of: libraryItem) {
            guard let item = libraryItem else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    model.usePhoto(data)
                    camera.stop()
                } else {
                    model.errorMessage = "We couldn't open this photo. Please choose another one."
                }
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: model.photoVersion)
    }

    // MARK: Top

    private var topBar: some View {
        ZStack {
            Text(hasPhoto ? "How does the sky look?" : "Show us your sky")
                .font(.csSubtitle)
                .foregroundStyle(Color.csInk)
                .accessibilityAddTraits(.isHeader)
            HStack {
                Button(action: onClose) { Image(systemName: "xmark") }
                    .buttonStyle(CSGlassButtonStyle())
                    .accessibilityLabel("Close")
                Spacer()
            }
        }
        .padding(.top, CSSpace.s)
    }

    // MARK: Polaroid (live camera or your photo)

    @ViewBuilder
    private var polaroid: some View {
        viewfinder
    }

    /// The live camera: a big 3:4 rounded window on the dark screen.
    private var viewfinder: some View {
        RoundedRectangle(cornerRadius: 32, style: .continuous)
            .fill(Color.white.opacity(0.08))
            .aspectRatio(3 / 4, contentMode: .fit)
            .overlay {
                ZStack {
                    if let image = model.previewImage {
                        Image(uiImage: image).resizable().scaledToFill()
                            .hazeTagOverlay($model.haze)   // swipe the photo to change the sky tag
                    } else {
                    switch camera.status {
                    case .running:
                        if camera.isSimulated {
                            simulatorViewfinder
                        } else {
                            CameraPreview(session: camera.session)
                        }
                    case .starting: ProgressView().tint(.white)
                    case .denied: cameraMessage("Camera access is off.", showSettings: true)
                    case .unavailable: cameraMessage("No camera here. Choose a photo instead.", showSettings: false)
                    }
                    }
                    Color.white.opacity(flash ? 0.9 : 0).allowsHitTesting(false)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
            .overlay(alignment: .topTrailing) {
                if !hasPhoto && camera.status == .running && camera.hasFlash {
                    Button { camera.flashOn.toggle() } label: {
                        Image(systemName: camera.flashOn ? "bolt.fill" : "bolt.slash.fill")
                    }
                    .buttonStyle(DarkRoundButtonStyle())
                    .padding(12)
                    .accessibilityLabel(camera.flashOn ? "Flash on" : "Flash off")
                }
            }
            .overlay(alignment: .topLeading) {
                SkySticker(trigger: model.photoVersion).offset(x: 8, y: 8)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(hasPhoto ? "Your sky photo" : "Camera view")
    }

    /// Stand-in viewfinder for the Simulator (it has no camera).
    private var simulatorViewfinder: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.55, green: 0.70, blue: 0.85),
                                    Color(red: 0.80, green: 0.80, blue: 0.82),
                                    Color(red: 0.98, green: 0.72, blue: 0.45)],
                           startPoint: .top, endPoint: .bottom)
            Text("Simulator camera\nTap the shutter for a sample sky")
                .font(.csCaption)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
        }
    }

    private func cameraMessage(_ text: LocalizedStringKey, showSettings: Bool) -> some View {
        VStack(spacing: CSSpace.s) {
            Image(systemName: "camera.fill").font(.largeTitle)
            Text(text).font(.csBody).multilineTextAlignment(.center)
            if showSettings, let url = URL(string: UIApplication.openSettingsURLString) {
                Link("Open Settings", destination: url)
                    .font(.system(.body, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.csPrimary)
            }
        }
        .foregroundStyle(.white)
        .padding(CSSpace.l)
    }

    // MARK: Before the photo: library, shutter, flip

    private var controls: some View {
        HStack(spacing: CSSpace.xl) {
            PhotosPicker(selection: $libraryItem, matching: .images, photoLibrary: .shared()) {
                Image(systemName: "photo.on.rectangle")
            }
            .buttonStyle(DarkRoundButtonStyle())
            .accessibilityLabel("Choose from your photos")

            SunShutter(isBusy: isCapturing) { Task { await shoot() } }
                .disabled(camera.status != .running || isCapturing)

            Button { camera.flip() } label: { Image(systemName: "arrow.triangle.2.circlepath") }
                .buttonStyle(DarkRoundButtonStyle())
                .disabled(camera.status != .running)
                .accessibilityLabel("Switch camera")
        }
    }

    // MARK: Bottom

    @ViewBuilder
    private var bottomRow: some View {
        if hasPhoto {
            HStack(spacing: CSSpace.s) {
                Button {
                    libraryItem = nil
                    model.clearPhoto()
                    Task { await camera.start() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(CSIconButtonStyle(outlined: true))
                .accessibilityLabel("Retake")

                Button("Next") { model.next() }
                    .buttonStyle(CSButtonStyle(kind: .primary, fullWidth: true))
                    .disabled(!model.canGoNext)
            }
        } else {
            Label("Be kind. No faces or personal info.", systemImage: "hand.raised.fill")
                .font(.csCaption)
                .foregroundStyle(Color.csInkMuted)
        }
    }

    // MARK: Taking the photo

    private func shoot() async {
        isCapturing = true
        defer { isCapturing = false }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.08)) { flash = true }
        do {
            let data = try await camera.capture()
            model.usePhoto(data)
            camera.stop()
        } catch {
            // Leave the camera running; the person can simply try again.
        }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.35)) { flash = false }
    }
}

/// The big round shutter: white button inside a white ring.
struct SunShutter: View {
    var isBusy: Bool
    var action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().strokeBorder(.white, lineWidth: 4)
                Circle().fill(.white.opacity(isEnabled ? 1 : 0.35)).padding(8)
                if isBusy { ProgressView().tint(.black) }
            }
            .frame(width: 80, height: 80)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("Take photo")
    }
}

/// Round translucent button for the dark camera screen.
struct DarkRoundButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(.white.opacity(isEnabled ? 1 : 0.4))
            .frame(width: 48, height: 48)
            .background(.white.opacity(configuration.isPressed ? 0.3 : 0.16), in: Circle())
            .contentShape(Circle())
    }
}

/// Shrinks a little while pressed.
struct PressableStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.92 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}
