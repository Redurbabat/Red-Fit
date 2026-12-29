import AppKit
// Cuts one object out of a picture on black: flood fill from the border, soft edge. mode "glow" keeps light as alpha.
func load(_ p: String) -> CGImage { NSImage(contentsOfFile: p)!.cgImage(forProposedRect: nil, context: nil, hints: nil)! }
let jobs: [(String,String,Int,Int,Int,Int,String)] = [("n_a.jpg","p-mat",42,295,432,485,"solid"),("n_a.jpg","p-sugar",530,253,815,532,"solid"),("n_a.jpg","p-book",128,630,342,1006,"solid"),("n_a.jpg","p-bell",526,642,808,990,"solid"),("n_b.jpg","p-empty",145,218,325,572,"glow"),("n_b.jpg","p-full",576,218,756,572,"glow"),("n_b.jpg","p-moon",75,625,395,992,"moon"),("n_b.jpg","p-shoe",474,718,860,912,"solid"),("n_a.jpg","p-spine",141,684,184,972,"full"),("n_s.jpg","p-shelf",20,169,881,1031,"full")]
for (src,out,x0,y0,x1,y1,mode) in jobs {
  let c = load(src).cropping(to: CGRect(x: x0, y: y0, width: x1-x0, height: y1-y0))!, w = c.width, h = c.height
  var p = [UInt8](repeating: 0, count: w*h*4)
  let ctx = CGContext(data: &p, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.draw(c, in: CGRect(x: 0, y: 0, width: w, height: h))
  func m(_ i: Int) -> Int { Int(max(p[i*4], p[i*4+1], p[i*4+2])) }
  var a = [Double](repeating: 1, count: w*h)
  if mode == "full" {} else if mode != "solid" { for i in 0..<w*h { let v = max(0, Double(m(i)) - 9) / 246; a[i] = min(1, pow(v, 0.62) * 1.25); if mode == "moon" { let x = Double(i%w), y = Double(i/w), r = hypot(x-160,y-157), e = pow((x-161)/118,2) + pow((y-(y<283 ? 283 : max(283,min(y,336))))/24,2); if r < 131 || e < 1 { a[i] = 1 } else { a[i] *= max(0, min(1, min(x, 319-x)/40)) * max(0, min(1, min(y+6, 366-y)/26)) } } } }
  else {
    var out = [Bool](repeating: false, count: w*h), q: [Int] = []
    for i in 0..<w*h where i%w==0 || i%w==w-1 || i/w==0 || i/w==h-1 { if m(i) < 14 { out[i] = true; q.append(i) } }
    while let i = q.popLast() { for (dx,dy) in [(1,0),(-1,0),(0,1),(0,-1)] { let x=i%w+dx, y=i/w+dy; if x>=0,y>=0,x<w,y<h, !out[y*w+x], m(y*w+x) < 14 { out[y*w+x] = true; q.append(y*w+x) } } }
    // Closing: bridge black gaps inside the object (strap shadow, sole), then shrink back to the outline.
    let R = 16, disc = (-R...R).flatMap { dy in (-R...R).filter { $0*$0+dy*dy <= R*R }.map { ($0, dy) } }
    let W = w+2*R, H = h+2*R; var big = [Bool](repeating: false, count: W*H)
    for i in 0..<w*h where !out[i] { let X = i%w+R, Y = i/w+R; for (dx,dy) in disc { let a = X+dx, b = Y+dy; if a>=0,b>=0,a<W,b<H { big[b*W+a] = true } } }
    for i in 0..<w*h where out[i] { let X = i%w+R, Y = i/w+R; if disc.allSatisfy({ let a = X+$0.0, b = Y+$0.1; return a>=0&&b>=0&&a<W&&b<H&&big[b*W+a] }) { out[i] = false } }
    for y in 0..<h { for x in 0..<w { var s = 0.0, n = 0.0; for dy in -1...1 { for dx in -1...1 { let X=x+dx,Y=y+dy; if X>=0,Y>=0,X<w,Y<h { s += out[Y*w+X] ? 0 : 1; n += 1 } } }; a[y*w+x] = max(0, min(1, (s/n - 0.25) * 1.6)) } }
  }
  for i in 0..<w*h { for k in 0..<3 { let v = Double(p[i*4+k]); p[i*4+k] = UInt8(min(v, 255*a[i])) }; p[i*4+3] = UInt8(255*a[i]) }
  try! NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out+".png"))
}
