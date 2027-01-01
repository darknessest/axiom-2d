import Foundation
#if !AXIOM_TEST
import SwiftUI
#endif

// The two panes remember their own impact. Capturing the second impact
// produces a reflected shaft, where the image can strike the original.
struct Fracture {
    let stage:Int
    private var age=0.0
    private var contact:TouchPoint?
    private var start:TouchPoint?
    private var offset=0.0
    private var hand = -1
    private var flash = -8.0
    private var ending = -1.0
    private var pending:Cue?

    private var glass=[0.0,0.0]
    private var caught=[false,false]
    private var swing:Double { 0.925*sin(2.35*age) }

    private var arm=[0.0,0.0]
    private var speed=[0.0,0.0]
    private var moving=[false,false]
    private var rhythm:Bool {
        guard hand>=0 else { return false }
        let other=1-hand
        return arm[hand]*arm[other] < -0.37 && abs(speed[other])<2.1
    }

    private var turn=0.0
    private var inverted=false
    private var strain=0.0
    private var fallVelocity=0.0

    init(stage:Int) { self.stage=stage }

    private var burst:Double { ending<0 ? 0:clamp01((age-ending)/0.88) }
    var won:Bool { burst>=1 }
    var energy:Double {
        if ending>=0 { return 1 }
        switch stage {
        case 1:return (glass[0]+glass[1])*0.5
        case 2:return clamp01((abs(speed[0])+abs(speed[1]))/7+0.12)
        default:return 0.5*abs(turn)/Double.pi+0.5*strain
        }
    }

    var title:String {
        switch stage {
        case 1:return "Backscatter"
        case 2:return "Counterstrike"
        default:return "The Falling Sky"
        }
    }
    var discovery:String {
        switch stage {
        case 1:return "Glass remembers its future."
        case 2:return "The image struck the original."
        default:return "The sky fell through the floor."
        }
    }
    var note:String {
        switch stage {
        case 1:return "Pull upward on one side to reverse time for the broken glass. Hold the pane up until the hammer seals it, then repeat on the other side."
        case 2:return "Pull the upper bell far to one side and let go. Draw the lower reflection the other way and release when the upper bell returns to its starting side."
        default:return "Turn the whole shaft half a circle around the crack. Lift, pull the inverted skyline down against gravity, then release to send the two cities through each other."
        }
    }
    var instruction:String {
        if ending>=0 { return discovery }
        switch stage {
        case 1:
            if hand>=0 {
                if caught[hand] { return "Lift and rewind the other side" }
                if glass[hand]>=0.94 { return "Hold for the next impact" }
            }
            if caught[0] { return "Pull the right pane up through time" }
            if caught[1] { return "Pull the left pane up through time" }
            return "Pull upward where the glass fell"
        case 2:
            if hand>=0 {
                if !moving[1-hand] { return abs(arm[hand])>0.75 ? "Release the bell":"Pull farther sideways" }
                if abs(arm[hand])<0.7 { return "Draw the reflection out to the side" }
                if rhythm { return "Release now" }
                return arm[hand]<0 ? "Release at the other bell’s right peak":"Release at the other bell’s left peak"
            }
            if moving[0] && moving[1] { return "Make them cross in opposite directions" }
            if moving[0] { return "Pull the lower bell the other way" }
            if moving[1] { return "Pull the upper bell the other way" }
            return "Pull either bell sideways and release"
        default:
            if !inverted { return "Turn the skyline upside down" }
            if hand==0 { return "Lift to let gravity reverse" }
            return strain>0.86 ? "Release the sky":"Pull the inverted sky down"
        }
    }

    mutating func touch(_ p:TouchPoint) {
        guard ending<0 else { return }
        if contact==nil {
            start=p
            switch stage {
            case 1:
                hand=p.x<0 ? 0:1
                offset=glass[hand]
            case 2:
                hand=p.y<0 ? 0:1
                offset=arm[hand]
                speed[hand]=0
                moving[hand]=false
            default:
                hand=inverted ? 1:0
                offset=strain
                fallVelocity=0
            }
        }
        let old=contact
        contact=p
        guard let origin=start, hand>=0 else { return }
        switch stage {
        case 1:
            if !caught[hand] { glass[hand]=clamp01(offset+(origin.y-p.y)/150) }
        case 2:
            arm[hand]=max(-1.13,min(1.13,offset+(p.x-origin.x)/112))
        default:
            if hand==1 {
                strain=clamp01(offset+(p.y-origin.y)/144)
            } else if !inverted, let last=old {
                // Use the signed angle of successive vectors. A straight
                // swipe across the axle cannot rotate the world by pi.
                let dot=last.x*p.x+last.y*p.y
                let cross=last.x*p.y-last.y*p.x
                if dot>900 {
                    turn+=atan2(cross,dot)
                    if abs(turn)>Double.pi-0.18 {
                        turn=turn<0 ? -Double.pi:Double.pi
                        inverted=true
                        flash=age
                        pending = .shield
                    }
                }
            }
        }
    }

    mutating func lift() {
        guard hand>=0 else { return }
        if ending<0 {
            if stage==2 {
                moving[hand]=abs(arm[hand])>0.2
                if moving[hand] { pending = .drag }
            }
            if stage==3 && hand==1 && strain>0.86 {
                ending=age
                pending = .drop
            }
        }
        hand = -1
        contact=nil
        start=nil
    }

    mutating func step(_ dt:Double) -> Cue? {
        age+=dt
        let cue=pending
        pending=nil
        if ending>=0 { return cue }
        switch stage {
        case 1:
            let side=swing<0 ? 0:1
            for i in 0...1 where !caught[i] && hand != i {
                glass[i]=max(0,glass[i]-dt*0.68)
            }
            if !caught[side] && glass[side]>=0.94 && abs(swing)>=0.87 {
                caught[side]=true
                glass[side]=1
                flash=age
                if caught[0] && caught[1] { ending=age }
                return .clamp
            }
        case 2:
            // Negative damping sustains the previous stroke while the
            // player works the other bell. The membrane couples the two
            // shafts only near opposed phase, easing small timing errors.
            let both=moving[0] && moving[1]
            let lean=arm[0]+arm[1], drift=speed[0]+speed[1]
            let linked=both && abs(lean)<0.68 && abs(drift)<2.8
            let transfer=linked ? -2.5*lean-0.9*drift:0
            for i in 0...1 where moving[i] {
                let v=speed[i], a=arm[i]
                let work=v*v/2+12*(1-cos(a))
                speed[i]+=dt*(-12*sin(a)+0.4*(1-work/6.2)*v+transfer)
                arm[i]+=speed[i]*dt
            }
            // Tangency and opposing angular velocities are both required.
            // Two co-moving bobs leave the surface undisturbed.
            let dx=110*(sin(arm[0])-sin(arm[1]))
            let dy=248-110*(cos(arm[0])+cos(arm[1]))
            if both && dx*dx+dy*dy<39*39 && speed[0]*speed[1] < -3.2 {
                ending=age
                return .crush
            }
        default:
            if hand<0 {
                fallVelocity-=(strain*95+fallVelocity*11)*dt
                strain=clamp01(strain+fallVelocity*dt)
                if strain==0 { fallVelocity=0 }
            }
        }
        return cue
    }
}

#if !AXIOM_TEST
extension Fracture {
    func draw(_ p:Painter) {
        switch stage {
        case 1:reassembly(p)
        case 2:reflection(p)
        default:skyline(p)
        }
    }

    private func reassembly(_ p:Painter) {
        let c=CGFloat(1-0.18*eased(burst))
        var hammer=p
        hammer.u*=c
        hammer.y-=p.u*CGFloat(39*eased(burst))
        hammer.hammer(swing,2.17*cos(2.35*age),0.34,4,4,age,false)
        for i in 0...1 {
            let side:CGFloat=i==0 ? -1:1
            let value=glass[i]
            let lamp=caught[i] ? ice:ink(0xa6eaff)
            if value>0 {
                let v=CGFloat(value)
                p.line(lamp.opacity(0.13),9,side*168,152,side*168,152-v*202)
                p.glow(lamp.opacity(value*0.68),side*168,152-v*202,68,65)
            }
            if caught[i] {
                let x=side*168
                let beat=1-eased((age-flash)/0.42)
                p.line(ink(0x115e61),18,x,-51,x,88)
                p.line(lamp,2.5,x-side*9,-51,x-side*9,88)
                p.line(lamp.opacity(0.6),1,x+side*9,-51,x+side*9,88)
                for k in 0..<7 {
                    let yy=CGFloat(k*20-46)
                    p.line(lamp.opacity(0.56),1,x-9,yy,x+9,yy+12)
                }
                p.glow(lamp.opacity(beat),x,0,180,216)
                p.dot(lamp,x,18,8,8)
                continue
            }
            // The inverted ballistic paths have different flight times.
            // At full rewind all the triangles meet at their shared edges.
            for k in 0..<14 {
                let d=Double(k)
                let q=1-clamp01((value-0.10*sin(d*50)*value)/0.9)
                let f=CGFloat(q)
                let spin=CGFloat(sin(d*43)*q*4.8)
                let cx=side*(168-f*CGFloat(17+(k*7)%41))
                let y=CGFloat(k/2*20-42)
                let base=CGFloat(127+(k*17)%42)
                let cy=y+(base-y)*f*f-95*f*(1-f)
                let sign:CGFloat=k%2==0 ? 1:-1
                let a=cos(spin)*sign, b=sin(spin)*sign
                let x0=cx-9*a+10*b, y0=cy-9*b-10*a
                let x1=cx+9*a+10*b, y1=cy+9*b-10*a
                let x2=cx-9*a-10*b, y2=cy-9*b+10*a
                p.poly(ink(k%2==0 ? 0x428496:0x295664),x0,y0,x1,y1,x2,y2)
                p.line(lamp,1,x0,y0,x2,y2)
            }
            let at=CGFloat(146-158*value)
            let x=side*108
            let pulse=CGFloat(sin(age*3))*4
            if value<0.94 {
                p.line(lamp,1.8,x-6,at+pulse,x,at+pulse-6)
                p.line(lamp,1.8,x+6,at+pulse,x,at+pulse-6)
                p.line(lamp.opacity(0.45),1,x,at+pulse-4,x,at+pulse+13)
            } else {
                p.glow(paper,side*149,-14,50,53)
            }
        }
        if burst>0 {
            let w=CGFloat(166*(1-eased(burst*1.5)))
            p.line(ice,2,-168,0,-w,0)
            p.line(ice,2,168,0,w,0)
            p.glow(ice,0,0,340,CGFloat(100*burst))
        }
    }

    private func reflection(_ p:Painter) {
        let f=CGFloat(eased(burst))
        for i in 0...1 {
            let v:CGFloat=i==0 ? 1:-1
            let lamp=i==0 ? ink(0xff9a52):ice
            let bearing = -v*(124+94*f)
            let coil=arm[i]*Double(1-f)
            let a=CGFloat(sin(coil)), b=CGFloat(cos(coil))
            let x=a*110,y=bearing+v*b*110
            let active=hand==i
            let polished=ink(i==0 ? 0xd1b7a3:0x9ac4c3)
            let iron=ink(i==0 ? 0x534341:0x264347)
            // The undercroft has the same architecture as the upper
            // bearing. Light takes on the colour of the mirrored half.
            for side:CGFloat in [-1,1] {
                let h=side*161
                p.line(night,20,h,bearing-v*10,h,0)
                p.line(iron,8,h,bearing-v*10,h,0)
                p.line(lamp,1,h-side*5,bearing-v*10,h-side*5,0)
                p.line(night,10,h,bearing,0,bearing-v*25)
                p.line(polished,1,h,bearing-v*4,0,bearing-v*29)
                p.line(night,4,side*20,bearing-v*4,h,bearing-v*119)
                p.line(iron,1,side*20,bearing-v*4,h,bearing-v*119)
                p.plate(night,h,bearing,40,33,6)
                p.line(lamp,2,h-12,bearing,h+12,bearing)
                p.dot(lamp,h,bearing+v*73,3,7)
            }
            var arc=Path()
            for k in -14...14 {
                let angle=CGFloat(k)*0.084
                let pt=p.at(110*sin(angle),bearing+v*110*cos(angle))
                if k == -14 { arc.move(to:pt) } else { arc.addLine(to:pt) }
            }
            p.ctx.stroke(arc,with:.color(lamp.opacity(active ? 0.9:0.34)),lineWidth:p.u*1.2)
            for s:CGFloat in [-1,1] {
                let x0=s*b*11, y0=bearing-s*v*a*11
                let x1=x+s*b*6, y1=y-s*v*a*6
                p.line(night,7,x0,y0,x1,y1)
                p.line(polished,1,x0,y0,x1,y1)
            }
            p.line(night,10,0,bearing,x,y)
            p.line(iron,6,0,bearing,x,y)
            p.line(lamp,1,0,bearing,x,y)
            for m:CGFloat in [0.35,0.78] {
                let px=x*m,py=bearing+(y-bearing)*m
                p.line(night,10,px-b*11,py+v*a*11,px+b*11,py-v*a*11)
                p.line(polished,1,px-b*11,py+v*a*11,px+b*11,py-v*a*11)
            }
            p.dot(night,0,bearing,56,56)
            p.dot(iron,0,bearing,49,49)
            p.circleLine(polished,0,bearing,22,1)
            p.dot(night,0,bearing,30,30)
            p.circleLine(lamp,0,bearing,11,2)
            p.dot(lamp,0,bearing,7,7)
            p.dot(night,x,y,39,39)
            p.dot(polished,x,y,35,35)
            p.dot(night,x,y,31,31)
            p.circleLine(lamp,x,y,12,2)
            p.dot(lamp,x,y,15,15)
            p.dot(paper,x,y,9,9)
            p.glow(lamp,x,y,67,67)
            if active {
                p.circleLine(rhythm ? paper:lamp,x,y,26,2)
                if rhythm { p.glow(paper,x,y,119,119) }
            }
        }
        if burst==0 {
            p.line(ink(0xa4ecff,0.19),12,-166,0,166,0)
            p.line(paper,1.3,-166,0,166,0)
        } else {
            for i in 0..<21 {
                let a=CGFloat(i)*2.399
                let r=f*CGFloat(86+(i*11)%112)
                let x=cos(a)*r,y=sin(a)*r
                p.poly(i%2==0 ? ice:paper,x,y,x+8*cos(a),y+8*sin(a),x+2,y+5)
            }
            p.glow(paper.opacity(1-burst),0,0,360,360)
            p.dot(night,0,0,f*318,f*318)
            p.circleLine(ice,0,0,f*159,2)
        }
    }

    private func skyline(_ p:Painter) {
        let f=CGFloat(eased(burst))
        let skew=CGFloat(turn)
        let a=cos(skew), b=sin(skew)
        let iron=ink(0x17141b)
        let after=1-eased((age-flash)/0.75)
        p.dot(ink(0x0d0b11,0.92),0,0,334,334)
        p.circleLine(ink(0x9e7663),0,0,165,3)
        p.circleLine(night,0,0,156,6)
        p.circleLine(inverted ? ice:warm,0,0,159,1)
        p.glow(ink(0xff5241),0,0,303,303)
        // Rotate both districts about the split. Towers are projected
        // separately so their roof bevels, cables and lit windows all
        // remain fixed to the skyline as the local vertical changes.
        func point(_ x:CGFloat,_ y:CGFloat) -> CGPoint {
            CGPoint(x:x*a-y*b,y:y*a+x*b)
        }
        func slab(_ c:Color,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat) {
            let start=point(x,y), stop=point(x,y+h)
            p.line(c,w,start.x,start.y,stop.x,stop.y)
        }
        for i in 0...1 {
            let side:CGFloat=i==0 ? 1:-1
            let light=i==0 ? ice:ink(0xff8f58)
            let band=CGFloat(strain*49)
            let shift=side*(-band-(208-band)*f)
            let fade=1-eased((burst-0.80)/0.20)
            for j in -5...5 {
                let x=CGFloat(j*24)
                let rim=CGFloat(sqrt(147*147-Double(j*j*24*24)))
                let top=side*rim+shift
                let length=CGFloat(41+(j+6)*29%55)
                let h = -side*min(rim-27,length)
                let end=top+h
                let glowX=point(x,end)
                let panel=ink(i==0 ? 0x1e535b:0x5d2621,fade)
                slab(iron.opacity(fade),x,top,22,h)
                slab(panel,x+4,top,11,h)
                slab(light.opacity(fade*0.55),x-10,top,0.85,h)
                slab(light.opacity(fade),x,end,20,-side*1.5)
                for slot in 0...1 {
                    let y=end+side*CGFloat(7+slot*5)
                    slab(light.opacity(fade*0.56),x+5,y,3,side*2)
                }
                if j%3==0 {
                    slab(paper.opacity(fade),x,end,1,-side*11)
                    p.dot(light.opacity(fade),glowX.x+side*b*11,glowX.y-side*a*11,3,3)
                }
            }
            let tip=point(0,side*(99-56*CGFloat(strain)))
            if !inverted && i==0 {
                p.glow(ice,tip.x,tip.y,170,170)
                let arrow=point(0,173)
                p.dot(ice,arrow.x,arrow.y,12,12)
                p.circleLine(paper,arrow.x,arrow.y,12,1.4)
            }
            if inverted {
                for j in 0...9 {
                    let x=CGFloat(j*22-99)
                    let v=(age*0.72+Double(j)*0.618).truncatingRemainder(dividingBy:1)
                    let y=side*CGFloat(v)*98
                    p.line(light.opacity(1-v),1,x,y,x,y+side*6)
                }
            }
        }
        let edge=point(146,0)
        let mid=point(0,9)
        p.line(paper,1.25,-edge.x,-edge.y,-mid.x,-mid.y)
        p.line(ice,1.25,-mid.x,-mid.y,edge.x,edge.y)
        let radius:CGFloat=15+CGFloat(strain)*8+f*f*113
        p.glow(paper.opacity(min(1,after+0.3)),0,0,2.8*radius,2.8*radius)
        p.dot(night,0,0,radius*2,radius*2)
        p.circleLine(inverted ? ice:warm,0,0,radius,2)
        p.circleLine(paper,0,0,radius-4,0.9)
        if !inverted {
            for j in 1...4 {
                let angle=CGFloat(j)*0.27+skew
                let x = -sin(angle)*173,y=cos(angle)*173
                p.line(ice.opacity(0.68),1.6,x,y,x-9*cos(angle),y-9*sin(angle))
            }
        }
    }
}
#endif
