import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Makes the Themes globe textures from the Clear Day one by re-colouring it.
// It works out which pixels are land (greenish) and which are sea (bluish), then paints each
// with the theme's colours while keeping the painted texture's light and dark shading.
//
// Run (from the project folder):
//   swiftc -O Tools/make_theme_textures.swift -o /tmp/make_themes && /tmp/make_themes ClearSkies/Assets.xcassets

struct Theme {
    let imageset: String, file: String
    let sea: (Double, Double, Double), land: (Double, Double, Double)
    let veil: (Double, Double, Double), veilAmount: Double     // a soft wash over everything
}

let themes = [
    // Haze: the globe seen through smoke. Warm grey sea, dusty orange land.
    Theme(imageset: "GlobeHaze", file: "globe-haze.jpg",
          sea: (0.73, 0.70, 0.66), land: (0.84, 0.60, 0.38), veil: (0.88, 0.80, 0.70), veilAmount: 0.22),
    // Night: deep navy sea, softly lit blue-green land.
    Theme(imageset: "GlobeNight", file: "globe-night.jpg",
          sea: (0.13, 0.23, 0.46), land: (0.27, 0.50, 0.60), veil: (0.14, 0.20, 0.42), veilAmount: 0.04),
    // Golden Hour: the playful one. Peach sea, buttery land.
    Theme(imageset: "GlobeGoldenHour", file: "globe-golden-hour.jpg",
          sea: (0.96, 0.66, 0.56), land: (0.99, 0.86, 0.55), veil: (1.0, 0.92, 0.80), veilAmount: 0.10),
]

func smoothstep(_ a: Double, _ b: Double, _ x: Double) -> Double {
    let t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t)
}

let args = CommandLine.arguments
guard args.count == 2 else { print("usage: make_themes <Assets.xcassets folder>"); exit(1) }
let assets = URL(fileURLWithPath: args[1])
let source = assets.appendingPathComponent("GlobeClearDay.imageset/globe-clear-day.jpg")
guard let src = CGImageSourceCreateWithURL(source as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(src, 0, nil) else { print("can't read \(source.path)"); exit(1) }

let w = image.width, h = image.height
var pixels = [UInt8](repeating: 0, count: w * h * 4)
let space = CGColorSpaceCreateDeviceRGB()
let info = CGImageAlphaInfo.premultipliedLast.rawValue
pixels.withUnsafeMutableBytes { raw in
    let ctx = CGContext(data: raw.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space, bitmapInfo: info)!
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
}

for theme in themes {
    var out = pixels
    for i in stride(from: 0, to: out.count, by: 4) {
        let r = Double(pixels[i]) / 255, g = Double(pixels[i + 1]) / 255, b = Double(pixels[i + 2]) / 255
        let land = smoothstep(-0.03, 0.05, g - b)                 // green-ish = land
        let lum = 0.299 * r + 0.587 * g + 0.114 * b
        let shade = min(1.25, max(0.7, 0.9 + (lum - 0.66) * 1.1))  // keeps the painted light/dark
        func mix(_ a: Double, _ c: Double, _ t: Double) -> Double { a + (c - a) * t }
        let base = (mix(theme.sea.0, theme.land.0, land), mix(theme.sea.1, theme.land.1, land), mix(theme.sea.2, theme.land.2, land))
        let rr = min(1, mix(base.0 * shade, theme.veil.0, theme.veilAmount))
        let gg = min(1, mix(base.1 * shade, theme.veil.1, theme.veilAmount))
        let bb = min(1, mix(base.2 * shade, theme.veil.2, theme.veilAmount))
        out[i] = UInt8(rr * 255); out[i + 1] = UInt8(gg * 255); out[i + 2] = UInt8(bb * 255)
    }
    let folder = assets.appendingPathComponent("\(theme.imageset).imageset")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let cg: CGImage = out.withUnsafeMutableBytes { raw in
        CGContext(data: raw.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space, bitmapInfo: info)!.makeImage()!
    }
    let dest = CGImageDestinationCreateWithURL(folder.appendingPathComponent(theme.file) as CFURL, UTType.jpeg.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, cg, [kCGImageDestinationLossyCompressionQuality: 0.88] as CFDictionary)
    CGImageDestinationFinalize(dest)
    let contents = """
    {
      "images" : [ { "filename" : "\(theme.file)", "idiom" : "universal" } ],
      "info" : { "author" : "xcode", "version" : 1 }
    }
    """
    try contents.write(to: folder.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
    print("made \(theme.imageset)")
}
