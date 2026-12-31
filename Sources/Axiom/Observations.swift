import Foundation
import SwiftUI

extension Painter {
    func circleLine(_ color:Color,_ a:CGFloat,_ b:CGFloat,_ r:CGFloat,_ width:CGFloat) {
        let bounds=CGRect(origin:at(a-r,b-r),size:CGSize(width:2*r*u,height:2*r*u))
        ctx.stroke(Path(ellipseIn:bounds),with:.color(color),lineWidth:width*u)
    }
    private func radial(_ tone:Color,_ inner:CGFloat,_ outer:CGFloat,_ a:Double,_ width:CGFloat) {
        let i=CGFloat(cos(a)),j=CGFloat(sin(a))
        line(tone,width,i*inner,j*inner,i*outer,j*outer)
    }

    func eclipse(_ state:Orrery,_ time:Double,_ finish:Double) {
        let copper=ink(0xa47c51),sun=ink(0xffcb71)
        let opening=CGFloat(eased(finish/1.26))
        let pulse=1-eased((time-state.lastLock)/0.67)
        let k=CGFloat(1+0.12*pulse)
        glow(sun,0,0,310,310)
        dot(ink(0x160f0c,0.68),0,1,362,362)
        circleLine(night,0,0,177,12)
        circleLine(copper,0,0,179,1.3)
        circleLine(sun,0,0,173,0.6)
        for i in 0..<72 {
            let a=Double(i)*Double.pi/36
            radial(i%6==0 ? sun:copper,i%6==0 ? 164:169,172,a,i%6==0 ? 2:1)
        }
        for i in 0...2 {
            let stopped=state.arrested(i)
            let r=CGFloat(Orrery.radius(i))
            let a=state.phase[i]
            let linked=state.gear.filter{$0==state.gear[i]}.count>1
            let pigment=stopped ? ice:(linked ? paper:sun)
            circleLine(night,0,0,r,9)
            circleLine(copper,0,0,r+4,0.8)
            circleLine(pigment.opacity(stopped ? 1:0.72),0,0,r,stopped ? 2.3:0.85)
            if stopped { circleLine(ice.opacity(0.13),0,0,r,33) }
            for j in 0..<12 {
                radial(pigment.opacity(0.75),r-4,r+4,a+Double(j)*Double.pi/6,1)
            }
            radial(pigment.opacity(linked ? 1:0.47),20,r,a,linked ? 2.2:1)
            if linked { radial(sun.opacity(0.14),12,r,a,11) }
        }
        // The aligned orbits uncover an eclipsed sun at the centre.
        let diameter=(58+opening*200)*k
        glow(sun,0,0,diameter*1.72,diameter*1.72)
        dot(ink(0xff9c36),0,0,diameter,diameter)
        dot(paper,0,0,diameter-4,diameter-4)
        dot(ink(0x180f11),-5*(1-opening),1,diameter-8,diameter-8)
        if finish>0 {
            for j in 0..<40 {
                let ray=Double(j)*2.399
                radial(sun.opacity(0.60),diameter/2,diameter/2+CGFloat(10+j%7*3)*opening,ray+time*0.15,0.85)
            }
        }
        for i in 0...2 {
            let r=CGFloat(Orrery.radius(i))
            let a=state.phase[i]
            let px=CGFloat(cos(a))*r,py=CGFloat(sin(a))*r
            let shade=state.arrested(i) ? ice:paper
            glow(shade,px,py,54,54)
            circleLine(shade,px,py,16,1.2)
            dot(night,px,py,29,29)
            dot(shade,px,py,25,25)
            dot(ink(0x39271f),px+3*CGFloat(cos(a)),py+3*CGFloat(sin(a)),20,20)
            dot(ink(0x100e11),px+4*CGFloat(cos(a)),py+4*CGFloat(sin(a)),17,17)
            if state.arrested(i) {
                for j:CGFloat in [-2,2] { line(ice,2,px+j,py-4,px+j,py+4) }
            }
        }
    }

    func capsule(_ state:Drive,_ t:Double,_ finish:Double) {
        let steel=ink(0x59585b),rim=ink(0xbdb6a9),black=ink(0x100f16)
        let level=CGFloat(state.hull/Drive.dock)
        let depart=CGFloat(eased((finish-0.65)/1.62))
        let lift=CGFloat(eased((finish-0.20)/0.51))
        let pilot=state.won ? ice:warm
        let height:CGFloat=85-171*level
        let top:CGFloat = -166
        // Laser gauge on the shaft wall. It stays fixed as the hull moves.
        for s:CGFloat in [-1,1] {
            let a=s*109
            line(black,9,a,-222,a,256)
            line(steel,2,a-2,-222,a-2,256)
            for i in 0...30 {
                let b=CGFloat(i)*10-143
                let color = b<height ? rim.opacity(0.56):ice
                line(color,1.3,a-s*7,b,a-s*(i%5==0 ? 20:12),b)
            }
            let x=s*(76+lift*72)
            poly(black,x,top-18,s*209,top-18,s*209,top+22,x,top+22,x-s*28,top+4)
            plate(steel,x+s*18,top+2,46,24,4)
            line(rim,2,x-s*14,top-4,s*200,top-4)
            line(pilot,4,x-s*18,top+3,x+s*32,top+3)
            for i in 0..<5 {
                let b=x+s*CGFloat(i*6)
                line(black,2,b,top+8,b+s*3,top+13)
            }
            line(black,2,s*77,top-11,s*145,-310)
            glow(pilot,x,top,82,39)
            line(ice,1,a-s*10,height,s*44,height)
            dot(ice,a,height,5,5)
        }
        line(pilot.opacity(0.48),1.2,-64,top,64,top)
        var v=self
        v.y+=u*(height-460*depart)
        v.glow(ink(0xff9139),0,0,147,227)
        v.plate(black,0,1,94,165,21)
        v.plate(rim,0,-1,88,157,18)
        v.plate(steel,0,0,82,152,16)
        v.plate(black,0,0,67,144,14)
        v.plate(ink(0x31282a),0,0,52,136,9)
        for s:CGFloat in [-1,1] {
            let a=s*38
            v.line(rim,2,a,-53,a,53)
            v.line(black,2,a+2,-52,a+2,52)
            v.line(ink(0x83736b),3,s*18,-56,s*18,56)
            v.line(rim,0.8,s*18-1,-56,s*18-1,56)
            for j in 0..<7 {
                let b=CGFloat(j*15-45)
                v.dot(black,a,b,4,4)
                v.dot(rim,a,b-1,2.4,2.4)
            }
            v.plate(black,0,s*74,52,11,3)
            v.line(pilot,2.4,-17,s*74,17,s*74)
            v.glow(pilot,0,s*74,49,21)
        }
        let b=CGFloat(state.piston*0.76)
        v.plate(black,0,b,61,44,6)
        v.plate(ink(0xb55727),0,b,57,38,5)
        v.plate(ink(0xe98939),0,b-2,54,29,3)
        for s:CGFloat in [-1,1] {
            for j in 0...2 {
                let a=CGFloat(6*j-10)
                v.line(black,2.8,s*16,b+a,0,b+a+6)
            }
            v.line(paper,1.3,s*24,b-14,s*24,b+10)
        }
        v.line(ink(0xffdc9e),2,-24,b-16,24,b-16)
        if state.won {
            glow(paper.opacity(0.76),0,top,155*lift,180*lift)
            for i in 0..<28 {
                let px=CGFloat((i*93)%147-73)
                let y=CGFloat((t*0.8+Double(i)*0.314).truncatingRemainder(dividingBy:1))
                line(paper.opacity(Double(1-y)),0.9,px,top+y*215,px,top+y*198)
            }
        }
    }
}
