import Foundation
import SwiftUI

struct Observatory:View {
    let time:Double
    let index:Int
    let angle:Double
    let surge:Double
    var body:some View {
        Canvas { context,size in
            let w=size.width, h=size.height
            let scale = min(w,h)/400
            let tint = [0xad181b,0xe5231b,0x96161a,0x82181b,0xbc2420,0x95151e,0x8e1115,0xbf2e1f,0x9c0e0e][index/4]
            let sky=Gradient(colors:[ink(0x0b0b0e),ink(0x301114),ink(tint),ink(0x471215),ink(0x0d0d10)])
            context.fill(Path(CGRect(origin:.zero,size:size)),with:.linearGradient(sky,startPoint:.zero,endPoint:CGPoint(x:0,y:h)))
            var brush=Painter(ctx:context,u:scale,x:w*0.50,y:h*0.5)
            let hue=ink(0xffb89b)
            // Suspended concrete piers, receding into illuminated haze.
            for i in 0...10 {
                let x=CGFloat(i)*w/9-w*0.055+CGFloat(sin(angle))*10*scale
                let base=h*CGFloat(0.26+Double(i*7%5)*0.051)
                let span=CGFloat(9+i%3*13)
                brush.x=x
                brush.y=base
                brush.poly(ink(0x0c0b10,0.42),-span,0,0,-span*0.42,span,0,span,h/scale,-span,h/scale)
                brush.poly(ink(0x110e11,0.32),0,-span*0.42,span,0,span,h/scale,0,h/scale)
                brush.line(hue.opacity(0.10),0.8,-span,0,0,-span*0.42)
                brush.line(hue.opacity(0.13),0.7,0,-span*0.42,0,125)
                for k in 0...2 { brush.dot(hue.opacity(0.48),-span*0.45,CGFloat(10+k*6),1.5,2.4) }
            }
            for side:CGFloat in [-1,1] {
                brush.x=w*(0.5+side*0.49)+CGFloat(sin(angle))*scale*6
                brush.y=h*(side>0 ? 0.30:0.23)
                brush.poly(ink(0x0e0d10,0.88),-34,-h/scale,34,-h/scale,34,0,0,18,-34,0)
                brush.line(ink(0xed3127,0.7),1.0,-17*side,-90,-17*side,6)
                brush.line(ink(0xffb1a3,0.7),1.0,-17*side,6,-17*side,17)
                for j in 0...2 {
                    let x = -side*CGFloat(3+j*5)
                    brush.line(ink(0x180f11),0.9,x,8,x,CGFloat(42+j*18))
                }
            }
            for i in 0...16 {
                let f=Double(i)
                brush.x=CGFloat((i*97+20)%400)/400*w+CGFloat(sin(f*83+time*0.18))*6
                brush.y=h*CGFloat(0.28+Double(i*37%47)/100)+CGFloat(sin(f*7+time*0.44))*9
                let r=CGFloat(2+i%4)
                brush.poly(ink(0x140e11,0.65),-r,-r*0.5,0,-r,r,-r*0.5,r,r,0,r*1.6,-r,r)
                brush.line(hue.opacity(0.3),0.8,-r,-r*0.5,0,-r)
            }
            for i in 0...36 {
                let f = Double(i)
                let px = CGFloat((i*179+5)%397)/397*w
                let py = (f*0.36-time*0.013).truncatingRemainder(dividingBy:1)
                let pulse=0.56+sin(time*1.6+f*72)*0.38
                let width=CGFloat(0.9+Double(i%3)*0.45)
                brush.x=px+scale*CGFloat(sin(time*0.28+f))*8
                brush.y=h*CGFloat(py-floor(py))
                brush.dot(hue.opacity(pulse),0,0,width,width)
            }
            if surge>0 { context.fill(Path(CGRect(origin:.zero,size:size)),with:.color(ice.opacity(0.13*surge))) }
        }.ignoresSafeArea().allowsHitTesting(false)
    }
}
