import SwiftUI
import Foundation

// Distance along a single line of impact drives the projectile, the instant
// each barrier breaks, and the hand-off between colliding cubes.
struct Shot {
    let source:Cell
    let direction:Cell
    let distance:Double
    let position:Double
    let progress:Double

    init?(_ old:Run,_ new:Run,_ t:Double) {
        guard old.bot==new.bot, old.cubes != new.cubes,
              let i=old.cubes.indices.first(where:{old.cubes[$0] != new.cubes[$0]}) else { return nil }
        let delta=new.cubes[i]-old.cubes[i]
        let d=Cell(delta.x.signum(),delta.y.signum())
        source=old.bot+d
        direction=d
        var length=1
        for j in old.cubes.indices where old.cubes[j] != new.cubes[j] {
            let v=new.cubes[j]-(old.bot+d)
            length=max(length,v.x*d.x+v.y*d.y)
        }
        distance=Double(length)
        progress=clamp01((t-0.09)/0.70)
        position=Double(length)*progress
    }
    func offset(_ p:Cell) -> Double {
        let v=p-source
        return Double(v.x*direction.x+v.y*direction.y)
    }
    func travel(_ a:Cell,_ b:Cell) -> CGFloat {
        CGFloat(clamp01((position-offset(a))/max(1,offset(b)-offset(a))))
    }
}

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

    func pathLights(_ camera:Camera,_ start:Cell,_ end:Cell,_ caught:Bool,_ time:Double) {
        let a=camera.center(start), b=camera.center(end)
        let dx=(b.x-a.x)/u, dy=(b.y-a.y)/u
        let color=caught ? warm:ink(0xff463d)
        for k in 0..<8 {
            let t=CGFloat((Double(k)+time*2.7).truncatingRemainder(dividingBy:8)/8)
            let x=dx*t, y=dy*t-0.72-0.85*4*t*(1-t)
            dot(color,x,y,0.11,0.11)
        }
        ring(color,0.83,0,0.05)
    }
}
