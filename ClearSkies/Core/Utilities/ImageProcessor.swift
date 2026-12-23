import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Gets a photo ready to upload, entirely on the phone:
//  1. Refuse files that are absurdly big (over 50 MB).
//  2. Shrink so the long side is at most 1600 px (never enlarges).
//  3. Re-encode as a fresh JPEG with NO metadata, which removes EXIF and GPS location.
//  4. Make sure the result fits the 1.5 MB server limit (lowers quality step by step if needed).
// The functions are "pure" (same input, same output), which makes them easy to test.

enum ImageProcessor {
    static let maxLongSide: CGFloat = 1600
    static let maxInputBytes = 50 * 1024 * 1024
    static let maxOutputBytes = 1_500_000

    enum Failure: LocalizedError, Equatable {
        case tooLarge, unreadable, encodeFailed

        var errorDescription: String? {
            switch self {
            case .tooLarge: "This photo is too big. Please choose another one."
            case .unreadable: "We couldn't open this photo. Please choose another one."
            case .encodeFailed: "Something went wrong preparing the photo. Please try again."
            }
        }
    }

    /// The size a photo will be after shrinking. Keeps the shape; never makes it bigger.
    static func targetSize(for size: CGSize, maxLongSide: CGFloat = maxLongSide) -> CGSize {
        let long = max(size.width, size.height)
        guard long > maxLongSide, long > 0 else { return size }
        let scale = maxLongSide / long
        return CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
    }

    /// Full pipeline: original photo data in, small metadata-free JPEG out.
    static func prepareForUpload(_ data: Data) throws -> Data {
        guard data.count <= maxInputBytes else { throw Failure.tooLarge }
        let image = try shrink(data, longSide: Int(maxLongSide))
        for quality in [0.82, 0.7, 0.55, 0.4] {
            let jpeg = try encodeJPEG(image, quality: quality)
            if jpeg.count <= maxOutputBytes { return jpeg }
        }
        throw Failure.tooLarge
    }

    /// The small copy for bubbles and lists: 400 px on the long side, usually about 30 KB.
    static func thumbnail(_ data: Data) throws -> Data {
        try encodeJPEG(shrink(data, longSide: 400), quality: 0.7)
    }

    private static func shrink(_ data: Data, longSide: Int) throws -> CGImage {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { throw Failure.unreadable }

        // ImageIO makes the shrunk copy directly and also turns it the right way up.
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: longSide,
            kCGImageSourceShouldCacheImmediately: true,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw Failure.unreadable
        }
        return image
    }

    /// Writes a brand-new JPEG. We pass no metadata, so none is written.
    static func encodeJPEG(_ image: CGImage, quality: Double) throws -> Data {
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else {
            throw Failure.encodeFailed
        }
        CGImageDestinationAddImage(destination, image,
                                   [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw Failure.encodeFailed }
        return output as Data
    }
}
