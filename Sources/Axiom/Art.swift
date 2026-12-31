import SwiftUI
import Foundation

func ink(_ hex:Int, _ alpha:Double = 1) -> Color {
    Color(red:Double(hex >> 16)/255, green:Double((hex >> 8) & 255)/255, blue:Double(hex & 255)/255, opacity:alpha)
}
let ice = ink(0x54f3dc)
let muted = ink(0xbdb7b8)
let paper = ink(0xfff9ef)
let warm = ink(0xffb449)
let night = ink(0x0c0d0f)
let violet = ink(0xecd9ff)

struct Painter {
    var ctx:GraphicsContext
    var u:CGFloat
    var stretch:CGFloat = 1
    var x:CGFloat = 0
    var y:CGFloat = 0
    func at(_ a:CGFloat,_ b:CGFloat) -> CGPoint { CGPoint(x:x+a*u,y:y+b*u*stretch) }
    func poly(_ color:Color,_ values:CGFloat...) {
        var path = Path()
        path.move(to:at(values[0],values[1]))
        var i=2
        while i<values.count { path.addLine(to:at(values[i],values[i+1])); i+=2 }
        path.closeSubpath()
        ctx.fill(path,with:.color(color))
    }
    func dot(_ color:Color,_ a:CGFloat,_ b:CGFloat,_ w:CGFloat,_ h:CGFloat) {
        let r = CGRect(x:x+(a-w/2)*u,y:y+(b-h/2)*u*stretch,width:u*w,height:u*h*stretch)
        ctx.fill(Path(ellipseIn:r),with:.color(color))
    }
    func glow(_ color:Color,_ a:CGFloat,_ b:CGFloat,_ w:CGFloat,_ h:CGFloat) {
        for i in 1...5 {
            let k = CGFloat(i)/5
            dot(color.opacity(0.085),a,b,w*k,h*k)
        }
    }
    func diamond(_ c:Color,_ w:CGFloat,_ z:CGFloat) {
        let h = w*0.55
        poly(c,-w,z,0,z-h,w,z,0,z+h)
    }
    func block(_ w:CGFloat,_ z:CGFloat,_ height:CGFloat,_ top:Color,_ left:Color,_ right:Color) {
        let h = w*0.55
        poly(left,-w,z,0,z+h,0,z+h+height,-w,z+height)
        poly(right,0,z+h,w,z,w,z+height,0,z+h+height)
        diamond(top,w,z)
    }
    func socket(_ full:Bool) {
        let c=full ? ice:warm
        diamond(ink(0x282728),0.94,0)
        diamond(c,0.84,0)
        diamond(ink(0x544736),0.735,0)
        diamond(ink(0x292a28),0.57,0)
        ring(c,0.303,0,0.053)
        for side:CGFloat in [-1,1] {
            line(c,0.066,side*0.68,0,side*0.40,0)
            line(c,0.048,0,side*0.37,0,side*0.22)
        }
        glow(c,0,0,1.52,0.85)
    }
    func crate(_ camera:Camera,_ full:Bool) {
        let light=full ? ice:ink(0xffba52)
        let dark=ink(0x141719), metal=ink(0x4c5050)
        let paint=full ? ink(0x35736c):ink(0xbb681e)
        let pts=camera.corners(0.745)
        slab(pts,-0.83,0.84,ink(0xb7b5a7),metal,ink(0x2d3031))
        slab(camera.corners(0.685),-0.842,0,dark,dark,dark)
        slab(camera.corners(0.605),-0.85,0,paint,dark,dark)
        slab(camera.corners(0.44),-0.86,0,light,dark,dark)
        slab(camera.corners(0.359),-0.865,0,dark,dark,dark)
        slab(camera.corners(0.277),-0.87,0,metal,dark,dark)
        for i in 0...3 {
            let a=pts[i], b=pts[(i+1)%4]
            let dx=b.x-a.x,dy=b.y-a.y
            dot(ink(0xece7cc),a.x*0.82,a.y*0.82-0.865,0.06,0.05)
            if a.x<=b.x { continue }
            // Recessed powder-coated side panels and load-bearing rails.
            let lit=a.y>b.y
            func panel(_ color:Color,_ inset:CGFloat,_ top:CGFloat,_ bottom:CGFloat) {
                let x=a.x+dx*inset,y=a.y+dy*inset
                let l=b.x-dx*inset,r=b.y-dy*inset
                poly(color,x,y-top,l,r-top,l,r-bottom,x,y-bottom)
            }
            panel(dark,0.062,0.782,0.067)
            panel(lit ? paint:paint.opacity(0.69),0.125,0.658,0.138)
            panel(light,0.128,0.72,0.641)
            panel(dark,0.3,0.55,0.40)
            panel(ink(0x989685),0.335,0.54,0.50)
            panel(dark.opacity(0.53),0.125,0.235,0.179)
            line(lit ? ink(0xe7d9bb):ink(0x82766c),0.026,a.x,a.y-0.824,b.x,b.y-0.824)
            for k:CGFloat in [0.09,0.91] {
                let x=a.x+dx*k, y=a.y+dy*k
                line(metal,0.058,x,y-0.768,x,y-0.07)
                line(ink(0xbfb8a6),0.036,x,y-0.755,x,y-0.66)
            }
        }
        glow(light,0,-0.86,1.24,0.65)
    }
    func gate(_ powered:Bool) {
        let light=powered ? ice:violet
        let steel=ink(0x282a31)
        block(0.87,-0.1,0.16,ink(0xb2b0a7),ink(0x48484c),steel)
        diamond(steel,0.77,-0.1)
        ring(light,0.50,-0.12,0.065)
        ring(ink(0x080a0c),0.36,-0.12,0.088)
        for side:CGFloat in [-1,1] {
            let k=side*0.55
            line(steel,0.115,k,-0.12,k,-1.23)
            line(ink(0x868883),0.044,k-0.031,-0.15,k-0.031,-1.20)
            line(light,0.046,k-side*0.056,-0.16,k-side*0.056,-1.16)
            poly(light,0,-1.20,side*0.258,-1.0,side*0.258,-0.90,0,-1.095)
        }
        poly(light.opacity(powered ? 0.26:0.11),-0.48,-0.115,0.48,-0.115,0.48,-1.16,-0.48,-1.16)
        glow(light,0,-0.65,1.62,2.38)
    }
    func chip() {
        glow(warm,0,-0.54,1.5,2)
        poly(warm,0,-1.08,-0.32,-0.61,0,-0.12,0.32,-0.61)
        poly(ink(0xfff7ce),0,-1.08,-0.32,-0.61,0,-0.53)
        poly(ink(0xe97f1d),0,-0.53,0,-0.12,0.32,-0.61)
    }
}
