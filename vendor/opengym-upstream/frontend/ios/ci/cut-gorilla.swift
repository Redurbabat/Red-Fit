// Cuts the gorilla out of the green brand picture, so Home can let the green rise behind it.
// swift ios/ci/cut-gorilla.swift <master.png> <out.png>
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count == 3, let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: args[1]) as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { fatalError("usage: cut-gorilla.swift in.png out.png") }
let w = image.width, h = image.height, space = CGColorSpace(name: CGColorSpace.sRGB)!
let context = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
let p = context.data!.bindMemory(to: UInt8.self, capacity: w * h * 4)
var alpha = [Float](repeating: 1, count: w * h)
for i in 0..<w * h {
    let r = Float(p[i * 4]), g = Float(p[i * 4 + 1]), b = Float(p[i * 4 + 2])
    // The gorilla is grey, so green above the other channels can only be background.
    alpha[i] = 1 - min(1, max(0, (g - max(r, b) - 14) / 62))
}
for i in 0..<w * h {
    let a = alpha[i], grey = (Float(p[i * 4]) + Float(p[i * 4 + 2])) / 2 * a
    for c in 0..<3 { p[i * 4 + c] = UInt8(max(0, min(255, grey))) }
    p[i * 4 + 3] = UInt8(a * 255)
}
let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: args[2]) as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(out, context.makeImage()!, nil)
guard CGImageDestinationFinalize(out) else { fatalError("write failed") }
