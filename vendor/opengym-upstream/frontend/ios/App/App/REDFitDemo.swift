import AVFoundation
import CoreImage
import Metal
import QuartzCore
#if canImport(UIKit)
import SwiftUI
import UIKit
#endif

// The built-in exercise clips are 180 px and hold two to nine real poses with a slow baked cross-fade
// between them. This file shows those poses larger and sharper, and changes between them quickly, so
// no half-transparent limbs stay on screen. It runs on the device's GPU while the clip is visible; the
// files stay as they are, nothing is written to disk and no machine learning is involved (media
// licence). Computing the movement between two poses was tried and dropped: it bent heads and bars.

/// One clip, ready to draw: the enlarged poses and the order they are shown in.
final class RFDemoClip: @unchecked Sendable {
    let poses: [MTLTexture]
    let order: [Int]
    static let hold = 1.0, change = 0.2
    init(poses: [MTLTexture], order: [Int]) { self.poses = poses; self.order = order }
    var moves: Bool { order.count > 1 }
    var duration: Double { Double(order.count) * (Self.hold + Self.change) }

    /// The pose at a time of the loop and how far the change to the next one has gone, 0 to 1, eased.
    func position(at time: Double) -> (step: Int, progress: Float) {
        guard moves else { return (0, 0) }
        let length = Self.hold + Self.change, rest = time.truncatingRemainder(dividingBy: duration)
        let step = min(Int(rest / length), order.count - 1)
        let x = max(0, rest - Double(step) * length - Self.hold) / Self.change
        return (step, Float(min(1, x * x * (3 - 2 * x))))
    }
}

final class RFDemoEngine: @unchecked Sendable {
    static let shared = RFDemoEngine()
    let device: MTLDevice
    let queue: MTLCommandQueue
    private let library: MTLLibrary
    private let kernels: [String: MTLComputePipelineState]
    private let context: CIContext
    private let cache = NSCache<NSString, RFDemoClip>()
    private let lock = NSLock()
    private var drawing: [MTLPixelFormat: MTLRenderPipelineState] = [:]

    private init?() {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else { return nil }
        let library: MTLLibrary
        do { library = try device.makeLibrary(source: Self.source, options: nil) } catch {
            // Without it the plain player takes over, which would go unnoticed.
            assertionFailure("RFDemoEngine: \(error)")
            return nil
        }
        var kernels: [String: MTLComputePipelineState] = [:]
        for name in ["comb", "edges", "tighten"] {
            guard let f = library.makeFunction(name: name), let p = try? device.makeComputePipelineState(function: f) else { return nil }
            kernels[name] = p
        }
        self.device = device; self.queue = queue; self.library = library; self.kernels = kernels
        context = CIContext(mtlCommandQueue: queue, options: [.workingColorSpace: NSNull(), .cacheIntermediates: false])
        cache.countLimit = 6
    }

    func pipeline(_ format: MTLPixelFormat) -> MTLRenderPipelineState? {
        lock.lock(); defer { lock.unlock() }
        if let ready = drawing[format] { return ready }
        let d = MTLRenderPipelineDescriptor()
        d.vertexFunction = library.makeFunction(name: "corner"); d.fragmentFunction = library.makeFunction(name: "between")
        d.colorAttachments[0].pixelFormat = format
        let made = try? device.makeRenderPipelineState(descriptor: d)
        drawing[format] = made
        return made
    }

    // MARK: Loading

    func clip(_ url: URL) async -> RFDemoClip? {
        if let ready = cache.object(forKey: url.path as NSString) { return ready }
        guard let frames = await Self.frames(url), !frames.isEmpty else { return nil }
        // Six frames per change: a pose, then five of its baked fade.
        let picked = frames.count % 6 == 0 ? stride(from: 0, to: frames.count, by: 6).map { frames[$0] } : [frames[0]]
        var small: [MTLTexture] = [], order: [Int] = [], bytes: [[UInt8]] = []
        for frame in picked {
            let raw = Self.bytes(frame)
            if let same = bytes.firstIndex(where: { Self.alike($0, raw) }) {
                if order.last != same { order.append(same) }
                continue
            }
            guard let texture = upload(frame) else { return nil }
            order.append(small.count); small.append(texture); bytes.append(raw)
        }
        if order.count > 1, order.first == order.last { order.removeLast() }
        let poses = small.compactMap { sharpened($0) }
        guard poses.count == small.count else { return nil }
        let clip = RFDemoClip(poses: poses, order: order)
        cache.setObject(clip, forKey: url.path as NSString)
        return clip
    }

    private static func frames(_ url: URL) async -> [CVPixelBuffer]? {
        let asset = AVURLAsset(url: url)
        guard let track = try? await asset.loadTracks(withMediaType: .video).first, let reader = try? AVAssetReader(asset: asset) else { return nil }
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
        guard reader.canAdd(output) else { return nil }
        reader.add(output)
        guard reader.startReading() else { return nil }
        var out: [CVPixelBuffer] = []
        while out.count < 120, let sample = output.copyNextSampleBuffer() { if let b = CMSampleBufferGetImageBuffer(sample) { out.append(b) } }
        return out
    }
    private static func bytes(_ b: CVPixelBuffer) -> [UInt8] {
        CVPixelBufferLockBaseAddress(b, .readOnly); defer { CVPixelBufferUnlockBaseAddress(b, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(b) else { return [] }
        return Array(UnsafeRawBufferPointer(start: base, count: CVPixelBufferGetBytesPerRow(b) * CVPixelBufferGetHeight(b)))
    }
    private static func alike(_ a: [UInt8], _ b: [UInt8]) -> Bool {
        guard a.count == b.count, !a.isEmpty else { return false }
        var sum = 0, n = 0
        for i in stride(from: 1, to: a.count, by: 20) { sum += abs(Int(a[i]) - Int(b[i])); n += 1 }
        return Double(sum) / Double(n) < 0.35
    }

    // MARK: Textures

    private func texture(_ w: Int, _ h: Int, _ format: MTLPixelFormat, shared: Bool = false) -> MTLTexture? {
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: w, height: h, mipmapped: false)
        d.usage = [.shaderRead, .shaderWrite, .renderTarget]; d.storageMode = shared ? .shared : .private
        return device.makeTexture(descriptor: d)
    }
    private func upload(_ b: CVPixelBuffer) -> MTLTexture? {
        let w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b)
        guard let t = texture(w, h, .bgra8Unorm, shared: true) else { return nil }
        CVPixelBufferLockBaseAddress(b, .readOnly); defer { CVPixelBufferUnlockBaseAddress(b, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(b) else { return nil }
        t.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: base, bytesPerRow: CVPixelBufferGetBytesPerRow(b))
        return t
    }
    private func run(_ name: String, _ cb: MTLCommandBuffer, _ textures: [MTLTexture]) {
        guard let e = cb.makeComputeCommandEncoder(), let p = kernels[name], let out = textures.last else { return }
        e.setComputePipelineState(p)
        for (i, t) in textures.enumerated() { e.setTexture(t, index: i) }
        let w = p.threadExecutionWidth
        e.dispatchThreads(MTLSize(width: out.width, height: out.height, depth: 1), threadsPerThreadgroup: MTLSize(width: w, height: max(1, p.maxTotalThreadsPerThreadgroup / w), depth: 1))
        e.endEncoding()
    }

    // MARK: Sharper

    /// Four times larger with a clean filter, then the soft outlines are pulled together. That gives
    /// crisp lines without the bright and dark rims of ordinary sharpening.
    private func sharpened(_ small: MTLTexture) -> MTLTexture? {
        let scale = 4, w = small.width * scale, h = small.height * scale
        guard let image = CIImage(mtlTexture: small, options: [.colorSpace: NSNull()]), let cb = queue.makeCommandBuffer(),
              let large = texture(w, h, .bgra8Unorm), let combed = texture(w, h, .bgra8Unorm), let edge = texture(w, h, .r16Float), let out = texture(w, h, .bgra8Unorm) else { return nil }
        let grown = image.clampedToExtent().applyingFilter("CILanczosScaleTransform", parameters: [kCIInputScaleKey: scale, kCIInputAspectRatioKey: 1])
        context.render(grown, to: large, commandBuffer: cb, bounds: CGRect(x: 0, y: 0, width: w, height: h), colorSpace: CGColorSpaceCreateDeviceRGB())
        run("comb", cb, [large, combed])
        run("edges", cb, [combed, edge])
        run("tighten", cb, [combed, edge, out])
        cb.commit(); cb.waitUntilCompleted()
        return cb.status == .completed ? out : nil
    }

    /// The same enlargement for a still picture, so a card does not change when its clip starts.
    func sharpened(_ image: CGImage) -> CGImage? {
        guard image.width <= 256, image.height <= 256, let small = texture(image.width, image.height, .bgra8Unorm, shared: true) else { return nil }
        let row = image.width * 4
        var data = [UInt8](repeating: 255, count: row * image.height)
        let info = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
        guard let c = CGContext(data: &data, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: row, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: info) else { return nil }
        c.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        small.replace(region: MTLRegionMake2D(0, 0, image.width, image.height), mipmapLevel: 0, withBytes: data, bytesPerRow: row)
        guard let large = sharpened(small), let copy = texture(large.width, large.height, .bgra8Unorm, shared: true),
              let cb = queue.makeCommandBuffer(), let blit = cb.makeBlitCommandEncoder() else { return nil }
        blit.copy(from: large, to: copy); blit.endEncoding(); cb.commit(); cb.waitUntilCompleted()
        let wide = large.width * 4
        var out = [UInt8](repeating: 0, count: wide * large.height)
        copy.getBytes(&out, bytesPerRow: wide, from: MTLRegionMake2D(0, 0, large.width, large.height), mipmapLevel: 0)
        return CGContext(data: &out, width: large.width, height: large.height, bitsPerComponent: 8, bytesPerRow: wide, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: info)?.makeImage()
    }

    // MARK: Drawing

    func draw(_ clip: RFDemoClip, step index: Int, progress: Float, in cb: MTLCommandBuffer, pass: MTLRenderPassDescriptor, format: MTLPixelFormat) {
        guard let state = pipeline(format), let e = cb.makeRenderCommandEncoder(descriptor: pass) else { return }
        defer { e.endEncoding() }
        guard clip.order.indices.contains(index) else { return }
        e.setRenderPipelineState(state)
        e.setFragmentTexture(clip.poses[clip.order[index]], index: 0)
        e.setFragmentTexture(clip.poses[clip.order[(index + 1) % clip.order.count]], index: 1)
        e.setFragmentBytes([progress], length: 4, index: 0)
        e.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
    }

    static let source = """
    #include <metal_stdlib>
    using namespace metal;
    typedef texture2d<float, access::sample> Smooth;
    typedef texture2d<float, access::write> Out;
    constexpr sampler soft(coord::pixel, address::clamp_to_edge, filter::linear);
    constexpr sampler unit(coord::normalized, address::clamp_to_edge, filter::linear);
    // Smooths along an outline, never across it: takes the stair steps out of slanted lines.
    kernel void comb(Smooth a [[texture(0)]], Out o [[texture(1)]], uint2 p [[thread_position_in_grid]]) {
        float2 at = float2(p) + 0.5; float xx = 0, yy = 0, xy = 0;
        for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
            float2 c = at + float2(i, j) * 2; float k = exp(-float(i * i + j * j) / 5);
            float gx = a.sample(soft, c + float2(2, 0)).g - a.sample(soft, c - float2(2, 0)).g, gy = a.sample(soft, c + float2(0, 2)).g - a.sample(soft, c - float2(0, 2)).g;
            xx += k * gx * gx; yy += k * gy * gy; xy += k * gx * gy;
        }
        float d = sqrt((xx - yy) * (xx - yy) + 4 * xy * xy), clear = d / (xx + yy + 0.002);
        if (xx + yy < 0.0005) { o.write(a.sample(soft, at), p); return; } // flat: no direction to follow
        float angle = 0.5 * atan2(2 * xy, xx - yy); float2 along = float2(-sin(angle), cos(angle));
        float reach = 2.4 * smoothstep(0.35, 0.85, clear); float4 sum = a.sample(soft, at); float weight = 1;
        for (int i = 1; i <= 4; i++) { float k = exp(-float(i * i) / 8); float2 s = along * reach * float(i) / 4; sum += k * (a.sample(soft, at + s) + a.sample(soft, at - s)); weight += 2 * k; }
        o.write(sum / weight, p);
    }
    kernel void edges(Smooth a [[texture(0)]], Out o [[texture(1)]], uint2 p [[thread_position_in_grid]]) {
        float2 at = float2(p) + 0.5; float sum = 0, weight = 0;
        for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
            float2 c = at + float2(i, j) * 1.2; float k = exp(-float(i * i + j * j) / 4);
            float gx = dot(a.sample(soft, c + float2(1.5, 0)).rgb - a.sample(soft, c - float2(1.5, 0)).rgb, float3(0.333));
            float gy = dot(a.sample(soft, c + float2(0, 1.5)).rgb - a.sample(soft, c - float2(0, 1.5)).rgb, float3(0.333));
            sum += k * min(length(float2(gx, gy)), 0.45); weight += k;
        }
        o.write(float4(sum / weight), p);
    }
    kernel void tighten(Smooth a [[texture(0)]], Smooth edge [[texture(1)]], Out o [[texture(2)]], uint2 p [[thread_position_in_grid]]) {
        float2 at = float2(p) + 0.5;
        float2 g = float2(edge.sample(soft, at + float2(1.5, 0)).r - edge.sample(soft, at - float2(1.5, 0)).r, edge.sample(soft, at + float2(0, 1.5)).r - edge.sample(soft, at - float2(0, 1.5)).r);
        float2 shift = -g * 26; float l = length(shift); if (l > 1.8) shift *= 1.8 / l;
        float4 c = a.sample(soft, at + shift);
        float4 near = (a.sample(soft, at + float2(3, 0)) + a.sample(soft, at - float2(3, 0)) + a.sample(soft, at + float2(0, 3)) + a.sample(soft, at - float2(0, 3))) / 4;
        o.write(float4(saturate(c.rgb + (c.rgb - near.rgb) * 0.35), 1), p);
    }

    struct Corner { float4 position [[position]]; float2 uv; };
    vertex Corner corner(uint i [[vertex_id]]) {
        float2 c = float2(i & 1, i >> 1); Corner o; o.position = float4(c.x * 2 - 1, 1 - c.y * 2, 0, 1); o.uv = c; return o;
    }
    fragment float4 between(Corner in [[stage_in]], Smooth a [[texture(0)]], Smooth b [[texture(1)]], constant float &t [[buffer(0)]]) {
        return float4(mix(a.sample(unit, in.uv).rgb, b.sample(unit, in.uv).rgb, t), 1);
    }
    """
}

#if canImport(UIKit)
/// Plays a clip through RFDemoEngine. A sideways drag moves through the exercise by hand.
struct RFDemoView: UIViewRepresentable {
    let engine: RFDemoEngine
    let url: URL
    let playing: Bool
    var speed: Double = 1

    func makeUIView(context: Context) -> Surface { Surface(engine: engine) }
    func updateUIView(_ view: Surface, context: Context) { view.speed = speed; view.playing = playing; view.show(url) }
    static func dismantleUIView(_ view: Surface, coordinator: ()) { view.stop() }

    final class Surface: UIView, UIGestureRecognizerDelegate {
        override class var layerClass: AnyClass { CAMetalLayer.self }
        private var metal: CAMetalLayer { layer as! CAMetalLayer }
        private let engine: RFDemoEngine
        private var clip: RFDemoClip?
        private var url: URL?
        private var loading: Task<Void, Never>?
        private var link: CADisplayLink?
        private var time: Double = 0, last: CFTimeInterval = 0
        private var drawn: (step: Int, progress: Float)?
        private var dragging = false { didSet { refreshLink() } }
        var speed: Double = 1
        var playing = false { didSet { if playing != oldValue { refreshLink() } } }

        init(engine: RFDemoEngine) {
            self.engine = engine
            super.init(frame: .zero)
            metal.device = engine.device; metal.pixelFormat = .bgra8Unorm; metal.framebufferOnly = true; metal.isOpaque = false
            alpha = 0
            let pan = UIPanGestureRecognizer(target: self, action: #selector(drag(_:)))
            pan.delegate = self
            addGestureRecognizer(pan)
        }
        required init?(coder: NSCoder) { nil }

        func show(_ url: URL) {
            guard url != self.url else { return }
            self.url = url; clip = nil; drawn = nil; time = 0; alpha = 0
            loading?.cancel()
            loading = Task { [weak self, engine] in
                let made = await Task.detached(priority: .userInitiated) { await engine.clip(url) }.value
                guard !Task.isCancelled, let self, let made else { return }
                self.clip = made
                self.draw()
                self.refreshLink()
                UIView.animate(withDuration: 0.2) { self.alpha = 1 }
            }
        }
        func stop() { loading?.cancel(); link?.invalidate(); link = nil }
        override func didMoveToWindow() { super.didMoveToWindow(); refreshLink() }
        override func layoutSubviews() {
            super.layoutSubviews()
            let scale = window?.screen.scale ?? traitCollection.displayScale
            let size = CGSize(width: (bounds.width * scale).rounded(), height: (bounds.height * scale).rounded())
            guard size.width > 0, size.height > 0, metal.drawableSize != size else { return }
            metal.contentsScale = scale; metal.drawableSize = size; drawn = nil
            draw()
        }

        // Runs only while something can move on screen.
        private func refreshLink() {
            let runs = playing && !dragging && window != nil && (clip?.moves ?? false)
            if runs, link == nil {
                last = 0
                let made = CADisplayLink(target: self, selector: #selector(tick(_:)))
                made.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
                made.add(to: .main, forMode: .common); link = made
            } else if !runs { link?.invalidate(); link = nil }
        }
        @objc private func tick(_ link: CADisplayLink) {
            // Slow means longer to look at each pose; the change itself stays quick.
            let changing = (drawn?.progress ?? 0) > 0
            if last > 0 { time += min(0.05, link.timestamp - last) * (changing ? 1 : speed) }
            last = link.timestamp
            draw()
        }
        private func draw() {
            guard let clip, metal.drawableSize.width > 0, window != nil else { return }
            let now = clip.position(at: time)
            if let drawn, drawn == now { return }
            guard let drawable = metal.nextDrawable(), let cb = engine.queue.makeCommandBuffer() else { return }
            let pass = MTLRenderPassDescriptor()
            pass.colorAttachments[0].texture = drawable.texture
            pass.colorAttachments[0].loadAction = .clear; pass.colorAttachments[0].storeAction = .store
            pass.colorAttachments[0].clearColor = MTLClearColor(red: 1, green: 1, blue: 1, alpha: 1)
            engine.draw(clip, step: now.step, progress: now.progress, in: cb, pass: pass, format: metal.pixelFormat)
            cb.present(drawable); cb.commit()
            drawn = now
        }

        override func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
            guard let pan = gesture as? UIPanGestureRecognizer else { return true }
            let v = pan.velocity(in: self)
            return abs(v.x) > abs(v.y) * 1.3 && (clip?.moves ?? false)
        }
        @objc private func drag(_ pan: UIPanGestureRecognizer) {
            guard let clip, bounds.width > 0 else { return }
            switch pan.state {
            case .began: dragging = true
            case .changed:
                let shift = Double(pan.translation(in: self).x / bounds.width) * clip.duration
                pan.setTranslation(.zero, in: self)
                time = (time + shift).truncatingRemainder(dividingBy: clip.duration)
                if time < 0 { time += clip.duration }
                draw()
            default: dragging = false
            }
        }
    }
}
#endif
