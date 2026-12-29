import AppKit
import Foundation
let source=NSBitmapImageRep(data:try Data(contentsOf:URL(fileURLWithPath:"design/redwood-leaf-selected.png")))!
let w=source.pixelsWide,h=source.pixelsHigh,bpp=source.bitsPerPixel/8
let src=source.bitmapData!
var left=w,right=0,top=h,bottom=0
func opacity(_ x:Int,_ y:Int)->Double {
 let p=y*source.bytesPerRow+x*bpp
 let r=Double(src[p]),g=Double(src[p+1]),b=Double(src[p+2])
 // Warm ivory paper is red-dominant; the sprig is green-dominant.
 return min(1,max(0,(g-r+1)/3))*min(1,max(0,(g-b)/3))
}
for y in 0..<h {for x in 0..<w {if opacity(x,y)>0.1 {left=min(left,x);right=max(right,x);top=min(top,y);bottom=max(bottom,y)}}}
left=max(0,left-24);right=min(w-1,right+24);top=max(0,top-24);bottom=min(h-1,bottom+24)
let ow=right-left+1,oh=bottom-top+1
let out=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:ow,pixelsHigh:oh,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bitmapFormat:.alphaNonpremultiplied,bytesPerRow:0,bitsPerPixel:0)!
let dst=out.bitmapData!
for y in 0..<oh {for x in 0..<ow {
 let sx=x+left,sy=y+top,s=sy*source.bytesPerRow+sx*bpp,d=y*out.bytesPerRow+x*4
 dst[d]=src[s];dst[d+1]=src[s+1];dst[d+2]=src[s+2];dst[d+3]=UInt8((opacity(sx,sy)*255).rounded())
}}
try out.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"assets/images/redwood-sprig-endmark.png"))
print("Exported exact selected artwork with transparent paper and 24px margin: \(ow)x\(oh)")
