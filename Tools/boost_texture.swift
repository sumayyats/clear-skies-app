// Makes the globe texture a little more saturated and bright, to make up for
// RealityKit's gentle tone mapping, then saves it as JPEG.
import Foundation
import CoreImage
import ImageIO
import UniformTypeIdentifiers
let input = CIImage(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))!
let f = CIFilter(name: "CIColorControls")!
f.setValue(input, forKey: kCIInputImageKey)
f.setValue(1.45, forKey: kCIInputSaturationKey)
f.setValue(0.04, forKey: kCIInputBrightnessKey)
f.setValue(1.06, forKey: kCIInputContrastKey)
let ctx = CIContext()
let cg = ctx.createCGImage(f.outputImage!, from: input.extent)!
let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: CommandLine.arguments[2]) as CFURL, UTType.jpeg.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, cg, [kCGImageDestinationLossyCompressionQuality: 0.82] as CFDictionary)
CGImageDestinationFinalize(dest)
print("ok")
