import AppKit
// Cuts one object out of a picture on black: flood fill from the border, soft edge. mode "glow" keeps light as alpha.
func load(_ p: String) -> CGImage { NSImage(contentsOfFile: p)!.cgImage(forProposedRect: nil, context: nil, hints: nil)! }
let jobs: [(String,String,Int,Int,Int,Int,String)] = [("g_a.jpg","o-mat",60,245,410,525,"solid"),("g_a.jpg","o-sugar",535,275,795,495,"glow"),("g_a.jpg","o-book",45,680,412,940,"solid"),("g_a.jpg","o-bell",540,655,790,965,"solid"),("g_b.jpg","o-empty",155,225,315,560,"glow"),("g_b.jpg","o-full",587,225,747,560,"glow"),("g_b.jpg","o-moon",50,615,420,985,"glow"),("g_b.jpg","o-shoe",480,720,850,905,"solid")]
for (src,out,x0,y0,x1,y1,mode) in jobs {
  let c = load(src).cropping(to: CGRect(x: x0, y: y0, width: x1-x0, height: y1-y0))!, w = c.width, h = c.height
  var p = [UInt8](repeating: 0, count: w*h*4)
  let ctx = CGContext(data: &p, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.draw(c, in: CGRect(x: 0, y: 0, width: w, height: h))
  func m(_ i: Int) -> Int { Int(max(p[i*4], p[i*4+1], p[i*4+2])) }
  var a = [Double](repeating: 1, count: w*h)
  if mode == "glow" { for i in 0..<w*h { let v = max(0, Double(m(i)) - 9) / 246; a[i] = min(1, pow(v, 0.62) * 1.25) } }
  else {
    var out = [Bool](repeating: false, count: w*h), q: [Int] = []
    for i in 0..<w*h where i%w==0 || i%w==w-1 || i/w==0 || i/w==h-1 { if m(i) < 14 { out[i] = true; q.append(i) } }
    while let i = q.popLast() { for (dx,dy) in [(1,0),(-1,0),(0,1),(0,-1)] { let x=i%w+dx, y=i/w+dy; if x>=0,y>=0,x<w,y<h, !out[y*w+x], m(y*w+x) < 14 { out[y*w+x] = true; q.append(y*w+x) } } }
    for y in 0..<h { for x in 0..<w { var s = 0.0, n = 0.0; for dy in -1...1 { for dx in -1...1 { let X=x+dx,Y=y+dy; if X>=0,Y>=0,X<w,Y<h { s += out[Y*w+X] ? 0 : 1; n += 1 } } }; a[y*w+x] = max(0, min(1, (s/n - 0.25) * 1.6)) } }
  }
  for i in 0..<w*h { for k in 0..<3 { let v = Double(p[i*4+k]); p[i*4+k] = UInt8(min(v, 255*a[i])) }; p[i*4+3] = UInt8(255*a[i]) }
  try! NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out+".png"))
}
