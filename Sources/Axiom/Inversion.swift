import Foundation
#if !AXIOM_TEST
import SwiftUI
#endif

// The rejected impulse has been entering the building. When the clamps
// open, the entire laboratory becomes the moving part of the engine.
struct Inversion {
    let stage:Int
    init(stage:Int) { self.stage=stage }
    var age=0.0, finish = -1.0, lastHit = -10.0
    var first:TouchPoint?
    var previous:TouchPoint?
    var offset=TouchPoint(x:0,y:0)
    var center=TouchPoint(x:0,y:0)
    var velocity=TouchPoint(x:0,y:0)
    static let roots=[TouchPoint(x:-139,y:-94),TouchPoint(x:139,y:-94),TouchPoint(x:0,y:152)]
    var torn=[-1.0,-1.0,-1.0]
    var broken:Int { torn.filter{$0>=0}.count }
    var real=TouchPoint(x:-72,y:-84)
    var image=TouchPoint(x:72,y:84)
    var horizontal=false, vertical=false
    var seam:Int=0
    var spin=0.0, orbit=0.0, previousAngle:Double?
    var winding=0.0, curled=false
    var inGate:Bool { cos(orbit) < -0.85 }
    var pending:Cue?
    var won:Bool { finish>=0 && age-finish >= (stage==3 ? 2.55:1.04) }
    var energy:Double {
        if finish>=0 { return 1 }
        switch stage {
        case 1:return min(1,Double(broken)*0.27+hypot(offset.x,offset.y)/230)
        case 2:return horizontal || vertical ? 0.67:0.2
        default:return min(1,abs(winding)/(2*Double.pi))
        }
    }
    var title:String { ["","The recoil debt","Two insides","The last frame"][stage] }
    var instruction:String {
        if finish>=0 { return "" }
        switch stage {
        case 1:
            if first != nil { return "Lift to throw the hull backwards" }
            return broken>0 ? "Pull toward the remaining tethers":"Pull toward a cable. Let go."
        case 2:
            if horizontal { return "Center the pair. Cross a side wall." }
            if vertical { return "Cross the roof with the pair mirrored" }
            return "Pull the twins through a folded edge"
        default:
            if !curled { return "Wind the skyline around the engine" }
            if inGate && first != nil { return "Lift to leave the loop" }
            return "Turn the capsule to the crown"
        }
    }
    var discovery:String {
        ["","The city took the recoil.","Two copies occupied one place.","The whole shaft was inside the bell."][stage]
    }
    var note:String {
        switch stage {
        case 1:return "The city caught every missing reaction. Pull a long stroke toward an anchor and lift. The capsule flies the other way and tears the taut cable out of the building."
        case 2:return "Pull down to send the mint hull through the roof. Only that hull flips as it crosses. Centre the pair vertically, then pull sideways to cross a wall."
        default:return "Draw a full circle around the axle. The skyline coils into the hammer. Stop the pale capsule at the opening above you, then lift. If you miss, catch the rim and turn again."
        }
    }

    mutating func touch(_ p:TouchPoint) {
        guard finish<0 else { return }
        if first==nil { first=p }
        defer { previous=p }
        guard let last=previous, let origin=first else {
            if stage==3 && hypot(p.x,p.y)>28 {
                previousAngle=atan2(p.y,p.x)
                spin=0
            }
            return
        }
        switch stage {
        case 1:
            let x=p.x-origin.x,y=p.y-origin.y
            let k=min(1,112/max(1,hypot(x,y)))
            offset=TouchPoint(x:x*k,y:y*k)
        case 2:
            let dx=last.x-p.x,dy=last.y-p.y
            let n=max(1,Int(ceil(max(abs(dx),abs(dy))/3)))
            for _ in 0..<n where finish<0 { translate(dx/Double(n),dy/Double(n)) }
        default:
            guard hypot(p.x,p.y)>28 else { previousAngle=nil; return }
            let a=atan2(p.y,p.x)
            if let old=previousAngle {
                let delta=atan2(sin(a-old),cos(a-old))
                // No rotation can be banked by dragging across the hub.
                if abs(delta)<1.2 {
                    orbit-=delta
                    winding-=delta
                    spin=max(-2.2,min(2.2,spin*0.65-delta*4))
                    if !curled && abs(winding)>=2*Double.pi-0.09 {
                        curled=true
                        pending = .shield
                        lastHit=age
                    }
                }
            }
            previousAngle=a
        }
    }
    mutating func lift() {
        guard first != nil else { return }
        defer { previous=nil; first=nil; previousAngle=nil }
        guard finish<0 else { return }
        if stage==1 {
            velocity.x-=offset.x*6.2
            velocity.y-=offset.y*6.2
            offset=TouchPoint(x:0,y:0)
            pending = .drag
        } else if stage==3 && curled && inGate {
            finish=age
            pending = .crush
        }
    }
    private func periodic(_ v:Double) -> Double {
        v>145 ? v-290:(v < -145 ? v+290:v)
    }
    mutating func translate(_ dx:Double,_ dy:Double) {
        image.x=periodic(image.x+dx)
        image.y=periodic(image.y+dy)
        real.x+=dx
        real.y+=dy
        if abs(real.x)>145 {
            real.x=periodic(real.x)
            if !vertical {
                real.y = -real.y
                vertical=abs(periodic(real.y-image.y))<24
            }
            lastHit=age; seam=1; pending = .shield
        }
        if abs(real.y)>145 {
            real.y=periodic(real.y)
            if !horizontal {
                real.x = -real.x
                horizontal=abs(periodic(real.x-image.x))<24
            }
            lastHit=age; seam=2; pending = .shield
        }
        if horizontal { real.x=image.x }
        if vertical { real.y=image.y }
        if vertical && horizontal { finish=age; pending = .clamp }
    }
    mutating func step(_ dt:Double) -> Cue? {
        age+=dt
        defer { pending=nil }
        guard finish<0 else { return pending }
        if stage==1 {
            // A damped restoring field prevents a single shot breaking
            // the opposite cables on the rebound.
            let k=first==nil ? 3.25:7.5
            velocity.x-=dt*(center.x*8+velocity.x*k)
            velocity.y-=dt*(center.y*8+velocity.y*k)
            center.x+=dt*velocity.x
            center.y+=dt*velocity.y
            let r=hypot(center.x,center.y)
            if r>134 {
                center.x*=134/r; center.y*=134/r
                velocity.x*=0.15; velocity.y*=0.15
            }
            for i in 0..<3 where torn[i]<0 {
                let a=Self.roots[i]
                if hypot(a.x-center.x,a.y-center.y)>hypot(a.x,a.y)+106 {
                    torn[i]=age; lastHit=age
                    pending = .crush
                    if broken==3 { finish=age }
                }
            }
        }
        if stage==3 {
            if first==nil { orbit+=dt*spin }
            spin*=exp(-dt*3.4)
        }
        return pending
    }
}

#if !AXIOM_TEST
extension Inversion {
    private var collapse:CGFloat { finish<0 ? 0:CGFloat(eased((age-finish)/1.01)) }
    private func ship(_ p:Painter,_ x:CGFloat,_ y:CGFloat,_ size:CGFloat,_ c:Color) {
        var b=p
        b.x+=p.u*x; b.y+=p.u*y; b.u*=size
        b.glow(c,0,0,76,88)
        b.plate(night,0,0,40,56,11)
        b.plate(ink(0xbdb7a5),0,-1,36,51,9)
        b.plate(ink(0x484548),0,1,33,45,9)
        b.plate(night,0,0,24,44,6)
        b.plate(c,0,0,18,16,2)
        b.line(paper,1.3,-8,-7,8,-7)
        for side:CGFloat in [-1,1] {
            b.line(ink(0x898584),2.2,side*7,-18,side*7,18)
            b.line(night,1.7,side*7,0,0,4)
            b.line(c,2.1,-8,side*22,8,side*22)
            b.line(ink(0x1d1b20),3,side*15,-11,side*15,11)
        }
    }

    private func cables(_ p:Painter) {
        let o=CGFloat(1-collapse)
        let x=CGFloat(center.x-offset.x*0.2)*o, y=CGFloat(center.y-offset.y*0.2)*o
        for i in 0..<3 {
            let a=Self.roots[i]
            let ax=CGFloat(a.x), ay=CGFloat(a.y)
            let ageSince=torn[i]<0 ? 0:age-torn[i]
            let r=CGFloat(eased(ageSince/0.85))
            let tx=ax*(1+r*0.48), ty=ay+140*r*r
            let d=hypot(ax,ay)
            let power=clamp01(Double((hypot(ax-x,ay-y)-d)/106))
            let tone=power>0.64 ? ink(0xff5634):warm
            let tail=CGFloat(1-eased(ageSince/0.31))
            let bx=tx+(x-tx)*tail, by=ty+(y-ty)*tail
            let dx=ay/d*21, dy = -ax/d*21
            let ex=tx+ax/d*128,ey=ty+ay/d*128
            p.poly(night,tx-dx,ty-dy,tx+dx,ty+dy,ex+dx,ey+dy,ex-dx,ey-dy)
            p.line(ink(0x655154),1,tx-dx,ty-dy,ex-dx,ey-dy)
            for j in 1...4 {
                let t=CGFloat(j)*0.073
                let xx=tx+t*(ex-tx),yy=ty+t*(ey-ty)
                p.line(ink(0x846b65),2,xx-dx,yy-dy,xx+dx,yy+dy)
            }
            p.line(night,5,tx,ty,bx,by)
            p.line(ink(0x9e877b),2.5,tx,ty,bx,by)
            p.line(tone.opacity(0.55+0.45*power),1.25,tx,ty,bx,by)
            p.dot(night,tx,ty,33,33)
            p.circleLine(ink(0x9a8b7c),tx,ty,13,2)
            p.circleLine(tone,tx,ty,8,2+CGFloat(power*2))
            if torn[i]>=0 && ageSince<0.7 {
                let f=CGFloat(ageSince)
                for j in 0..<12 {
                    let rad=CGFloat(j)*2.399
                    let m=CGFloat(2+j%5)*f*32
                    let sx=ax+cos(rad)*m,sy=ay+sin(rad)*m+f*f*112
                    p.line(warm.opacity(1-ageSince/0.7),2,sx,sy,sx+cos(rad)*8,sy+sin(rad)*8)
                }
            }
        }
        let a=CGFloat(offset.x),b=CGFloat(offset.y)
        if hypot(a,b)>2 {
            p.line(ice.opacity(0.65),1,x-a,y-b,x,y)
            p.line(warm,3,x,y,x+a,y+b)
            p.circleLine(warm,x+a,y+b,12,1.5)
            p.dot(paper,x+a,y+b,9,9)
            p.circleLine(ice,x-a,y-b,10,1)
        }
        ship(p,x,y,0.93,ice)
    }

    private func fold(_ p:Painter) {
        let k=1-collapse
        let hit=1-eased((age-lastHit)/0.42)
        let x=CGFloat(real.x)*k,y=CGFloat(real.y)*k
        let a=CGFloat(image.x)*k,b=CGFloat(image.y)*k
        p.plate(ink(0x110e18,0.68),0,0,290,290,0)
        for s:CGFloat in [-1,1] {
            let z=s*145
            // The hairlines at the opposing edge show where the mirrored
            // craft re-enters. Their colour changes on an axis lock.
            let side=vertical ? ice:warm
            let cap=horizontal ? ice:warm
            p.line(night,11,-147,z,147,z)
            p.line(night,11,z,-147,z,147)
            p.line(cap,1.7,-145,z,145,z)
            p.line(side,1.7,z,-145,z,145)
            for i in -10...10 {
                let n=CGFloat(i)*13
                let h:CGFloat=i%5==0 ? 9:4
                p.line(cap.opacity(0.68),1.4,n,z,n,z+s*h)
                p.line(side.opacity(0.68),1.4,z,n,z+s*h,n)
            }
            let reflectedX=horizontal ? x:-x, reflectedY=vertical ? y:-y
            p.line(ice,4,reflectedX-10,z,reflectedX+10,z)
            p.line(ice,4,z,reflectedY-10,z,reflectedY+10)
            p.line(warm,4,a-9,z+s*6,a+9,z+s*6)
            p.line(warm,4,z+s*6,b-9,z+s*6,b+9)
            if hit>0 {
                let v=z*CGFloat(0.75+0.25*hit)
                if seam==1 { p.line(ice.opacity(hit),2,v,-145,v,145) }
                if seam==2 { p.line(ice.opacity(hit),2,-145,v,145,v) }
            }
        }
        p.line(paper.opacity(0.26),1,-145,0,145,0)
        p.line(paper.opacity(0.26),1,0,-145,0,145)
        p.line(paper.opacity(0.48),1.5,a,b,x,y)
        ship(p,a,b,0.83,warm)
        ship(p,x,y,0.83,ice)
        if finish>=0 { p.glow(paper,x,y,100*collapse,100*collapse) }
    }

    private func world(_ p:Painter) {
        let closing=CGFloat(eased((age-finish-0.18)/1.14))*(finish<0 ? 0:1)
        let inside=CGFloat(eased((age-finish-1.10)/1.25))*(finish<0 ? 0:1)
        let amount=CGFloat(energy)
        let spinAngle=CGFloat(orbit)
        var b=p
        b.u*=1-0.89*closing
        let rim=ink(0xffb889)
        b.dot(ink(0x190e16),0,0,351,351)
        b.glow(ink(0xff4223),0,0,338,338)
        b.circleLine(night,0,0,176,10)
        b.circleLine(rim,0,0,170,1.2)
        // The entire skyline is the moving mass. Each tower curls around
        // the axle and ends up inside a miniature copy of the first bell.
        for i in 0..<28 {
            let angle=CGFloat(i)*CGFloat.pi/14-spinAngle*0.40
            let ax=sin(angle),ay=cos(angle)
            let h=CGFloat(28+i*37%52)*amount+9
            let d=168-h
            let x=ax*d,y=ay*d
            let f=CGFloat(8+i%6)
            b.poly(ink(0x090c15),ax*169-ay*f,ay*169+ax*f,x-ay*f,y+ax*f,
                   x+ay*f,y-ax*f,ax*169+ay*f,ay*169-ax*f)
            b.line(ink(0x59424b),1.2,x-ay*f,y+ax*f,x+ay*f,y-ax*f)
            b.line(rim.opacity(0.76),1.6,x+ax*6,y+ay*6,x+ax*11,y+ay*11)
        }
        b.circleLine(ink(0xffb28d,0.46),0,0,82,1)
        let x=sin(spinAngle)*82, y=cos(spinAngle)*82
        b.line(night,9,0,0,x,y)
        b.line(rim,1,0,0,x,y)
        b.dot(night,0,0,43,43)
        b.circleLine(rim,0,0,18,2)
        b.dot(warm,0,0,14,14)
        ship(b,x,y,0.67,ice)
        if curled {
            for s:CGFloat in [-1,1] {
                b.line(ice,2,s*35,-60,s*59,-100)
                b.line(ice,5,s*59,-102,s*71,-122)
            }
            b.glow(ice,0,-87,inGate ? 100:43,41)
        }
        if closing>0 {
            p.circleLine(ink(0x15141a),0,0,174*(1-0.85*closing),8)
            p.circleLine(rim,0,0,174*(1-0.85*closing),1)
            p.line(night,16,0,-28,0,-28-143*closing)
            p.line(ink(0x8b8880),3,-4,-28,-4,-28-143*closing)
            p.line(ink(0xf55431),2,3,-28,3,-28-138*closing)
            p.dot(night,0,-171,41*closing,41*closing)
            p.circleLine(rim,0,-171,14*closing,1)
            p.glow(ink(0xff4c1d).opacity(Double(inside)),0,0,78,78)
            p.circleLine(ink(0xff4c1d),0,0,20*inside,2)
        }
    }
    func draw(_ brush:Painter) {
        switch stage {
        case 1:cables(brush)
        case 2:fold(brush)
        default:world(brush)
        }
    }
}
#endif
