// fade <in.jpg> <out.png> <width>: black becomes transparent, so the drawing sits on any dark ground; the empty margin is cut off.
import AppKit
let a=CommandLine.arguments, src=NSImage(contentsOfFile:a[1])!.cgImage(forProposedRect:nil,context:nil,hints:nil)!
let W=Int(a[3])!, H=src.height*W/src.width, cs=CGColorSpace(name:CGColorSpace.sRGB)!
let c=CGContext(data:nil,width:W,height:H,bitsPerComponent:8,bytesPerRow:W*4,space:cs,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
c.interpolationQuality = .high; c.draw(src,in:CGRect(x:0,y:0,width:W,height:H))
let p=c.data!.bindMemory(to:UInt8.self,capacity:W*H*4); var x0=W,x1=0,y0=H,y1=0
for y in 0..<H { for x in 0..<W { let i=(y*W+x)*4, m=Double(max(p[i],p[i+1],p[i+2])), k=min(1,max(0,(m-7)/45))
  // A drawing that runs into the edge of the picture fades out there instead of ending in a straight line.
  let q=min(1,Double(min(x,W-1-x,y,H-1-y))/Double(W/9)), e=k*k*(3-2*k)*q*q*(3-2*q)
  for j in 0..<3 { p[i+j]=UInt8(Double(p[i+j])*e) }; p[i+3]=UInt8(max(255*e, Double(max(p[i],p[i+1],p[i+2]))))
  if m>30 { x0=min(x0,x);x1=max(x1,x);y0=min(y0,y);y1=max(y1,y) } } }
let cut=c.makeImage()!.cropping(to:CGRect(x:x0,y:y0,width:x1-x0+1,height:y1-y0+1))!
try! NSBitmapImageRep(cgImage:cut).representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:a[2])); print(a[2],cut.width,cut.height)
