import Foundation
#if !AXIOM_TEST
import SwiftUI
#endif

// The eclipse can remember a complete gesture. The second hand is always
// the player's own previous movement, with its original hesitations.
struct Paradox {
    let stage:Int
    init(stage:Int) { self.stage=stage }

    private struct Sample {
        let t:Double
        let a:Double
        let b:Double
    }
    private var tape:[Sample]=[]
    private var now=0.0, began=0.0, ending = -1.0, replay=0.0
    private var anchor:TouchPoint?
    private var x=0.0, y=0.0, echoX=0.0, echoY=0.0, strain=0.0
    private var prior=0.0, start=0.0, turn=0.0, sign=1.0
    private var coupled=false, inward=false
    private var history=[170.0,-150.0], sealed=[false,false]
    private var bank=0, baseline=0.0
    private var cue:Cue?
    private let lap=2*Double.pi
    private var finish:Double { ending<0 ? 0:eased((now-ending)/0.88) }
    private var down:Bool { anchor != nil }
    private var diameter:Double { sqrt(x*x+y*y) }
    private var recorded:Bool { !tape.isEmpty && replay>0 }
    private var charged:Bool { abs(turn)>=lap-0.31 }
    private var counter:Double { clamp01(-sign*turn/(lap-0.31)) }
    private var wound:Double {
        guard recorded && down else { return 0 }
        return min(counter,clamp01(sign*(echoX-start)/lap))
    }
    private var linedUp:Bool { abs(history[bank])<23 }

    var won:Bool { ending>=0 && now-ending>=0.88 }
    var energy:Double {
        if ending>=0 { return 1 }
        switch stage {
        case 1:return max(clamp01(diameter/220),strain)
        case 2:return clamp01(1-(abs(history[0])+abs(history[1]))/320)
        default:return coupled ? 1:(recorded ? 0.42+0.58*wound:clamp01(abs(turn)/lap)*0.42)
        }
    }
    var title:String {
        switch stage {
        case 1:return "Second Hand"
        case 2:return "A Broken Second"
        default:return "The Last Orbit"
        }
    }
    var discovery:String {
        switch stage {
        case 1:return "Your past tore the sun in two."
        case 2:return "The ruins preceded the blast."
        default:return "The sun swallowed its own past."
        }
    }
    var note:String {
        switch stage {
        case 1:
            return "Drag out from the sun and lift to leave your hand in the past. Pull in the opposite direction and hold while your first gesture plays again."
        case 2:
            return "Drag up on the left to reverse the explosion, then down on the right to undo the implosion. Lift as each half becomes whole to freeze that instant."
        default:
            return "Trace a full orbit around the sun and lift to record it. Circle the other way, hold until your echo finishes its orbit, then draw both moons into the centre."
        }
    }
    var instruction:String {
        if ending>=0 { return discovery }
        switch stage {
        case 1:
            if !recorded { return diameter>=92 ? "Lift to leave your hand in the past":"Pull the sun apart" }
            if strain>0 || (down && diameter>90 && now-began<1.6) { return "Hold for your echo" }
            return "Pull against your earlier hand"
        case 2:
            if down && !sealed[bank] && linedUp { return "Lift to freeze this instant" }
            let side=down && !sealed[bank] ? bank:(sealed[0] ? 1:0)
            if side==0 { return history[0]>0 ? "Drag up to rewind the left sky":"Ease the left sky back down" }
            return history[1]<0 ? "Drag down on the right sky":"Ease the right sky back up"
        default:
            if coupled { return "Draw the moons into the centre" }
            if !recorded { return charged ? "Lift to repeat this orbit":"Trace an orbit around the sun" }
            if down && counter>=1 { return "Hold until your past catches up" }
            return sign>0 ? "Circle counterclockwise":"Circle clockwise"
        }
    }

    private mutating func record(_ a:Double,_ b:Double) {
        let t=now-began
        let sample=Sample(t:t,a:a,b:b)
        if let last=tape.last, t-last.t<0.015 && tape.count>1 {
            tape[tape.count-1]=sample
        } else {
            // Compress long recordings without discarding the opening move.
            if tape.count>=360 { tape=stride(from:0,to:tape.count,by:2).map { tape[$0] } }
            tape.append(sample)
        }
    }

    private func sample(_ phase:Double) -> Sample {
        let last=tape[tape.count-1]
        let t=clamp01(phase)*last.t
        if t>=last.t { return last }
        var lo=0, hi=tape.count-1
        while hi>lo+1 {
            let mid=(lo+hi)/2
            if tape[mid].t<t { lo=mid } else { hi=mid }
        }
        let a=tape[lo], b=tape[hi]
        let u=clamp01((t-a.t)/max(0.00001,b.t-a.t))
        return Sample(t:t,a:a.a+(b.a-a.a)*u,b:a.b+(b.b-a.b)*u)
    }

    mutating func touch(_ point:TouchPoint) {
        guard ending<0 else { return }
        if anchor==nil {
            began=now
            anchor=point
            x=0
            y=0
            if stage==2 {
                bank=point.x<0 ? 0:1
                baseline=history[bank]
            }
            if stage==3 {
                prior=atan2(point.y,point.x)
                turn=0
                if !recorded { start=prior }
                if coupled { inward=false }
            }
            if stage != 2 && !recorded {
                tape=[]
                record(stage==1 ? 0:start,0)
            }
        }
        guard let origin=anchor else { return }
        switch stage {
        case 1:
            x=point.x-origin.x
            y=point.y-origin.y
            let k=min(1,145/max(1,diameter))
            x*=k
            y*=k
            if !recorded { record(x,y) }
        case 2:
            if sealed[bank] { return }
            let was=linedUp
            history[bank]=max(-185,min(185,baseline+point.y-origin.y))
            if !was && linedUp { cue = .step }
        default:
            let oldRadius=diameter
            x=point.x
            y=point.y
            if coupled {
                if diameter>78 { inward=true }
                if inward && diameter<32 { end(.drop) }
                return
            }
            // Ignore crossing through the centre. This is winding number,
            // so retracing an arc cancels the motion that drew it.
            let a=atan2(point.y,point.x)
            if diameter>48 && oldRadius>48 {
                let da=a-prior
                let delta=atan2(sin(da),cos(da))
                if abs(delta)<1.9 {
                    let before=recorded ? counter>=1:charged
                    if recorded { turn+=delta }
                    else if !charged {
                        turn+=delta
                        record(start+turn,0)
                    }
                    if !before && (recorded ? counter>=1:charged) { cue = .step }
                }
            }
            prior=a
        }
    }

    mutating func lift() {
        guard down else { return }
        anchor=nil
        if ending>=0 { return }
        switch stage {
        case 1:
            if !recorded && diameter>=92 {
                record(x,y)
                replay=max(0.58,min(1.7,now-began))
                echoX=x
                echoY=y
                cue = .clamp
            }
            x=0
            y=0
            strain=0
        case 2:
            if linedUp && !sealed[bank] {
                history[bank]=0
                sealed[bank]=true
                cue = .clamp
                if sealed[0] && sealed[1] { end(.shield) }
            }
        default:
            if !recorded && charged {
                sign=turn<0 ? -1:1
                replay=max(2.1,min(4.0,tape.last?.t ?? 0))
                echoX=start
                cue = .clamp
            }
            turn=0
        }
    }

    private mutating func end(_ event:Cue) {
        ending=now
        cue=event
    }
    mutating func step(_ dt:Double) -> Cue? {
        now+=dt
        if ending<0 && recorded {
            let t=down ? (now-began)/replay:now/replay
            let phase=down ? min(1,t):t-floor(t)
            let echo=sample(phase)
            if stage==1 {
                echoX=echo.a
                echoY=echo.b
                let dot=x*echoX+y*echoY
                let stretched=diameter>88 && dot < -0.75*diameter*sqrt(echoX*echoX+echoY*echoY)
                if down && stretched && echoX*echoX+echoY*echoY>7700 {
                    strain=min(1,strain+dt/0.55)
                    if strain>=1 { end(.crush) }
                } else { strain=max(0,strain-dt*3) }
            } else if !coupled {
                let amount=(echo.a-start)/abs(tape[tape.count-1].a-start)
                echoX=start+amount*lap
                if wound>=0.999 {
                    coupled=true
                    inward=diameter>78
                    cue = .clamp
                }
            }
        }
        let result=cue
        cue=nil
        return result
    }
}

#if !AXIOM_TEST
extension Paradox {
    // All the clocks share a machined bezel. The interior breaks loose
    // from it, leaving the observer and the outer scale in their own time.
    func draw(_ p:Painter) {
        let brass=ink(0xca9455)
        p.dot(ink(0x160f0c,0.72),0,1,357,357)
        p.circleLine(night,0,0,176,11)
        p.circleLine(brass,0,0,178,1.3)
        p.circleLine(warm.opacity(0.74),0,0,171,0.8)
        var ticks=Path()
        for i in 0..<72 {
            let a=Double(i)*Double.pi/36
            let x=CGFloat(cos(a)), y=CGFloat(sin(a))
            let r:CGFloat=i%6==0 ? 162:168
            ticks.move(to:p.at(x*r,y*r))
            ticks.addLine(to:p.at(x*171,y*171))
        }
        p.ctx.stroke(ticks,with:.color(brass),lineWidth:p.u)
        switch stage {
        case 1:drawTear(p)
        case 2:drawRuins(p)
        default:drawOrbit(p)
        }
    }

    private func arc(_ p:Painter,_ c:Color,_ r:Double,_ from:Double,_ span:Double,_ w:CGFloat) {
        var path=Path()
        let n=max(1,Int(abs(span)*10))
        for i in 0...n {
            let a=from+Double(i)*span/Double(n)
            let pt=p.at(CGFloat(r*cos(a)),CGFloat(r*sin(a)))
            if i==0 { path.move(to:pt) } else { path.addLine(to:pt) }
        }
        p.ctx.stroke(path,with:.color(c),lineWidth:p.u*w)
    }

    private func moon(_ p:Painter,_ x:CGFloat,_ y:CGFloat,_ color:Color) {
        p.glow(color,x,y,53,53)
        p.circleLine(color,x,y,14,1.1)
        p.dot(night,x,y,25,25)
        p.dot(color,x,y,20,20)
        p.dot(ink(0x23181a),x+2.7,y+1.6,15,15)
        p.dot(color,x,y,4,4)
    }

    private func drawTear(_ p:Painter) {
        let a=recorded ? atan2(tape[tape.count-1].b,tape[tape.count-1].a):atan2(y,x)+Double.pi
        let r=108-30*finish
        let amount=0.10*diameter+strain*13+finish*46
        let cross=a+Double.pi/2
        let breeze=sin(now*2)*2
        p.glow(ink(0xffb345),0,0,326,326)
        p.dot(paper.opacity(0.13+0.15*energy),0,0,231,231)
        for side in [-1.0,1.0] {
            let shadow=side>0
            let c=shadow && recorded ? ice:paper
            let direction=shadow ? a:a+Double.pi
            let azimuth=direction-Double.pi/2
            let length=amount*(shadow && !recorded ? 0.1:1)
            var half=p
            half.x+=p.u*CGFloat(cos(direction)*length)
            half.y+=p.u*CGFloat(sin(direction)*length)
            var disc=Path()
            for i in 0...40 {
                let b=azimuth+Double.pi*Double(i)/40
                let pt=half.at(CGFloat(cos(b)*r),CGFloat(sin(b)*r))
                if i==0 { disc.move(to:pt) } else { disc.addLine(to:pt) }
            }
            var crack=Path()
            // Matching torn margins run in reverse order on the other half.
            for i in 0...12 {
                let d=side*(1-Double(i)/6)
                let jag=sin(d*18.7)*cos(d*7)*(1-abs(d))*17
                let x=r*cos(cross)*d+jag*cos(a)
                let y=r*sin(cross)*d+jag*sin(a)
                let point=half.at(CGFloat(x),CGFloat(y))
                disc.addLine(to:point)
                if i==0 { crack.move(to:point) } else { crack.addLine(to:point) }
            }
            disc.closeSubpath()
            p.ctx.fill(disc,with:.color(ink(0x100d12)))
            p.ctx.stroke(crack,with:.color(c.opacity(0.4+0.6*energy)),lineWidth:p.u*1.6)
            arc(half,warm,r,azimuth,Double.pi,7)
            arc(half,c,r-3,azimuth,Double.pi,2)
            arc(half,ink(0x62402f),r-12,azimuth,Double.pi,0.9)
            if !recorded && !down {
                let radius=CGFloat(35+breeze)
                p.line(paper.opacity(0.7),1,CGFloat(side)*radius,0,CGFloat(side)*(radius+29),0)
                for k:CGFloat in [-1,1] {
                    p.line(warm,2,CGFloat(side)*(radius+20),k*8,CGFloat(side)*(radius+29),0)
                }
            }
        }
        if recorded {
            var trail=Path()
            trail.move(to:p.at(0,0))
            for s in tape { trail.addLine(to:p.at(CGFloat(s.a),CGFloat(s.b))) }
            p.ctx.stroke(trail,with:.color(ice.opacity(0.50)),lineWidth:p.u*2)
            p.line(ice.opacity(0.75),2,0,0,CGFloat(echoX),CGFloat(echoY))
            moon(p,CGFloat(echoX),CGFloat(echoY),ice)
            let tx=CGFloat(-115*cos(a)),ty=CGFloat(-115*sin(a))
            p.circleLine(warm.opacity(0.7),tx,ty,24+CGFloat(breeze),1.2)
            p.line(warm.opacity(0.32),1.4,0,0,tx,ty)
        }
        if down || !recorded {
            p.line(paper,2,0,0,CGFloat(x),CGFloat(y))
            moon(p,CGFloat(x),CGFloat(y),paper)
        }
        if strain>0 {
            let width=CGFloat(1+strain*6)
            p.line(paper,width,CGFloat(163*cos(cross)),CGFloat(163*sin(cross)),
                   CGFloat(-163*cos(cross)),CGFloat(-163*sin(cross)))
        }
    }

    private func drawRuins(_ p:Painter) {
        let k=CGFloat(finish)
        p.circleLine(warm.opacity(0.35),0,0,82,1.1)
        p.glow(warm,0,0,297,297)
        // The two skylines run in opposite directions from the same
        // instant. Each fragment has one reversible trajectory.
        for i in 0...1 {
            let side:CGFloat=i==0 ? -1:1
            let a=history[i]/185
            let amount=abs(a)
            let tone=sealed[i] || abs(history[i])<23 ? ice:warm
            let edge=ink(0xffdf96)
            for j in 0..<6 {
                let x=side*CGFloat(14+j*21)
                let h=CGFloat(45+j*31%49)
                let y = -side*CGFloat(155-j*7)
                let tip=y+side*h*(0.30+CGFloat(amount)*0.68)
                let shift=CGFloat(a)*CGFloat(j*17%11-6)*4
                p.poly(ink(0x23181b,0.90),x-8,y,x+8,y,x+8,tip,x-8,tip)
                p.line(edge.opacity(0.59),0.9,x+8,tip,x-8,tip)
                p.line(ink(0x8e5732),1,x,tip-side*3,x,y)
                p.plate(ink(0x100f16),x+shift*0.19,tip+shift,10,7,1.4)
                p.line(tone,0.9,x-5+shift*0.19,tip+shift,x+4+shift*0.19,tip+shift)
            }
            let t=i==0 ? Double.pi/2 : -Double.pi/2
            let step=Double.pi/16
            for j in 0..<16 {
                let f=Double(j)
                let theta=t+step*f
                let drift=sin(f*36.7)*a*0.88
                let radius=82+amount*(16+Double(j*43%49))
                let inside=amount*(16+Double(j*23%56))
                let angle=theta+drift+Double(side)*finish*Double.pi
                let b=angle+step*(1-amount*0.27)
                let x=CGFloat(cos(angle)*radius)
                let y=CGFloat(sin(angle)*radius)
                let u=CGFloat(cos(b)*radius)
                let v=CGFloat(sin(b)*radius)
                let m=CGFloat(cos(angle+step/2)*inside)
                let n=CGFloat(sin(angle+step/2)*inside)
                let c=j%3==0 ? ink(0x301e1a):ink(0x150f13)
                p.poly(c,x,y,u,v,m,n)
                p.line(tone,4,x,y,u,v)
                p.line(edge,1,x,y,m,n)
            }
            let rail=side*150
            p.line(night,7,rail,-65,rail,65)
            p.line(ink(0x977559),1,rail,-65,rail,65)
            p.line(paper,2,rail-10,0,rail+10,0)
            let pos=CGFloat(0.34*history[i])
            p.plate(tone,rail,pos,14,7,1)
            if !sealed[i] && abs(pos)>8 {
                let y=pos+(pos>0 ? -15:15)
                let back=y+(pos>0 ? 6:-6)
                for dx:CGFloat in [-6,6] { p.line(tone,2,rail+dx,back,rail,y) }
            }
        }
        p.line(paper.opacity(0.65),1-k*0.8,0,-169,0,169)
        p.dot(ink(0x100e13),0,0,161*k,161*k)
        p.circleLine(paper.opacity(finish),0,0,82,4)
    }

    private func drawOrbit(_ p:Painter) {
        let r=coupled ? min(1.0,diameter/93):1.0
        let squeeze=(1-finish)*r
        let size=CGFloat(130-70*energy+finish*191)
        let direction=recorded ? sign:(turn<0 ? -1.0:1.0)
        let copper=ink(0xb17946)
        p.glow(warm,0,0,size*1.9,size*1.9)
        p.dot(warm,0,0,size+8,size+8)
        p.dot(paper,0,0,size+4,size+4)
        p.dot(ink(0x120e11),0,0,size,size)
        for radius:CGFloat in [99,140] {
            p.circleLine(night,0,0,radius,10)
            p.circleLine(copper,0,0,radius+4,0.7)
            p.circleLine(ink(0x714931),0,0,radius,1.2)
        }
        let trace=recorded ? sign*lap:turn
        if !tape.isEmpty { arc(p,ice,140,start,trace,3) }
        if recorded {
            let a=coupled ? prior+Double.pi:echoX
            let px=CGFloat(140*squeeze*cos(a)), py=CGFloat(140*squeeze*sin(a))
            arc(p,ice.opacity(0.26),140,a,-direction*0.65,8)
            p.line(ice.opacity(0.58),1.1,0,0,px,py)
            moon(p,px,py,ice)
            let span = -sign*counter*lap
            arc(p,warm,99,prior-span,span,3.8)
        }
        let radius=recorded ? 99.0:140.0
        let angle=down ? prior:now*0.6
        let a=angle+(recorded ? -1:1)*direction*0.11
        let px=CGFloat(radius*squeeze*cos(angle)), py=CGFloat(radius*squeeze*sin(angle))
        p.line(paper.opacity(0.63),1.2,0,0,px,py)
        moon(p,px,py,paper)
        if !coupled {
            let side=recorded ? -direction:direction
            for j in 0...5 {
                let b=a+Double(j)*lap/6
                let f=b+side*0.08
                let u=CGFloat(cos(f)*radius),v=CGFloat(sin(f)*radius)
                for dr in [-5.0,5.0] {
                    p.line(warm,1.6,CGFloat(cos(b)*(radius+dr)),CGFloat(sin(b)*(radius+dr)),u,v)
                }
            }
        } else {
            let r=CGFloat(13+3*sin(now*5))
            p.circleLine(ice,0,0,r,2.1)
            p.glow(ice,0,0,59,59)
        }
    }
}
#endif
