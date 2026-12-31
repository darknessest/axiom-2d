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
    func floorPaint(_ camera:Camera,_ color:Color,_ scale:CGFloat) {
        slab(camera.corners(scale),0,0,color,color,color)
    }
    func hazard(_ camera:Camera) {
        floorPaint(camera,ink(0x482840),0.85)
        // Paint both strokes in the tile plane, including their width.
        // Screen-space line widths would jump at a grazing angle.
        for axis in [Cell(1,0),Cell(0,1)] {
            let dx=camera.a*CGFloat(axis.x)+camera.b*CGFloat(axis.y)
            let dy=camera.a*CGFloat(axis.y)-camera.b*CGFloat(axis.x)
            let a=dx*0.36, b=dy*camera.tilt*0.36
            let l=dy*0.073, h=dx*camera.tilt*0.073
            poly(ink(0xff7c86),-a-l,-b+h,a-l,b+h,a+l,b-h,-a+l,-b-h)
        }
    }
    func socket(_ camera:Camera,_ full:Bool) {
        let c=full ? ice:warm
        floorPaint(camera,ink(0x282728),0.94)
        floorPaint(camera,c,0.84)
        floorPaint(camera,ink(0x544736),0.735)
        floorPaint(camera,ink(0x292a28),0.57)
        ring(c,0.303,0,0.053)
        for corner in camera.corners(1) {
            line(c,0.055,corner.x*0.68,corner.y*0.68,corner.x*0.40,corner.y*0.40)
        }
        glow(c,0,0,1.52,0.85)
    }
    func contactShadow(_ camera:Camera) {
        // Nest projected footprints under the base. Offset the penumbra
        // slightly away from the screen-left key light.
        var shadow=self
        let shade=ink(0x0b0c10,0.18)
        for k:CGFloat in [1,0.6,0.25] {
            shadow.x=x+u*0.058*k
            shadow.y=y+u*(0.024+0.070*k)
            shadow.slab(camera.corners(0.76+0.113*k),0,0,shade,shade,shade)
        }
    }
    func crate(_ camera:Camera,_ full:Bool) {
        let light=full ? ice:ink(0xffba52)
        let dark=ink(0x141719), metal=ink(0x4c5050)
        let paint=full ? ink(0x35736c):ink(0xbb681e)
        let pts=camera.corners(0.745)
        slab(pts,-0.83,0.84,ink(0xb7b5a7),metal,metal)
        slab(camera.corners(0.685),-0.842,0,dark,dark,dark)
        slab(camera.corners(0.605),-0.85,0,paint,dark,dark)
        slab(camera.corners(0.44),-0.86,0,light,dark,dark)
        slab(camera.corners(0.359),-0.865,0,dark,dark,dark)
        slab(camera.corners(0.277),-0.87,0,metal,dark,dark)
        for i in 0...3 {
            let a=pts[i], b=pts[(i+1)%4]
            let dx=b.x-a.x,dy=b.y-a.y
            dot(ink(0xece7cc),a.x*0.82,a.y*0.82-0.865,0.06,0.05)
            if a.x-b.x<0.003 { continue }
            // Recessed powder-coated side panels and load-bearing rails.
            // The projected edge gives the horizontal component of the
            // face normal. Keep a fixed key light as the room rotates.
            let shade=clamp01(0.5+Double(dy/(camera.tilt*0.745))*0.354)
            func panel(_ color:Color,_ inset:CGFloat,_ top:CGFloat,_ bottom:CGFloat) {
                let x=a.x+dx*inset,y=a.y+dy*inset
                let l=b.x-dx*inset,r=b.y-dy*inset
                poly(color,x,y-top,l,r-top,l,r-bottom,x,y-bottom)
            }
            panel(dark,0.062,0.782,0.067)
            panel(paint,0.125,0.658,0.138)
            panel(light,0.128,0.72,0.641)
            panel(dark,0.3,0.55,0.40)
            panel(ink(0x989685),0.335,0.54,0.50)
            panel(dark.opacity(0.53),0.125,0.235,0.179)
            line(ink(0xe7d9bb),0.026,a.x,a.y-0.824,b.x,b.y-0.824)
            for k:CGFloat in [0.09,0.91] {
                let x=a.x+dx*k, y=a.y+dy*k
                line(metal,0.058,x,y-0.768,x,y-0.07)
                line(ink(0xbfb8a6),0.036,x,y-0.755,x,y-0.66)
            }
            panel(ink(0x050c13,0.47*shade),0,0.84,-0.01)
        }
        glow(light,0,-0.86,1.24,0.65)
    }
    // The annular deck stays flush with the floor. The two telescoping
    // columns frame a walkable opening, even at quarter turns.
    func gate(_ powered:Bool,_ time:Double,_ sequence:Extraction,_ slots:Int,_ loaded:Int) {
        let c=powered ? ice:violet
        let steel=ink(0x393e41), graphite=ink(0x101419), trim=ink(0xc5c4ba)
        let ready=sequence.age<=0
        let lift=CGFloat(sequence.rails)
        let breath=CGFloat(sin(time*2.7))
        let top:CGFloat = -1.32-0.96*lift+0.79*CGFloat(sequence.discharge)
        dot(graphite,0,0.015,1.56,0.85)
        dot(steel,0,-0.05,1.53,0.82)
        ring(trim,0.72,-0.07,0.043)
        dot(graphite,0,-0.08,1.35,0.72)
        ring(c,0.56,-0.08,powered ? 0.079:0.042)
        // The segmented iris opens as the rails rise.
        let bore=0.15+0.27*lift
        for i in 0..<8 {
            let a=CGFloat(i)*CGFloat.pi/4+0.48*lift
            let b=a+0.71
            let color=i%2==0 ? ink(0x596062):ink(0x3e4547)
            poly(color,0.49*cos(a),0.26*sin(a)-0.08,0.49*cos(b),0.26*sin(b)-0.08,
                 bore*cos(b+0.48),bore*0.53*sin(b+0.48)-0.08,
                 bore*cos(a+0.48),bore*0.53*sin(a+0.48)-0.08)
        }
        ring(c.opacity(powered ? 0.92:0.45),bore,-0.08,0.035)
        for side:CGFloat in [-1,1] {
            let x=side*0.666
            line(graphite,0.18,x,-0.055,x,top)
            line(ink(0x898e8d),0.066,x-0.027,-0.08,x-0.027,top)
            line(c,0.044,x-side*0.064,-0.10,x-side*0.064,top)
            plate(graphite,x,top,0.24,0.29,0.04)
            plate(steel,x,top-0.02,0.185,0.20,0.032)
            line(trim,0.035,x-0.082,top-0.10,x+0.062,top-0.10)
            line(c,0.067,x-0.067,top+0.03,x+0.067,top+0.03)
            plate(graphite,x,-0.18,0.265,0.42,0.054)
            plate(steel,x,-0.22,0.20,0.28,0.032)
            line(trim,0.032,x-0.08,-0.36,x+0.07,-0.36)
            line(c,0.07,x-0.075,-0.14,x+0.075,-0.14)
        }
        if ready {
            let y=top+0.14+breath*0.057
            let opacity=powered ? 0.21:0.07
            poly(c.opacity(opacity),-0.53,-0.09,0.53,-0.09,0.36,y,-0.36,y)
            for i in 0..<(powered ? 2:1) {
                let h=y+CGFloat(i)*0.245
                let color=c.opacity(i==0 ? 1:0.63)
                poly(color,-0.28,h+0.17,0,h,0.28,h+0.17,0.28,h+0.28,0,h+0.11,-0.28,h+0.28)
            }
            glow(c.opacity(powered ? 0.85:0.38),0,y+0.16,1.24,0.92)
            for i in 0..<slots {
                crystalLamp(CrystalTransfer.offset(i,slots),-0.50,i<loaded)
            }
            if powered && slots==0 {
                let wave=CGFloat((time*0.82).truncatingRemainder(dividingBy:1))
                ring(c.opacity(Double(1-wave)*0.8),0.51-0.16*wave,-0.09-0.63*wave,0.037)
            }
        }
        glow(c,0,-0.045,1.62,0.75)
    }

    func crystalLamp(_ x:CGFloat,_ y:CGFloat,_ filled:Bool) {
        poly(night,x,y-0.203,x+0.157,y,x,y+0.203,x-0.157,y)
        poly(warm,x,y-0.162,x+0.12,y,x,y+0.162,x-0.12,y)
        if filled { glow(warm,x,y,0.53,0.63) }
        else { poly(night,x,y-0.089,x+0.061,y,x,y+0.089,x-0.061,y) }
    }
    func signal(_ transfer:CrystalTransfer,_ camera:Camera,_ deck:FlightDeck,_ time:Double) {
        let age=time-transfer.start
        guard age>=0 && age<CrystalTransfer.duration+0.20 else { return }
        let from=camera.center(transfer.source), to=camera.center(deck.exit)
        let dx=CrystalTransfer.offset(transfer.slot,deck.crystals)
        var mark=self
        let travel=age/CrystalTransfer.duration
        for i in (0...4).reversed() {
            let t=travel-Double(i)*0.041
            guard t>=0 && t<=1 else { continue }
            let f=CGFloat(eased(t))
            mark.x=from.x+(to.x+dx*u-from.x)*f
            mark.y=from.y+(to.y-from.y)*f-u*(0.5+sin(CGFloat.pi*f)*1.12)
            if i==0 { mark.crystalLamp(0,0,true) }
            else {
                let w=CGFloat(5-i)*0.033
                mark.dot(warm.opacity(0.8),0,0,w,w)
            }
        }
        if travel>=1 {
            mark.x=to.x+dx*u
            mark.y=to.y-u*0.50
            let f=eased((age-CrystalTransfer.duration)/0.20)
            mark.glow(warm.opacity(1-f),0,0,1.66,1.48)
        }
    }
    // Slice the robot at the scanner's actual height. One continuous
    // drawing keeps the pose, visor and feet registered to the deck.
    func extract(_ active:Bool,_ pose:Stance,_ sequence:Extraction) {
        let age=sequence.age
        let scan=CGFloat(sequence.scan)
        let z:CGFloat = -2.07+scan*2.12
        let power=sequence.rails
        let charge=eased((age-0.18)/0.15)
        let white=ink(0xe4fffb)
        let headroom=max(2.4,y/u)
        if power>0 {
            poly(ice.opacity(power*0.19),-0.58,0,0.58,0,0.58,-2.14,-0.58,-2.14)
        }
        if scan<1 {
            var subject=self
            if scan>0 {
                let frame=CGRect(x:x-u,y:y+z*u,width:u*2,height:(0.1-z)*u)
                subject.ctx.clip(to:Path(frame))
            }
            subject.robot(active,pose)
        }
        if age<Extraction.release && charge>0 {
            // Light streams off the moving cut in parallel, uneven lengths.
            let intensity=charge*(0.48+0.52*sequence.scan)
            for i in 0..<17 {
                let t=CGFloat((age*(1.9+Double(i%3)*0.46)+Double(i)*0.618).truncatingRemainder(dividingBy:1))
                let a=CGFloat(i-8)*0.063
                let h=z-t*t*(2.2+z)
                let length=(0.10+0.13*CGFloat(i%4))*(1-t)
                let color=i%4==0 ? white:ice
                line(color.opacity(intensity*Double(1-t)),i%3==0 ? 0.045:0.022,a,h,a,h-length)
            }
            glow(ice.opacity(charge),0,z,2.4,0.86)
            for side:CGFloat in [-1,1] {
                plate(ink(0x151d20),side*0.66,z,0.29,0.22,0.04)
                line(white,0.08,side*0.71,z,side*0.57,z)
            }
            line(ice.opacity(charge*0.67),0.17,-0.62,z,0.62,z)
            line(white.opacity(charge),0.061,-0.63,z,0.63,z)
        }
        if age>=Extraction.release && sequence.discharge<1 {
            let t=CGFloat(sequence.discharge)
            let height=headroom*min(1,t*5.4)
            let bottom=headroom*max(0,(t-0.44)/0.56)
            let w=1-t
            // The core leaves first. Outlying filaments trail the pulse.
            for i in -4...4 {
                let a=CGFloat(i)*0.12*w
                let h=max(0,bottom-0.45*CGFloat(abs(i)))
                line(ice.opacity(0.6*Double(w)),0.045,a,-h,a,-height)
            }
            line(ice.opacity(0.26),1.06*w,0,-bottom,0,-height)
            line(ice.opacity(0.60),0.56*w,0,-bottom,0,-height)
            line(white,0.27*w,0,-bottom,0,-height)
            glow(ice.opacity(Double(w)),0,-bottom,3.8,1.8)
        }
        let wave=clamp01((age-Extraction.release)/0.54)
        if wave>0 && wave<1 {
            let r=CGFloat(1-(1-wave)*(1-wave))
            ring(ice.opacity((1-wave)*(1-wave)),0.58+r*3.4,-0.06,0.066)
        }
    }
    func chip() {
        glow(warm,0,-0.54,1.5,2)
        poly(warm,0,-1.08,-0.32,-0.61,0,-0.12,0.32,-0.61)
        poly(ink(0xfff7ce),0,-1.08,-0.32,-0.61,0,-0.53)
        poly(ink(0xe97f1d),0,-0.53,0,-0.12,0.32,-0.61)
    }
}

extension Painter {
    // Instruments are drawn in tile coordinates so they remain attached
    // to the deck throughout a camera turn.
    func mark(_ camera:Camera,_ color:Color,_ width:CGFloat,_ ax:CGFloat,_ ay:CGFloat,_ bx:CGFloat,_ by:CGFloat) {
        let a=camera.a, b=camera.b
        line(color,width,a*ax+b*ay,(a*ay-b*ax)*camera.tilt,a*bx+b*by,(a*by-b*bx)*camera.tilt)
    }
    func resonator(_ camera:Camera,_ symbol:Character,_ live:Bool,_ paired:Bool,_ wave:CGFloat) {
        let light=symbol=="A" ? ice:(symbol=="C" ? warm:ink(0xcfafff))
        let color=light.opacity(live ? 1:0.73)
        floorPaint(camera,night,0.92)
        floorPaint(camera,color,0.81)
        floorPaint(camera,ink(0x252731),0.74)
        if symbol=="A" {
            ring(color,0.31,0,0.085)
        } else if symbol=="C" {
            for j:CGFloat in [-0.12,0.12] { mark(camera,color,0.095,-0.23,j,0.23,j) }
        } else {
            mark(camera,color,0.09,0,-0.26,-0.23,0.18)
            mark(camera,color,0.09,0,-0.26,0.23,0.18)
            mark(camera,color,0.09,-0.24,0.18,0.24,0.18)
        }
        if paired {
            glow(light,0,-0.14,1.64,1.05)
            ring(light,0.59+wave*0.07,-0.19-wave*0.11,0.055)
        }
    }
    func memory(_ camera:Camera,_ d:Cell,_ active:Bool) {
        let dx=CGFloat(d.x), dy=CGFloat(d.y)
        for side:CGFloat in [-1,1] {
            let x=dx*0.34+side*dy*0.2, y=dy*0.34-side*dx*0.2
            mark(camera,night,0.18,x,y,dx*0.56,dy*0.56)
            mark(camera,active ? ice:warm,0.10,x,y,dx*0.56,dy*0.56)
        }
    }
    func spindle(_ camera:Camera,_ time:Double,_ live:Bool) {
        let lamp=live ? ice:muted
        floorPaint(camera,night,0.94)
        ring(lamp,0.56,-0.02,0.046)
        slab(camera.corners(0.39),-0.43,0.44,ink(0x565854),ink(0x343632),night)
        ring(lamp,0.25,-0.45,0.065)
        let theta=live ? time*1.72:0
        let a=CGFloat(cos(theta)), b=CGFloat(sin(theta))
        for sign:CGFloat in [-1,1] {
            mark(camera,lamp,0.08,a*0.28+sign*b*0.10,b*0.28-sign*a*0.10,a*0.40-b*0.12,b*0.40+a*0.12)
        }
        if live { glow(ice,0,-0.44,0.8,0.54) }
    }
}
