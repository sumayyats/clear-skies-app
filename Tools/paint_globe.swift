// Paints an equirectangular globe texture (2:1) from Natural Earth land polygons,
// in the Clear Skies palette: soft sky ocean, leaf-green land, a pale shoreline glow,
// icy poles and a little painterly grain.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let geo = CommandLine.arguments[1], out = CommandLine.arguments[2]
let W = 4096, H = 2048
func c(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 255)/255, green: CGFloat((hex >> 8) & 255)/255, blue: CGFloat(hex & 255)/255, alpha: a)
}
let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
// flip so y grows downward like an image
ctx.translateBy(x: 0, y: CGFloat(H)); ctx.scaleBy(x: 1, y: -1)

// Ocean: brighter near the equator, paler toward the poles.
let ocean = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                       colors: [c(0xE4F0F9), c(0xBCDAF0), c(0xB3D4EE), c(0xBCDAF0), c(0xE4F0F9)] as CFArray,
                       locations: [0, 0.3, 0.5, 0.7, 1])!
ctx.drawLinearGradient(ocean, start: .zero, end: CGPoint(x: 0, y: H), options: [])

// Painterly ocean brush marks (seeded so it's the same every time).
var seed: UInt64 = 7
func rnd() -> CGFloat { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((seed >> 33) % 100000) / 100000 }
for _ in 0..<900 {
    let w = 60 + rnd() * 260, h = w * (0.25 + rnd() * 0.3)
    let x = rnd() * CGFloat(W), y = rnd() * CGFloat(H)
    ctx.setFillColor(rnd() > 0.5 ? c(0xFFFFFF, 0.06) : c(0x5A96F2, 0.04))
    ctx.fillEllipse(in: CGRect(x: x, y: y, width: w, height: h))
}

// Land path.
func point(_ lng: Double, _ lat: Double) -> CGPoint {
    CGPoint(x: (lng + 180) / 360 * Double(W), y: (90 - lat) / 180 * Double(H))
}
let data = try! Data(contentsOf: URL(fileURLWithPath: geo))
let json = try! JSONSerialization.jsonObject(with: data) as! [String: Any]
let land = CGMutablePath()
for f in json["features"] as! [[String: Any]] {
    let g = f["geometry"] as! [String: Any]
    var polys: [[[[Double]]]] = []
    if g["type"] as! String == "Polygon" { polys = [g["coordinates"] as! [[[Double]]]] }
    else { polys = g["coordinates"] as! [[[[Double]]]] }
    for poly in polys {
        for ring in poly {
            guard let first = ring.first else { continue }
            land.move(to: point(first[0], first[1]))
            for p in ring.dropFirst() { land.addLine(to: point(p[0], p[1])) }
            land.closeSubpath()
        }
    }
}

// Soft pale shoreline glow in the water.
ctx.addPath(land); ctx.setStrokeColor(c(0xFFFFFF, 0.45)); ctx.setLineWidth(22); ctx.setLineJoin(.round); ctx.strokePath()
ctx.addPath(land); ctx.setStrokeColor(c(0xFFFFFF, 0.35)); ctx.setLineWidth(10); ctx.strokePath()

// Land fill with a gentle north-south tint.
ctx.saveGState()
ctx.addPath(land); ctx.clip(using: .evenOdd)
let landGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                          colors: [c(0xC9E6B8), c(0xA9D693), c(0x9CCF86), c(0xA9D693), c(0xC9E6B8)] as CFArray,
                          locations: [0, 0.3, 0.5, 0.7, 1])!
ctx.drawLinearGradient(landGrad, start: .zero, end: CGPoint(x: 0, y: H), options: [])
// painterly land dabs
for _ in 0..<1400 {
    let w = 30 + rnd() * 140, h = w * (0.4 + rnd() * 0.4)
    ctx.setFillColor(rnd() > 0.5 ? c(0x5DA94F, 0.07) : c(0xFFFFFF, 0.07))
    ctx.fillEllipse(in: CGRect(x: rnd() * CGFloat(W), y: rnd() * CGFloat(H), width: w, height: h))
}
// icy poles
ctx.setFillColor(c(0xF4F8FA, 0.92))
ctx.fill(CGRect(x: 0, y: 0, width: W, height: Int(Double(H) * 14 / 180)))
ctx.fill(CGRect(x: 0, y: Int(Double(H) * (90 + 62) / 180), width: W, height: H))
ctx.restoreGState()

// Coastline.
ctx.addPath(land); ctx.setStrokeColor(c(0x6FAF5F, 0.9)); ctx.setLineWidth(3); ctx.strokePath()

// Fine grain over everything.
for _ in 0..<60000 {
    ctx.setFillColor(rnd() > 0.5 ? c(0xFFFFFF, 0.05) : c(0x2B1A10, 0.03))
    ctx.fill(CGRect(x: rnd() * CGFloat(W), y: rnd() * CGFloat(H), width: 2, height: 2))
}

let img = ctx.makeImage()!
let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: out) as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, img, nil); CGImageDestinationFinalize(dest)
print("ok")
