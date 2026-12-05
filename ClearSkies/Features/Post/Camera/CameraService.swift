@preconcurrency import AVFoundation
import SwiftUI
import UIKit

// Talks to the phone's camera using AVFoundation (Apple's camera framework).
//  - `start()` asks for permission the first time, then turns the camera on.
//  - `capture()` takes one photo and gives back its data.
//  - `flip()` switches between back and front camera; `flashOn` turns the flash on.
// The camera runs on its own background queue so the screen never stutters.

@Observable
final class CameraService: NSObject {
    enum Status { case starting, running, denied, unavailable }

    var status: Status = .starting
    var flashOn = false
    private(set) var hasFlash = false
    /// True only in the iOS Simulator, which has no camera. We show a sample sky instead.
    private(set) var isSimulated = false
    private(set) var position: AVCaptureDevice.Position = .back

    // AVFoundation objects are used from the background camera queue.
    nonisolated(unsafe) let session = AVCaptureSession()
    nonisolated(unsafe) private let photoOutput = AVCapturePhotoOutput()
    private var input: AVCaptureDeviceInput?
    private let queue = DispatchQueue(label: "clearskies.camera")
    private var pending: CheckedContinuation<Data, Error>?

    func start() async {
        #if targetEnvironment(simulator)
        // The Simulator usually has no camera. Pretend we have one so the shutter works.
        // (If your Xcode shares the Mac camera with the Simulator, the real path below is used.)
        if AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) == nil {
            isSimulated = true
            status = .running
            return
        }
        #endif
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: break
        case .notDetermined:
            guard await AVCaptureDevice.requestAccess(for: .video) else { status = .denied; return }
        default:
            status = .denied
            return
        }

        if input == nil {
            guard useCamera(at: .back) else {
                #if targetEnvironment(simulator)
                isSimulated = true      // the Simulator has no usable camera: use the sample sky
                status = .running
                return
                #else
                status = .unavailable
                return
                #endif
            }
            session.beginConfiguration()
            session.sessionPreset = .photo
            if session.canAddOutput(photoOutput) { session.addOutput(photoOutput) }
            session.commitConfiguration()
        }

        let session = self.session
        queue.async { if !session.isRunning { session.startRunning() } }
        status = .running
    }

    func stop() {
        let session = self.session
        queue.async { if session.isRunning { session.stopRunning() } }
    }

    /// Switch between the back and the front camera.
    func flip() {
        guard !isSimulated else { return }
        _ = useCamera(at: position == .back ? .front : .back)
    }

    /// Plugs in the camera at the given side. Returns false if there is none.
    @discardableResult
    private func useCamera(at side: AVCaptureDevice.Position) -> Bool {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: side),
              let newInput = try? AVCaptureDeviceInput(device: device) else { return false }
        session.beginConfiguration()
        if let input { session.removeInput(input) }
        if session.canAddInput(newInput) {
            session.addInput(newInput)
            input = newInput
            position = side
            hasFlash = device.hasFlash
        } else if let input {
            session.addInput(input)   // put the old one back
        }
        session.commitConfiguration()
        return input === newInput
    }

    /// Takes a photo. Waits until the camera hands the picture back.
    func capture() async throws -> Data {
        if isSimulated, let data = Self.sampleSkyPhoto() { return data }
        let settings = AVCapturePhotoSettings()
        if flashOn && photoOutput.supportedFlashModes.contains(.on) { settings.flashMode = .on }
        return try await withCheckedThrowingContinuation { continuation in
            pending = continuation
            let output = photoOutput
            queue.async { output.capturePhoto(with: settings, delegate: self) }
        }
    }

    /// A pretend sky photo for the Simulator: a soft hazy gradient with a sun.
    static func sampleSkyPhoto() -> Data? {
        let size = CGSize(width: 1200, height: 1600)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let colors = [UIColor(red: 0.98, green: 0.72, blue: 0.45, alpha: 1).cgColor,
                          UIColor(red: 0.80, green: 0.80, blue: 0.82, alpha: 1).cgColor,
                          UIColor(red: 0.55, green: 0.70, blue: 0.85, alpha: 1).cgColor]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                         colors: colors as CFArray, locations: [0, 0.5, 1]) {
                ctx.cgContext.drawLinearGradient(gradient, start: CGPoint(x: 0, y: size.height),
                                                 end: .zero, options: [])
            }
            UIColor.white.withAlphaComponent(0.7).setFill()
            ctx.cgContext.fillEllipse(in: CGRect(x: 780, y: 360, width: 200, height: 200))
        }
        return image.jpegData(compressionQuality: 0.9)
    }

    fileprivate func finish(_ result: Result<Data, Error>) {
        pending?.resume(with: result)
        pending = nil
    }
}

extension CameraService: AVCapturePhotoCaptureDelegate {
    // Called by the camera on its own thread; we hop back to the main thread to finish.
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput,
                                 didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let result: Result<Data, Error>
        if let data = photo.fileDataRepresentation() {
            result = .success(data)
        } else {
            result = .failure(error ?? ImageProcessor.Failure.unreadable)
        }
        Task { @MainActor in self.finish(result) }
    }
}

/// The live camera picture, as a SwiftUI view.
struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}
