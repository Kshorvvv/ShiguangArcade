import AppKit
let folder=URL(fileURLWithPath:"Build/Icon.iconset")
try? FileManager.default.createDirectory(at:folder, withIntermediateDirectories:true)
func color(_ hex:Int)->NSColor {NSColor(srgbRed:CGFloat(hex>>16)/255,green:CGFloat((hex>>8)&255)/255,blue:CGFloat(hex&255)/255,alpha:1)}
for side in [16,32,128,256,512]{
 for scale in [1,2]{
    let n=side*scale
    let rep=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:n,pixelsHigh:n,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:rep)
    let t=NSAffineTransform();t.scale(by:CGFloat(n)/1024);t.concat()
    let bg=NSBezierPath(roundedRect:NSRect(x:78,y:78,width:868,height:868),xRadius:205,yRadius:205)
    NSGradient(starting:color(0x13223f),ending:color(0x394e88))!.draw(in:bg,angle:80)
    bg.addClip()
    func circle(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat,_ c:Int){color(c).setFill();NSBezierPath(ovalIn:NSRect(x:x-r,y:y-r,width:2*r,height:2*r)).fill()}
    circle(600,605,204,0xffcb83)
    func poly(_ c:Int,_ points:[(Int,Int)]){
      let p=NSBezierPath()
      for (i,q) in points.enumerated(){let v=NSPoint(x:q.0,y:q.1);if i==0{p.move(to:v)}else{p.line(to:v)}}
      p.close();color(c).setFill();p.fill()
    }
    poly(0x876782,[(0,0),(0,500),(281,640),(511,400),(711,503),(920,599),(1090,430),(1090,0)])
    poly(0x212f57,[(0,0),(0,615),(270,453),(388,510),(641,344),(926,544),(1060,450),(1060,0)])
    poly(0xffebc1,[(231,740),(279,755),(293,805),(308,755),(355,740),(308,727),(293,676),(279,727)])
    let a=NSBezierPath();a.move(to:NSPoint(x:265,y:311));a.line(to:NSPoint(x:309,y:487));a.curve(to:NSPoint(x:390,y:551),controlPoint1:NSPoint(x:320,y:530),controlPoint2:NSPoint(x:343,y:551));a.line(to:NSPoint(x:634,y:551));a.curve(to:NSPoint(x:715,y:487),controlPoint1:NSPoint(x:681,y:551),controlPoint2:NSPoint(x:704,y:530));a.line(to:NSPoint(x:759,y:311))
    a.curve(to:NSPoint(x:630,y:268),controlPoint1:NSPoint(x:778,y:226),controlPoint2:NSPoint(x:690,y:192));a.line(to:NSPoint(x:584,y:328));a.line(to:NSPoint(x:440,y:328));a.line(to:NSPoint(x:394,y:268));a.curve(to:NSPoint(x:265,y:311),controlPoint1:NSPoint(x:334,y:192),controlPoint2:NSPoint(x:246,y:226));a.close()
    color(0x111d34).setStroke();a.lineWidth=26;a.stroke();color(0xffe4b9).setFill();a.fill()
    for box in [NSRect(x:332,y:419,width:131,height:38),NSRect(x:378,y:373,width:38,height:130)]{color(0x1d2b4b).setFill();NSBezierPath(roundedRect:box,xRadius:9,yRadius:9).fill()}
    circle(591,414,27,0x293963);circle(655,469,27,0xc45841)
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using:.png,properties:[:])!.write(to:folder.appendingPathComponent("icon_\(side)x\(side)"+(scale==2 ? "@2x":"")+".png"))
 }
}
