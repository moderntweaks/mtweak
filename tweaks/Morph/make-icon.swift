// SPDX-License-Identifier: MIT
import AppKit
let image = NSImage(size: NSSize(width: 1024, height: 1024))
image.lockFocus()
NSColor(calibratedRed: 0.035, green: 0.10, blue: 0.13, alpha: 1).setFill()
NSBezierPath(rect: NSRect(x: 0, y: 0, width: 1024, height: 1024)).fill()
let circle = NSBezierPath(ovalIn: NSRect(x: 182, y: 182, width: 660, height: 660))
NSGraphicsContext.saveGraphicsState(); circle.addClip()
NSColor(calibratedRed: 0.32, green: 0.88, blue: 0.73, alpha: 0.48).setStroke()
for rect in [NSRect(x: 182,y: 182,width: 660,height: 660), NSRect(x: 362,y: 182,width: 300,height: 660), NSRect(x: 242,y: 182,width: 540,height: 660), NSRect(x: 182,y: 402,width: 660,height: 220), NSRect(x: 182,y: 302,width: 660,height: 420)] {
 let path=NSBezierPath(ovalIn:rect);path.lineWidth=10;path.stroke()
}
NSGraphicsContext.restoreGraphicsState()
NSColor(calibratedRed: 0.43,green: 0.97,blue: 0.82,alpha: 1).setStroke();circle.lineWidth=12;circle.stroke()
let dots:[(CGFloat,CGFloat,NSColor)]=[(330,670,.white),(660,660,NSColor(calibratedRed:0.43,green:0.97,blue:0.82,alpha:1)),(410,350,NSColor(calibratedRed:1,green:0.73,blue:0.35,alpha:1)),(740,415,NSColor(calibratedRed:0.38,green:0.75,blue:1,alpha:1))]
for (x,y,color) in dots {color.setFill();NSBezierPath(roundedRect:NSRect(x:x-52,y:y-52,width:104,height:104),xRadius:25,yRadius:25).fill()}
image.unlockFocus()
for (name,size) in [("Icon@2x.png",120),("Icon@3x.png",180)] {
 let bitmap=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:size,pixelsHigh:size,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
 NSGraphicsContext.saveGraphicsState();NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:bitmap);image.draw(in:NSRect(x:0,y:0,width:size,height:size));NSGraphicsContext.restoreGraphicsState()
 try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:CommandLine.arguments[1]).appendingPathComponent(name))
}
