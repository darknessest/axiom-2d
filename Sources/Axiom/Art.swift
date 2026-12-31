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
        diamond(warm,0.91,0)
        diamond(ink(0x5e4433),0.8,0)
        diamond(ink(0xffaa34),0.54,0)
        diamond(ink(0x44333b),0.43,0)
        glow(warm,0,0,2.1,1.2)
        if full { diamond(ice,0.96,0) }
    }
    func crate(_ camera:Camera,_ full:Bool) {
        let c = full ? ice:warm
        let dark=ink(0x262528), metal=ink(0x535154)
        let pts=camera.corners(0.74)
        slab(pts,-0.83,0.84,ink(0xaba395),metal,dark)
        slab(camera.corners(0.67),-0.842,0,dark,c,c)
        slab(camera.corners(0.53),-0.85,0,c,c,c)
        slab(camera.corners(0.34),-0.86,0,full ? ink(0xb9fff1):ink(0xffdd95),c,c)
        for i in 0...3 {
            let a=pts[i], b=pts[(i+1)%4]
            if a.x<=b.x { continue }
            for j in 0...1 {
                let t:CGFloat=j==0 ? 0.08:0.15
                let l=a.x*(1-t)+b.x*t, r=b.x*(1-t)+a.x*t
                let ly=a.y*(1-t)+b.y*t, ry=b.y*(1-t)+a.y*t
                poly(j==0 ? ink(0x1d1b1b):c,l,ly-0.83+t,r,ry-0.83+t,r,ry-t,l,ly-t)
            }
            for k:CGFloat in [0.34,0.5,0.66] {
                let x=a.x+(b.x-a.x)*k, y=a.y+(b.y-a.y)*k
                line(dark,0.052,x,y-0.54,x,y-0.28)
            }
        }
        glow(c,0,-0.75,1.8,1.2)
    }
    func gate(_ powered:Bool) {
        let light = powered ? ice:violet
        block(0.87,-0.1,0.16,light,ink(0x493790),ink(0x302762))
        diamond(ink(0x211c47),0.77,-0.1)
        for i in 0...9 {
            let b = CGFloat(i)*0.14
            poly(light.opacity(Double(10-i)*0.017),-0.59,-b,0.59,-b,0.59,-b-0.15,-0.59,-b-0.15)
        }
        dot(light,0,-0.12,1.19,0.64)
        dot(ink(0x393263),0,-0.12,0.94,0.47)
        glow(light,0,-0.65,2.4,2.7)
        for a:CGFloat in [-1,1] {
            poly(light,a*0.5,-0.12,a*0.54,-0.12,a*0.54,-1.23,a*0.5,-1.23)
            poly(light,0,-1.27,a*0.34,-0.97,a*0.34,-0.81,0,-1.1)
        }
    }
    func chip() {
        glow(warm,0,-0.54,1.5,2)
        poly(warm,0,-1.08,-0.32,-0.61,0,-0.12,0.32,-0.61)
        poly(ink(0xfff7ce),0,-1.08,-0.32,-0.61,0,-0.53)
        poly(ink(0xe97f1d),0,-0.53,0,-0.12,0.32,-0.61)
    }
}
