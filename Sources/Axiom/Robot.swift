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
    func robot(_ active:Bool, _ pose:Stance) {
        let lamp = pose.alert > 0.3 ? ink(0xff9370) : (active ? ice:ink(0x75e2ff))
        let trim = ink(0x101b2c)
        let steel = ink(0x96afc6)
        let breath = CGFloat(sin(pose.time*2.35))
        let f = pose.facing
        let lean = f*0.085 + pose.stride*0.035
        let settle = pose.impact*0.15 + pose.brace*0.07
        let shoulder = -0.56 + breath*0.025 + settle
        let head = shoulder - 0.72 + breath*0.022 + abs(pose.stride)*0.035
        // The two feet have disjoint swing phases. The supporting foot stays down.
        for side:CGFloat in [-1,1] {
            let swing = max(0,pose.stride*side)
            let reach = CGFloat(sin(4*Double.pi*Double(pose.stepPhase)))*swing
            let foot = side*0.236 - reach*0.17 + side*pose.fall*0.15
            let heel = -0.045 - swing*0.19 + side*pose.fall*0.10
            line(trim,0.19,side*0.17+lean,shoulder+0.07,foot,heel)
            dot(trim,foot,heel,0.43,0.33)
            dot(steel,foot,heel-0.045,0.355,0.21)
            dot(paper,foot+f*0.05,heel-0.085,0.24,0.115)
            let wrist = lean+side*(0.47+pose.fall*0.23)-side*pose.stride*0.145+f*pose.brace*0.21
            let handY = shoulder+0.18-side*pose.stride*0.12-pose.fall*0.46-pose.brace*0.13+side*breath*0.026
            line(trim,0.22,lean+side*0.31,shoulder-0.04,wrist,handY)
            dot(trim,wrist,handY,0.30,0.36)
            dot(paper,wrist,handY-0.055,0.235,0.245)
        }
        dot(trim,lean,shoulder,0.84,0.78)
        dot(paper,lean,shoulder,0.73,0.65)
        dot(trim,lean+f*0.08,shoulder+0.075,0.27,0.24)
        dot(lamp,lean+f*0.08,shoulder+0.075,0.16,0.14)
        let hx = lean + 0.085*f
        let antenna = hx-0.32+0.07*CGFloat(sin(pose.time*3.4))-pose.stride*0.13
        line(trim,0.085,hx-0.18,head-0.32,antenna,head-0.76)
        dot(lamp,antenna,head-0.76,0.19,0.19)
        glow(lamp,antenna,head-0.76,0.72+breath*0.17,0.72+breath*0.17)
        dot(trim,hx,head,1.42,1.18)
        dot(ink(0xb3cce4),hx,head-0.038,1.33,1.07)
        dot(paper,hx-0.04,head-0.1,1.26,0.94)
        let visor = hx+0.165*f
        let visorY = head+0.042+0.055*CGFloat(sin(pose.time*1.41))
        dot(trim,visor,visorY,1.085,0.69)
        let phase = pose.time.truncatingRemainder(dividingBy:5.7)
        let blink = min(1,min(abs(phase-1.1),abs(phase-4.9))/0.115)
        for side:CGFloat in [-1,1] {
            let lens = visor+side*0.19 + f*0.105
            dot(lamp,lens,visorY,0.119,0.039+CGFloat(blink)*0.23)
            dot(paper,lens,visorY-0.04*CGFloat(blink),0.047,0.08*CGFloat(blink))
        }
        glow(lamp,visor,visorY,1.05,0.67)
    }
}
