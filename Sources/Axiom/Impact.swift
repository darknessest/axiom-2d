import SwiftUI
import Foundation

extension Painter {
    func rubble() {
        for j in 0..<7 {
            let x=CGFloat((j*11)%7-3)*0.15
            let y=CGFloat((j*7)%5-2)*0.08
            let w=CGFloat(2+j%3)*0.038
            poly(ink(0x464044),x-w,y,x+0.03,y-w*0.6,x+w,y+0.02,x,y+w*0.55)
            line(ink(0xc5bbb1),0.023,x-w,y,x+0.03,y-w*0.6)
        }
    }

    func burst(_ age:Double,_ dx:CGFloat,_ dy:CGFloat) {
        guard age>=0 && age<1 else { return }
        let t=CGFloat(age)
        glow(warm.opacity(1-age),0,-0.5,2.4*(1-t),1.7*(1-t))
        for k in 0..<16 {
            let a=Double(k)*2.399
            let s=CGFloat(3+k%5)*0.4
            let x=(dx*1.35+s*CGFloat(cos(a)))*t
            let y = -0.5+(dy*1.35+s*0.56*CGFloat(sin(a)))*t-4*t*(1-t)+t*t*1.3
            let w=(1-t)*CGFloat(2+k%4)*0.052
            let color=k%3==0 ? warm:ink(k%2==0 ? 0x383335:0xbcb2a7)
            poly(color.opacity(1-age*age),x-w,y,x,y-w,x+w,y+w*0.6,x-w*0.6,y+w)
            line(paper.opacity(1-age),w*0.17,x-w,y,x,y-w)
        }
    }

    func lock(_ color:Color,_ extent:CGFloat,_ z:CGFloat) {
        for a:CGFloat in [-1,1] {
            for b:CGFloat in [-1,1] {
                let x=a*extent, y=b*extent*0.52+z
                line(color,0.055,x,y,x-a*0.21,y)
                line(color,0.055,x,y,x,y-b*0.14)
            }
        }
    }
}
