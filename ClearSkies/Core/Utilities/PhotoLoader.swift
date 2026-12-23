import UIKit
import ImageIO

// Loads sky photos and keeps small copies in memory, so the bubbles on the globe stay smooth.
// A bubble is about 60 points wide: decoding a full photo for each one would waste a lot of memory.

enum PhotoLoader {
    /// Photos already loaded. iOS empties this by itself when memory runs low.
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 200
        return cache
    }()

    private static func key(_ url: URL, _ pixels: Int) -> NSString { "\(pixels) \(url.absoluteString)" as NSString }

    /// The photo, if it was loaded before (instant, so bubbles never flicker).
    static func cached(_ url: URL, pixels: Int) -> UIImage? {
        cache.object(forKey: key(url, pixels))
    }

    /// Loads the photo and shrinks it so its long side is `pixels`. Nil when it can't be loaded.
    static func load(_ url: URL, pixels: Int) async -> UIImage? {
        if let ready = cached(url, pixels: pixels) { return ready }
        guard let (data, _) = try? await URLSession.shared.data(from: url) else { return nil }
        // Shrinking is heavy work, so it happens away from the main thread.
        let image = await Task.detached(priority: .utility) { shrink(data, pixels: pixels) }.value
        if let image { cache.setObject(image, forKey: key(url, pixels)) }
        return image
    }

    nonisolated private static func shrink(_ data: Data, pixels: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: pixels,
        ]
        guard let small = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: small)
    }
}
