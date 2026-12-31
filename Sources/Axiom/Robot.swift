import Foundation
import SwiftUI

// A stance is expressed in tile units. The ground contact is the origin.
struct Stance {
    let time: Double
    let facing: CGFloat
    let drive: CGFloat
    let stride: CGFloat
    let stepPhase: CGFloat
    let brace: CGFloat
    let fall: CGFloat
    let impact: CGFloat
    let scan: CGFloat
    let alert: CGFloat

    init(time:Double, progress:Double, heading:CGFloat, walking:Bool,
         pushing:Bool, drop:CGFloat, impact:CGFloat, alert:CGFloat) {
        self.time = time
        let cycle = progress * Double.pi
        drive = CGFloat(sin(cycle))
        stride = walking ? CGFloat(sin(2*cycle)):0
        stepPhase = walking ? CGFloat(progress):0
        brace = pushing ? drive:0
        self.fall = drop
        self.impact = impact
        self.alert = alert
        // Short, irregular glances separated by long holds.
        let glance = time.truncatingRemainder(dividingBy:8.6)
        let left = eased((glance-1.6)/0.38)-eased((glance-3.1)/0.6)
        let right = eased((glance-5.8)/0.42)-eased((glance-6.65)/0.32)
        scan = CGFloat(right-left)*(1-drive)
        facing = heading*max(drive,drop) + scan*0.52*(1-drop)
    }
}

extension Painter {
    // Chamfered sheet-metal plates, in local tile coordinates.
    func plate(_ c:Color,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ r:CGFloat) {
        let l=x-w/2, b=y+h/2, a=x+w/2, t=y-h/2
        poly(c,l+r,t,a-r,t,a,t+r,a,b-r,a-r,b,l+r,b,l,b-r,l,t+r)
    }
    func robot(_ active:Bool, _ pose:Stance) {
        let graphite=ink(0x12171a), gunmetal=ink(0x394147), alloy=ink(0x808481)
        let shell=ink(0xc5c5b7), edge=ink(0xfff9df), rim=ink(0xb7432c)
        let signal=active ? ice:ink(0xff7139)
        let f=pose.facing
        let lean=(0.135+pose.fall*0.09)*f+pose.stride*0.026
        let load=pose.impact*0.26+pose.brace*0.095
        let shoulder:CGFloat = -1.32+load+CGFloat(sin(pose.time*2.35))*0.012
        let waist:CGFloat = -0.85+load
        // Telescoping lower legs. One foot stays planted during weight transfer.
        for side:CGFloat in [-1,1] {
            let swing=max(0,pose.stride*side)
            let heel = -0.095-0.155*swing-pose.fall*(0.14-0.11*side*f)
            let foot=side*0.205+side*pose.fall*0.12+0.105*pose.stride*side
            let knee=foot+0.09*f-0.048*side+0.12*side*pose.impact+0.11*pose.fall*f
            let joint=waist*0.55-0.04-swing*0.075-pose.fall*0.14
            let hip=lean*0.48+0.125*side
            line(graphite,0.205,hip,waist,knee,joint)
            line(alloy,0.066,hip-0.04,waist,knee-0.04,joint)
            line(graphite,0.146,knee,joint,foot,heel)
            line(shell,0.045,knee-0.035,joint,foot-0.035,heel)
            plate(graphite,foot,heel,0.30,0.18,0.045)
            line(alloy,0.04,foot-0.105,heel-0.05,foot+0.05,heel-0.05)
            plate(gunmetal,knee,joint,0.222,0.26,0.044)
            plate(side<0 ? shell:alloy,knee-0.025,joint-0.024,0.164,0.165,0.024)
        }
        plate(graphite,lean*0.5,waist,0.49,0.245,0.065)
        line(alloy,0.044,lean*0.5-0.17,waist,lean*0.5+0.12,waist)
        // Counterweight pack, aerial and exposed shoulder couplings.
        var body=self
        body.x+=lean*u
        body.y+=shoulder*u
        body.line(graphite,0.041,-0.312,0,-0.312,-0.605)
        body.plate(graphite,0,0.04,0.79,0.62,0.073)
        body.line(rim,0.043,0.37,-0.18,0.37,0.25)
        for side:CGFloat in [-1,1] {
            let elbow=side*(0.479+pose.fall*0.18)+0.06*f
            let bend=0.27-pose.fall*(0.22+side*f*0.1)
            let wrist=side*(0.422+pose.fall*0.21)+pose.brace*0.21*f-side*0.08*pose.stride
            let hand:CGFloat=0.56-side*pose.stride*0.143-pose.fall*(0.38+side*f*0.22)-pose.brace*0.27
            body.line(graphite,0.158,side*0.39,0,elbow,bend)
            body.line(graphite,0.19,elbow,bend,wrist,hand)
            body.line(side<0 ? alloy:gunmetal,0.109,elbow,bend,wrist,hand)
            body.plate(graphite,wrist,hand,0.204,0.207,0.046)
            body.line(alloy,0.035,wrist-0.066,hand,wrist+0.03,hand)
            let arm=side*0.393
            body.plate(gunmetal,arm,-0.005,0.253,0.297,0.05)
            body.plate(side<0 ? shell:alloy,arm-0.013,-0.053,0.224,0.19,0.041)
            body.line(side<0 ? edge:rim,0.038,arm-0.08,-0.13,arm+0.073,-0.13)
        }
        // Sloping breastplate with a recessed central seam and a red ID band.
        body.poly(gunmetal,-0.29,-0.12,0.28,-0.12,0.22,0.34,0,0.425,-0.20,0.34)
        body.poly(shell,-0.29,-0.12,-0.01,-0.08,-0.01,0.30,-0.195,0.24)
        body.poly(alloy,0.016,-0.08,0.27,-0.12,0.20,0.24,0.016,0.30)
        body.line(edge,0.028,-0.29,-0.12,0,-0.08)
        body.line(ink(0xa32a1d),0.065,-0.173,-0.09,-0.129,0.235)
        body.line(graphite,0.05,0.058,0.14,0.177,0.104)
        body.line(signal,0.033,0.064,0.135,0.146,0.11)
        // A low optical turret pivots independently of the chest.
        let hx=0.085*f
        let glass=hx+0.063*f
        body.plate(graphite,hx,-0.317,0.493,0.46,0.085)
        body.poly(shell,hx-0.244,-0.384,hx-0.17,-0.538,hx+0.106,-0.558,hx+0.213,-0.438,hx+0.14,-0.41)
        body.poly(alloy,hx+0.108,-0.554,hx+0.22,-0.466,hx+0.22,-0.207,hx+0.117,-0.181,hx+0.14,-0.41)
        body.line(edge,0.025,hx-0.16,-0.528,hx+0.107,-0.549)
        body.plate(ink(0x06090b),glass,-0.305,0.386,0.17,0.03)
        let optic=pose.alert>0 ? ink(0xff2814):signal
        body.line(optic,0.062,glass-0.135,-0.31,glass+0.094,-0.333)
        body.line(edge,0.029,glass-0.103,-0.32,glass+0.017,-0.333)
        body.glow(optic,glass,-0.32,0.65,0.30)
    }
}

extension Painter {
    // Brass grit skips out from the two contact patches. Specks stay
    // inside the landing tile, and settle under the robot's weight.
    func landingDust(_ camera:Camera,_ age:Double,_ weight:CGFloat) {
        guard age>0 && age<1 else { return }
        let t=CGFloat(age)
        for k in 0..<12 {
            let angle=CGFloat(k)*2.399
            let speed=CGFloat(3+k%4)*0.043
            let radius=0.16+speed*t*(2-t)
            let x=cos(angle)*radius, y=sin(angle)*radius
            let lift=weight*t*(1-t)*CGFloat(k%3+1)*0.26
            let size=CGFloat(2+k%3)*0.023*(1-t)
            dot(ink(k%3==0 ? 0xf0d4ad:0x383c3d,0.84*(1-age)),camera.a*x+camera.b*y,
                camera.depthAt(x,y)*camera.tilt-lift,size,size*0.7)
        }
    }
}
