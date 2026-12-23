import SwiftUI
import PhotosUI

// The first screen of Post your sky (Figma 06), opened straight from the globe.
//
// Before the photo: the live camera, and under it your photo library (left), the shutter (middle)
//   and flip camera (right).
// After the photo: it becomes a polaroid. Take it again, or keep it with the tick.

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
            Color(csHex: 0x1A100A).ignoresSafeArea()      // the dark room: camera first, then your photo
            content
        }
        .environment(\.colorScheme, .dark)
    }

    private var content: some View {
        VStack(spacing: CSSpace.m) {
            topBar
            if let photo = model.previewImage {
                Spacer(minLength: 0)
                PolaroidFrame(border: 14, ratio: 314 / 430, strip: 78, corner: 8,
                              caption: Text(caption).font(.csSubtitle)) {
                    Image(uiImage: photo).resizable().scaledToFill()
                }
                .aspectRatio(342 / 522, contentMode: .fit)       // shrinks as a whole on small phones
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Your sky photo")
                Spacer(minLength: 0)
            } else {
                viewfinder
            }
            ZStack { if hasPhoto { keepOrRetake } else { controls } }
                .frame(maxWidth: .infinity)
                // Beside the buttons, so he never covers the sentence below, however large the text is.
                .overlay(alignment: .bottomTrailing) { if hasPhoto { orangi } }
            Text("Point at the sky. Keep faces and homes out.")
                .font(.csCaption)
                .foregroundStyle(Color(csHex: 0xF4D3C0))
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, CSSpace.xl)
        .padding(.top, CSSpace.xs)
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
                    model.errorMessage = String(localized: "We couldn't open this photo. Please choose another one.")
                }
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: model.photoVersion)
    }

    /// "London · today"
    private var caption: String {
        model.city.map { String(localized: "\($0.name) · today") } ?? String(localized: "Your sky · today")
    }

    // MARK: Top

    private var topBar: some View {
        ZStack {
            Text("Post your sky")
                .font(.csSubtitle)
                .foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.horizontal, 52)       // stays clear of the round button
                .accessibilityAddTraits(.isHeader)
            HStack {
                Spacer()
                SheetRoundButton(icon: .close, label: "Close", action: onClose)
                    .environment(\.colorScheme, .light)
            }
        }
    }

    // MARK: Before the photo

    /// The live camera: a tall rounded window that takes all the room there is.
    private var viewfinder: some View {
        let shape = RoundedRectangle(cornerRadius: 34, style: .continuous)
        return Color.white.opacity(0.08)
            .overlay {
                ZStack {
                    switch camera.status {
                    case .running:
                        if camera.isSimulated {
                            simulatorViewfinder
                        } else {
                            CameraPreview(session: camera.session)
                        }
                    case .starting: ProgressView().tint(.white)
                    case .denied: cameraMessage("Camera access is off. You can still choose a photo.", showSettings: true)
                    case .unavailable: cameraMessage("No camera here. Choose a photo instead.", showSettings: false)
                    }
                    Color.white.opacity(flash ? 0.9 : 0).allowsHitTesting(false)
                }
            }
            .clipShape(shape)
            .overlay(alignment: .topTrailing) {
                if camera.status == .running && camera.hasFlash {
                    Button { camera.flashOn.toggle() } label: {
                        Image(systemName: camera.flashOn ? "bolt.fill" : "bolt.slash.fill")
                    }
                    .buttonStyle(DarkRoundButtonStyle())
                    .padding(12)
                    .accessibilityLabel(camera.flashOn ? "Flash on" : "Flash off")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Camera view")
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

    private var controls: some View {
        HStack(spacing: 55) {
            PhotosPicker(selection: $libraryItem, matching: .images, photoLibrary: .shared()) {
                Image(systemName: "photo.on.rectangle")
            }
            .buttonStyle(DarkRoundButtonStyle(diameter: 56))
            .accessibilityLabel("Choose from your photos")

            Shutter(isBusy: isCapturing) { Task { await shoot() } }
                .disabled(camera.status != .running || isCapturing)

            Button { camera.flip() } label: { CSIcon(.turn, size: 24) }
                .buttonStyle(DarkRoundButtonStyle(diameter: 56))
                .disabled(camera.status != .running)
                .accessibilityLabel("Switch camera")
        }
    }

    // MARK: After the photo

    private var keepOrRetake: some View {
        HStack(spacing: 38) {
            Button {
                libraryItem = nil
                model.clearPhoto()
                Task { await camera.start() }
            } label: {
                CSIcon(.retake, size: 30)
                    .foregroundStyle(.white)
                    .frame(width: 76, height: 76)
                    .background(Color(csHex: 0x3F3631), in: Circle())
            }
            .accessibilityLabel("Retake")

            Button { model.next() } label: {
                CSIcon(.tick, size: 50)
                    .foregroundStyle(Color(csHex: 0xFBF5EE))
                    .frame(width: 86, height: 86)
                    .background(Color(csHex: 0xB9541C), in: Circle())
            }
            .accessibilityLabel("Use this photo")
        }
        .buttonStyle(PressableStyle())
        .frame(maxWidth: .infinity, alignment: .leading)       // Orangi leans in from the right
        .padding(.leading, 22)
    }

    /// Orangi leaning in from the corner to look at your photo. Decoration only.
    private var orangi: some View {
        OrangiView(pose: .hello, mood: .still, height: 270)
            .rotationEffect(.degrees(-26))
            .frame(width: 0, height: 0)            // takes no room: it only overlaps
            .offset(x: 10, y: -52)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .transition(.move(edge: .trailing))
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

/// The big round shutter: white with an orange ring.
private struct Shutter: View {
    var isBusy: Bool
    var action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(.white.opacity(isEnabled ? 1 : 0.35))
                Circle().strokeBorder(Color(csHex: 0xB9541C), lineWidth: 5)
                if isBusy { ProgressView().tint(.black) }
            }
            .frame(width: 86, height: 86)
            .contentShape(Circle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("Take photo")
    }
}

/// Round translucent button for the dark camera screen.
struct DarkRoundButtonStyle: ButtonStyle {
    var diameter: CGFloat = 48
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(.white.opacity(isEnabled ? 1 : 0.4))
            .frame(width: diameter, height: diameter)
            .background(.white.opacity(configuration.isPressed ? 0.3 : 0.16), in: Circle())
            .contentShape(Circle())
    }
}
