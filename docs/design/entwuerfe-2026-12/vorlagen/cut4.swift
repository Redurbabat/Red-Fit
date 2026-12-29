import AppKit
// Cut-outs on black. thr: what still counts as background. close: gap size to bridge. solid: always opaque (dark marble bases).
func load(_ p: String) -> CGImage { NSImage(contentsOfFile: p)!.cgImage(forProposedRect: nil, context: nil, hints: nil)! }
struct Job { var src, out: String; var x0, y0, x1, y1, thr, close: Int; var holes: Bool; var solid: CGRect? = nil; var ellipse: CGRect? = nil }
let jobs = [
 Job(src:"n_f.jpg",out:"p-panther",x0:100,y0:190,x1:370,y1:580,thr:24,close:4,holes:false),
 Job(src:"n_f.jpg",out:"p-kugel",x0:505,y0:205,x1:827,y1:580,thr:255,close:0,holes:false),
 Job(src:"n_f.jpg",out:"p-baum",x0:62,y0:622,x1:424,y1:1012,thr:30,close:0,holes:true),
 Job(src:"n_f.jpg",out:"p-atlas",x0:532,y0:610,x1:800,y1:1012,thr:24,close:3,holes:true)]
let polys: [String: [(Int,Int)]] = ["p-panther": [(152,220),(205,213),(212,235),(222,285),(258,325),(288,390),(305,430),(308,485),(325,497),(180,503),(182,420),(170,350),(174,290),(152,270)],
 "p-baum": [(200,832),(250,797),(243,830),(265,870),(262,920),(270,938),(180,935),(215,890),(200,850)],
 "p-atlas": [(672,700),(708,700),(712,740),(735,745),(718,790),(746,835),(746,858),(722,872),(742,935),(640,935),(622,900),(627,830),(620,752)]]
for j in jobs {
  let c = load(j.src).cropping(to: CGRect(x: j.x0, y: j.y0, width: j.x1-j.x0, height: j.y1-j.y0))!, w = c.width, h = c.height
  var p = [UInt8](repeating: 0, count: w*h*4)
  let ctx = CGContext(data: &p, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.draw(c, in: CGRect(x: 0, y: 0, width: w, height: h))
  func m(_ i: Int) -> Int { Int(max(p[i*4], p[i*4+1], p[i*4+2])) }
  var a = [Double](repeating: 1, count: w*h)
  if let e = j.ellipse {
    for i in 0..<w*h { let x = (Double(i%w+j.x0)-e.midX)/(e.width/2), y = (Double(i/w+j.y0)-e.midY)/(e.height/2); a[i] = max(0, min(1, (1.004-hypot(x,y))*110)) }
  } else {
    var bg = [Bool](repeating: false, count: w*h), seen = bg
    for s in 0..<w*h where !seen[s] && m(s) < j.thr {
      var q = [s], all: [Int] = [], edge = false; seen[s] = true
      while let i = q.popLast() { all.append(i); let x = i%w, y = i/w; if x==0||y==0||x==w-1||y==h-1 { edge = true }
        for (dx,dy) in [(1,0),(-1,0),(0,1),(0,-1)] { let X=x+dx,Y=y+dy; if X>=0,Y>=0,X<w,Y<h, !seen[Y*w+X], m(Y*w+X) < j.thr { seen[Y*w+X] = true; q.append(Y*w+X) } } }
      if edge || (j.holes && all.count > 120) { for i in all { bg[i] = true } }
    }
    if j.close > 0 { let R = j.close, disc = (-R...R).flatMap { dy in (-R...R).filter { $0*$0+dy*dy <= R*R }.map { ($0, dy) } }, W = w+2*R, H = h+2*R
      var big = [Bool](repeating: false, count: W*H)
      for i in 0..<w*h where !bg[i] { for (dx,dy) in disc { big[(i/w+R+dy)*W+i%w+R+dx] = true } }
      for i in 0..<w*h where bg[i] { let X = i%w+R, Y = i/w+R; if disc.allSatisfy({ let a = X+$0.0, b = Y+$0.1; return a>=0&&b>=0&&a<W&&b<H&&big[b*W+a] }) { bg[i] = false } } }
    if let pts = polys[j.out] { let g = CGMutablePath(); g.addLines(between: pts.map { CGPoint(x: $0.0, y: $0.1) }); g.closeSubpath(); for i in 0..<w*h where g.contains(CGPoint(x: i%w+j.x0, y: i/w+j.y0)) { bg[i] = false } }
    // The round plinth: a flat cylinder. The sphere: a true circle.
    let cx = j.x0 > 450 ? 666.0 : 235.5, top = j.y0 > 500 ? 945.0 : 511.0, end = j.y0 > 500 ? 985.0 : 554.0
    for i in 0..<w*h { let x = Double(i%w+j.x0), y = Double(i/w+j.y0); if hypot((x-cx)/118.5, (y-max(top,min(end,y)))/14) < 1 || (j.out == "p-kugel" && hypot(x-666,y-365) < 138.5) { bg[i] = false } }
    if let r = j.solid { let t: Double = j.out == "p-scale" ? 29 : 24, k: Double = j.out == "p-scale" ? 0.52 : j.out == "p-cup" ? 0.17 : 0
      for i in 0..<w*h { let q = CGPoint(x: i%w+j.x0, y: i/w+j.y0), cut = max(0, t - Double(q.y - r.minY)) * k; if r.insetBy(dx: cut, dy: 0).contains(q) { bg[i] = false } else if r.contains(q) { bg[i] = true } } }
    for y in 0..<h { for x in 0..<w { var s = 0.0, n = 0.0; for dy in -1...1 { for dx in -1...1 { let X=x+dx,Y=y+dy; if X>=0,Y>=0,X<w,Y<h { s += bg[Y*w+X] ? 0 : 1; n += 1 } } }
      let lum = max(0, Double(m(y*w+x))-8)/247; a[y*w+x] = max(max(0, min(1, (s/n-0.3)*1.7)), bg[y*w+x] ? min(1, lum*1.3) : 0) } }
  }
  for i in 0..<w*h { for k in 0..<3 { p[i*4+k] = UInt8(Double(p[i*4+k]) * (j.ellipse != nil ? a[i] : 1) ); p[i*4+k] = UInt8(min(Double(p[i*4+k]), 255*a[i])) }; p[i*4+3] = UInt8(255*a[i]) }
  try! NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: j.out+".png"))
}
