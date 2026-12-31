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
        facing = heading*drive + scan*0.52
    }
}

extension Painter {
    // Chamfered sheet-metal plates, in local tile coordinates.
    func plate(_ c:Color,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ r:CGFloat) {
        let l=x-w/2, b=y+h/2, a=x+w/2, t=y-h/2
        poly(c,l+r,t,a-r,t,a,t+r,a,b-r,a-r,b,l+r,b,l,b-r,l,t+r)
    }
    func robot(_ active:Bool, _ pose:Stance) {
        let casing=ink(0xe4dfd0), shadow=ink(0x958e83), frame=ink(0x171719)
        let signal=active ? ink(0xff3d22):ink(0xffac47)
        let steel=ink(0x555255)
        let breath=CGFloat(sin(pose.time*2.35))
        let f=pose.facing
        let lean=f*0.10+pose.stride*0.04
        let settle=pose.impact*0.17+pose.brace*0.09
        let shoulder:CGFloat = -0.91+breath*0.016+settle
        let head=shoulder-0.665+breath*0.016
        for side:CGFloat in [-1,1] {
            let swing=max(0,pose.stride*side)
            let reach=CGFloat(sin(4*Double.pi*Double(pose.stepPhase)))*swing
            let foot=side*0.215-reach*0.16+side*pose.fall*0.14
            let heel = -0.10-swing*0.18+side*pose.fall*0.1
            let knee=foot+f*0.09
            line(frame,0.23,lean+side*0.145,shoulder+0.25,knee,heel-0.26)
            line(steel,0.17,knee,heel-0.28,foot,heel)
            plate(frame,foot,heel,0.36,0.23,0.05)
            plate(shadow,foot,heel-0.04,0.275,0.11,0.02)
            plate(casing,knee,heel-0.25,0.205,0.23,0.04)
            let wrist=lean+side*(0.49+pose.fall*0.23)-side*pose.stride*0.14+f*pose.brace*0.22
            let handY=shoulder+0.37-side*pose.stride*0.17-pose.fall*0.57-pose.brace*0.24+side*breath*0.025
            let arm=lean+side*0.41
            line(frame,0.215,arm,shoulder,wrist,handY)
            line(steel,0.115,arm,shoulder,wrist,handY)
            plate(frame,wrist,handY,0.25,0.29,0.05)
            plate(shadow,wrist,handY-0.06,0.19,0.11,0.022)
            plate(frame,arm,shoulder,0.31,0.35,0.07)
            plate(side<0 ? ink(0xdf3726):casing,arm,shoulder-0.04,0.246,0.24,0.04)
        }
        let y=shoulder+0.12
        plate(frame,lean,y,0.72,0.75,0.15)
        plate(shadow,lean,y-0.03,0.64,0.55,0.10)
        plate(casing,lean-0.03,y-0.075,0.56,0.46,0.09)
        plate(frame,lean,y-0.04,0.39,0.24,0.03)
        for k in -1...1 {
            let x=lean+CGFloat(k)*0.094
            line(active ? signal:steel,0.055,x-0.02,y+0.02,x+0.02,y-0.10)
        }
        let hx=lean+f*0.12, lens=hx+f*0.11
        plate(frame,hx,head,1.08,0.87,0.18)
        plate(shadow,hx,head-0.045,0.987,0.73,0.15)
        plate(casing,hx-0.035,head-0.092,0.89,0.61,0.13)
        line(paper,0.04,hx-0.32,head-0.36,hx+0.26,head-0.36)
        plate(ink(0xce3121),hx-0.18,head-0.30,0.108,0.17,0.01)
        plate(frame,lens,head+0.048,0.87,0.34,0.072)
        let eye=lens+0.11*f
        let blink=min(1,abs(pose.time.truncatingRemainder(dividingBy:5.1)-2.4)/0.12)
        let slit=0.025+0.078*CGFloat(blink)
        plate(pose.alert>0 ? ink(0xff3722):signal,eye,head+0.04,0.525,slit,0.01)
        line(paper,0.028,eye-0.18,head+0.03,eye+0.14,head+0.03)
        glow(signal,eye,head+0.045,1.02,0.46)
    }
}
