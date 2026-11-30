import Testing
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
@testable import ClearSkies

// Tests for the photo shrinking maths and the city search.

struct ImageProcessorTests {
    @Test func bigPhotosShrinkToSixteenHundredOnTheLongSide() {
        #expect(ImageProcessor.targetSize(for: CGSize(width: 4000, height: 3000)) == CGSize(width: 1600, height: 1200))
        #expect(ImageProcessor.targetSize(for: CGSize(width: 3000, height: 4000)) == CGSize(width: 1200, height: 1600))
    }

    @Test func smallPhotosAreNeverEnlarged() {
        #expect(ImageProcessor.targetSize(for: CGSize(width: 800, height: 600)) == CGSize(width: 800, height: 600))
        #expect(ImageProcessor.targetSize(for: CGSize(width: 1600, height: 900)) == CGSize(width: 1600, height: 900))
    }

    @Test func uploadCopyIsSmallAndHasNoLocation() throws {
        let original = try Self.makeJPEGWithGPS(width: 3200, height: 2400)
        // Sanity check: the test photo really does carry GPS before processing.
        #expect(Self.properties(of: original)[kCGImagePropertyGPSDictionary] != nil)

        let processed = try ImageProcessor.prepareForUpload(original)
        let props = Self.properties(of: processed)
        #expect(props[kCGImagePropertyGPSDictionary] == nil)
        #expect((props[kCGImagePropertyPixelWidth] as? Int) == 1600)
        #expect((props[kCGImagePropertyPixelHeight] as? Int) == 1200)
        #expect(processed.count <= ImageProcessor.maxOutputBytes)
    }

    @Test func notAPhotoIsRejected() {
        #expect(throws: ImageProcessor.Failure.unreadable) {
            try ImageProcessor.prepareForUpload(Data("hello".utf8))
        }
    }

    // MARK: helpers

    static func makeJPEGWithGPS(width: Int, height: Int) throws -> Data {
        let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceRGB(),
                            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        ctx.setFillColor(CGColor(red: 0.6, green: 0.7, blue: 0.9, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let image = ctx.makeImage()!
        let out = NSMutableData()
        let dest = CGImageDestinationCreateWithData(out, UTType.jpeg.identifier as CFString, 1, nil)!
        let gps: [CFString: Any] = [kCGImagePropertyGPSLatitude: 0.51, kCGImagePropertyGPSLongitude: 101.45]
        CGImageDestinationAddImage(dest, image, [kCGImagePropertyGPSDictionary: gps] as CFDictionary)
        CGImageDestinationFinalize(dest)
        return out as Data
    }

    static func properties(of data: Data) -> [CFString: Any] {
        let src = CGImageSourceCreateWithData(data as CFData, nil)!
        return CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] ?? [:]
    }
}

struct CitySearchTests {
    let search = CitySearch(cities: [
        City(name: "Palangka Raya", region: "Central Kalimantan", countryCode: "ID", lat: -2.21, lng: 113.91),
        City(name: "Pekanbaru", region: "Riau", countryCode: "ID", lat: 0.51, lng: 101.45),
        City(name: "Porto Velho", region: "Rondônia", countryCode: "BR", lat: -8.76, lng: -63.9),
        City(name: "Kuching", region: "Sarawak", countryCode: "MY", lat: 1.55, lng: 110.36),
        City(name: "Singapore", region: nil, countryCode: "SG", lat: 1.35, lng: 103.82),
    ])

    @Test func emptyQueryFindsNothing() {
        #expect(search.search("").isEmpty)
        #expect(search.search("   ").isEmpty)
    }

    @Test func startsWithComesFirst() {
        let names = search.search("p").map(\.name)
        #expect(names == ["Palangka Raya", "Pekanbaru", "Porto Velho", "Singapore"])
    }

    @Test func ignoresCaseAndAccents() {
        #expect(search.search("KUCHING").first?.name == "Kuching")
        #expect(search.search("rondonia").first?.name == "Porto Velho")
    }

    @Test func countryNameFindsItsCities() {
        let names = Set(search.search("Indonesia").map(\.name))
        #expect(names == ["Palangka Raya", "Pekanbaru"])
    }

    @Test func bundledFileLoads() {
        let bundled = CitySearch.loadBundled()
        #expect(!bundled.cities.isEmpty)
        #expect(bundled.search("palangka").first?.countryCode == "ID")
    }
}
