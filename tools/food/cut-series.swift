// cut-series.swift <list.txt> <out-dir>: cuts each dish out of the 2 by 2 (4 names), 3 by 3 (9) or single (1) pictures (Vision, on this Mac).
// A line of the list: picture path | the dishes row by row | pixels cut off each side ( - skips a dish)
import AppKit
import CoreImage.CIFilterBuiltins
import Vision
let args = CommandLine.arguments, context = CIContext()
for line in try String(contentsOfFile: args[1], encoding: .utf8).split(separator: "\n") {
    let parts = line.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }, names = parts[1].split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
    guard let source = NSImage(contentsOfFile: parts[0])?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { print("unreadable", parts[0]); continue }
    let side = names.count == 1 ? 1 : names.count == 9 ? 3 : 2, half = source.width / side, inset = parts.count > 2 ? Int(parts[2]) ?? 4 : 4
    for (n, name) in names.enumerated() where name != "-" {
        let tile = source.cropping(to: CGRect(x: n % side * half + inset, y: n / side * half + inset, width: half - 2 * inset, height: half - 2 * inset))!
        let handler = VNImageRequestHandler(cgImage: tile), request = VNGenerateForegroundInstanceMaskRequest()
        try handler.perform([request])
        guard let mask = request.results?.first, !mask.allInstances.isEmpty else { print("no subject", name); continue }
        // A pixel off the edge: no backdrop stays, the thin gold rim does.
        let shrink = CIFilter.morphologyMinimum(); shrink.inputImage = CIImage(cvPixelBuffer: try mask.generateScaledMaskForImage(forInstances: mask.allInstances, from: handler)); shrink.radius = 1
        let soft = CIFilter.gaussianBlur(); soft.inputImage = shrink.outputImage; soft.radius = 0.8
        let blend = CIFilter.blendWithMask(); blend.inputImage = CIImage(cgImage: tile); blend.maskImage = soft.outputImage; blend.backgroundImage = CIImage.empty()
        let whole = context.createCGImage(blend.outputImage!, from: CGRect(x: 0, y: 0, width: tile.width, height: tile.height))!
        let box = VNImageRectForNormalizedRect(CGRect(x: 0, y: 0, width: 1, height: 1), whole.width, whole.height)
        var low = CGPoint(x: box.maxX, y: box.maxY), high = CGPoint.zero
        let bitmap = NSBitmapImageRep(cgImage: whole)
        for y in stride(from: 0, to: whole.height, by: 2) { for x in stride(from: 0, to: whole.width, by: 2) where (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.1 {
            low.x = min(low.x, Double(x)); low.y = min(low.y, Double(y)); high.x = max(high.x, Double(x)); high.y = max(high.y, Double(y)) } }
        let cut = whole.cropping(to: CGRect(x: low.x, y: low.y, width: high.x - low.x + 2, height: high.y - low.y + 2))!
        try NSBitmapImageRep(cgImage: cut).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[2] + "/" + name + ".png"))
        print(name, cut.width, cut.height, mask.allInstances.count)
    }
}
