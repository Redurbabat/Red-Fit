import AppKit
// Cut-outs on black. thr: what still counts as background. close: gap size to bridge. solid: always opaque (dark marble bases).
func load(_ p: String) -> CGImage { NSImage(contentsOfFile: p)!.cgImage(forProposedRect: nil, context: nil, hints: nil)! }
struct Job { var src, out: String; var x0, y0, x1, y1, thr, close: Int; var holes: Bool; var solid: CGRect? = nil; var ellipse: CGRect? = nil }
let jobs = [
 Job(src:"n_g.jpg",out:"p-gorilla",x0:150,y0:195,x1:800,y1:985,thr:58,close:12,holes:false,solid:CGRect(x:266,y:905,width:367,height:62)),
 Job(src:"n_c.jpg",out:"p-bar",x0:40,y0:290,x1:432,y1:480,thr:14,close:8,holes:false),
 Job(src:"n_c.jpg",out:"p-plate",x0:480,y0:290,x1:850,y1:492,thr:0,close:0,holes:false,ellipse:CGRect(x:489,y:298,width:353,height:184)),
 Job(src:"n_c.jpg",out:"p-scale",x0:75,y0:645,x1:395,y1:975,thr:16,close:0,holes:true,solid:CGRect(x:102,y:908,width:266,height:54)),
 Job(src:"n_c.jpg",out:"p-cup",x0:555,y0:675,x1:777,y1:975,thr:16,close:0,holes:true,solid:CGRect(x:603,y:887,width:126,height:75))]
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
    if j.out == "p-gorilla" { let g = CGMutablePath(); g.addLines(between: [(380,280),(450,250),(520,270),(560,330),(590,420),(610,500),(660,570),(745,642),(735,660),(610,742),(545,825),(330,825),(275,752),(215,700),(205,640),(270,592),(300,590),(300,480),(298,410),(335,338)].map { CGPoint(x: $0.0, y: $0.1) }); g.closeSubpath()
      for i in 0..<w*h where g.contains(CGPoint(x: i%w+j.x0, y: i/w+j.y0)) { bg[i] = false } }
    if j.out == "p-gorilla" { for r in [CGRect(x:300,y:770,width:255,height:60),CGRect(x:289,y:828,width:321,height:32),CGRect(x:302,y:858,width:294,height:50)] { for i in 0..<w*h where r.contains(CGPoint(x: i%w+j.x0, y: i/w+j.y0)) { bg[i] = false } } }
    if let r = j.solid { let t: Double = j.out == "p-scale" ? 29 : 24, k: Double = j.out == "p-scale" ? 0.52 : j.out == "p-cup" ? 0.17 : 0
      for i in 0..<w*h { let q = CGPoint(x: i%w+j.x0, y: i/w+j.y0), cut = max(0, t - Double(q.y - r.minY)) * k; if r.insetBy(dx: cut, dy: 0).contains(q) { bg[i] = false } else if r.contains(q) { bg[i] = true } } }
    for y in 0..<h { for x in 0..<w { var s = 0.0, n = 0.0; for dy in -1...1 { for dx in -1...1 { let X=x+dx,Y=y+dy; if X>=0,Y>=0,X<w,Y<h { s += bg[Y*w+X] ? 0 : 1; n += 1 } } }
      let lum = max(0, Double(m(y*w+x))-8)/247; a[y*w+x] = max(max(0, min(1, (s/n-0.3)*1.7)), bg[y*w+x] ? min(1, lum*1.3) : 0) } }
  }
  for i in 0..<w*h { for k in 0..<3 { p[i*4+k] = UInt8(Double(p[i*4+k]) * (j.ellipse != nil ? a[i] : 1) ); p[i*4+k] = UInt8(min(Double(p[i*4+k]), 255*a[i])) }; p[i*4+3] = UInt8(255*a[i]) }
  try! NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: j.out+".png"))
}
