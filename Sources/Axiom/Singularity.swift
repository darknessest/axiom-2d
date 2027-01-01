import Foundation
#if !AXIOM_TEST
import SwiftUI
#endif

// The collectors collapse, the resulting mass refracts two beams, then
// the two images on its horizon exchange the inside and outside of space.
struct Singularity {
    let stage:Int
    private var time=0.0, end = -1.0
    private var finger:TouchPoint?
    private var lastHit = -10.0
    // Angular momentum of three successively exposed shells.
    private var mass=0
    private var spin=1.0
    private var falling=0.0
    private var azimuth=[-Double.pi/2,Double.pi/6,Double.pi*5/6]
    // The thin lens keeps sliding towards the finger after a sudden move.
    private var lensX=74.0, lensY=82.0
    private var stable=0.0, focus=false
    // Radial inversion. Image and object exchange places at the fixed circle.
    private let rim=88.0
    private var ray=0.0, radius=56.0
    private var stitched=false
    private var escaped=false
    private var seam = -Double.pi/2
    private var ready=false
    private var pending:Cue?

    init(stage:Int) { self.stage=stage }

    var won:Bool { end>=0 && time-end>=0.97 }
    private var ending:Double { end<0 ? 0:eased((time-end)/0.94) }
    var energy:Double {
        if end>=0 { return 1 }
        switch stage {
        case 1:return (Double(mass)+1-spin)/3
        case 2:return focus ? 0.85:0.22+stable*0.52
        default:return stitched ? 0.76:0.31
        }
    }
    var title:String {
        switch stage {
        case 1:return "Accretion"
        case 2:return "Bent Light"
        default:return "The Other Side"
        }
    }
    var instruction:String {
        switch stage {
        case 1:
            if falling>0 { return "The centre is getting heavier" }
            return mass==1 ? "Reverse your turn for the next orbit":"Turn against the amber orbit"
        case 2:
            if focus { return "Lift to seal the crossing" }
            if abs(abs(lensY)-47)<19 { return "Light cannot escape the dark core" }
            return "Bend both beams across each other"
        default:
            if stitched { return "Pull inward to escape" }
            if ready { return "Lift where the images meet" }
            if radius>78 { return "Slide around to the moving slit" }
            return "Join the spark to its reflection"
        }
    }
    var note:String {
        switch stage {
        case 1:return "Drag in a circle against the amber fragments to steal their angular momentum. Watch the wake of each new orbit before turning again."
        case 2:return "Drag the black hole between the beams and toward their sources on the left. Cross the two colours into their matching receivers and lift once both glow."
        default:return "Drag the spark to the moving gold slit on the horizon and lift where it meets its image. The reflection now controls the spark, so draw it toward the centre."
        }
    }
    var discovery:String {
        switch stage {
        case 1:return "Three orbits became a single point."
        case 2:return "Light fell sideways."
        default:return "The way out was further in."
        }
    }

    mutating func touch(_ p:TouchPoint) {
        guard end<0 else { return }
        if stage==1, let old=finger, falling==0, mass<3 {
            let r0=old.x*old.x+old.y*old.y
            let r1=p.x*p.x+p.y*p.y
            if min(r0,r1)>32*32 {
                let da=atan2(old.x*p.y-old.y*p.x,old.x*p.x+old.y*p.y)
                // A chord through the axle supplies no torque.
                if abs(da)<1.9 {
                    let sign:Double=mass==1 ? -1:1
                    spin=clamp01(spin+sign*da/4.7)
                    if spin<0.015 { spin=0; falling=0.001; pending = .drop }
                }
            }
        }
        finger=p
    }

    mutating func lift() {
        guard finger != nil else { return }
        finger=nil
        if stage==2 && focus {
            end=time
            pending = .shield
        }
        if stage==3 && ready && !stitched {
            stitched=true
            ready=false
            radius=rim
            lastHit=time
            pending = .clamp
        }
    }

    // The exit coordinate follows from the deflection angle at the lens.
    // Rays grazing the event horizon are swallowed before the far wall.
    private func landing(_ y:Double) -> Double? {
        let d=lensY-y
        if abs(d)<19 { return nil }
        return y+(151-lensX)*31/d
    }
    private func coupled(_ y:Double) -> Bool {
        guard let hit=landing(y) else { return false }
        return abs(hit+(y>0 ? 88 : -88))<19
    }

    mutating func step(_ dt:Double) -> Cue? {
        time+=dt
        let cue=pending
        pending=nil
        if end>=0 { return cue }
        switch stage {
        case 1:
            for i in mass..<3 {
                let sense:Double=i==1 ? -1:1
                let speed=i==mass ? (0.25+spin*1.35+falling*7):0.65
                azimuth[i]+=dt*sense*speed
            }
            if falling>0 {
                falling+=dt*1.38
                if falling>=1 {
                    mass+=1
                    if mass==3 { end=time }
                    spin=1
                    falling=0
                    lastHit=time
                    return .crush
                }
            }
        case 2:
            if let p=finger {
                let follow=1-exp(-11*dt)
                lensX+=(max(-98,min(98,p.x))-lensX)*follow
                lensY+=(max(-111,min(111,p.y))-lensY)*follow
            }
            let both=coupled(-47) && coupled(47)
            stable=clamp01(stable+dt*(both ? 2.4 : -5))
            let locked=focus
            focus=both && stable>=0.98
            if focus && !locked { return .clamp }
        default:
            if !stitched { seam+=dt*0.35 }
            if let p=finger {
                let r=sqrt(p.x*p.x+p.y*p.y)
                let follow=1-exp(-14*dt)
                let target=min(rim,max(44,r))
                radius+=(target-radius)*follow
                if r>12 {
                    let da=atan2(p.y,p.x)-ray
                    ray+=atan2(sin(da),cos(da))*follow
                }
            } else if !stitched {
                radius+=(56-radius)*dt*3
                ray-=dt*0.35
            }
            if stitched && finger != nil && radius<48 {
                escaped=true
                end=time
                return .shield
            }
            let join=radius>83 && cos(seam-ray)>0.934 && finger != nil && !stitched
            let latched=ready
            ready=join
            if ready && !latched { return .shield }
        }
        return cue
    }
}

#if !AXIOM_TEST
extension Singularity {
    func draw(_ p:Painter) {
        switch stage {
        case 1:drawAccretion(p)
        case 2:drawLens(p)
        default:drawInversion(p)
        }
    }

    private func stroke(_ p:Painter,_ path:Path,_ color:Color,_ width:CGFloat) {
        p.ctx.stroke(path,with:.color(color),lineWidth:width*p.u)
    }

    // A forged rim stays at the same scale as the glass collector in
    // Undertow. The engraved lengths compress towards the inside.
    private func rimArt(_ p:Painter,_ r:CGFloat) {
        p.dot(ink(0x001117,0.82),0,0,r*2,r*2)
        p.circleLine(ink(0x0b1214),0,0,r,13)
        p.circleLine(ink(0x687579),0,0,r+4,2)
        p.circleLine(ink(0x99978c),0,0,r+6,0.65)
        p.circleLine(ice.opacity(0.55),0,0,r-4,0.85)
        var path=Path()
        for i in 0..<72 {
            let a=CGFloat(i)*CGFloat.pi/36
            let x=cos(a), y=sin(a)
            let inner=r-(i%6==0 ? 11:6)
            path.move(to:p.at(x*inner,y*inner))
            path.addLine(to:p.at(x*r,y*r))
        }
        stroke(p,path,ink(0xb7d2cb,0.44),1.25)
    }

    private func hole(_ p:Painter,_ x:CGFloat,_ y:CGFloat,_ size:CGFloat,_ color:Color) {
        let w=2*size
        p.glow(color,x,y,w*2.7,w*2.7)
        p.dot(color.opacity(0.54),x,y,w*1.14,w*1.14)
        p.dot(paper,x,y,w+1.6,w+1.6)
        p.dot(ink(0x03070b),x,y,w-1,w-1)
        p.circleLine(color.opacity(0.65),x,y,size*1.23,0.85)
        p.dot(color.opacity(0.38),x,y+size*0.17,w*2.5,size*0.18)
        p.dot(paper,x,y+size*0.17,w*2.3,1.3)
    }

    private func drawAccretion(_ p:Painter) {
        rimArt(p,163)
        let base=CGFloat(22+mass*6)
        let fade=1-ending
        let hit=CGFloat(eased((time-lastHit)/0.82))
        if hit<1 { p.circleLine(ice.opacity(Double(1-hit)),0,0,base+hit*95,1.6) }
        for i in mass..<3 {
            let active=i==mass
            let spinLoss=active ? 1-spin:0
            let plunge=active ? eased(falling):0
            let original=Double(76+i*34)
            let r=CGFloat((original-spinLoss*25)*(1-plunge)+plunge*Double(base))
            let color=active ? warm:ice.opacity(0.56)
            let direction:CGFloat=i==1 ? -1:1
            let phase=CGFloat(azimuth[i])
            p.circleLine(color.opacity(0.36),0,0,r,0.8)
            var stream=Path(), dust=Path()
            for k in 0..<27 {
                let t=CGFloat(k)/27
                let l=phase-direction*t*3.4
                let offset=CGFloat(sin(8.7*Double(k)+time))*(2+5*t)
                let d=r+offset
                let a=cos(l)*d,b=sin(l)*d
                let end=l-direction*(0.15-0.11*t)
                stream.move(to:p.at(a,b))
                stream.addLine(to:p.at(d*cos(end),d*sin(end)))
                if k%3==0 {
                    let u=CGFloat(2.4-1.6*t)
                    dust.move(to:p.at(a,b-u))
                    dust.addLine(to:p.at(a+u,b))
                    dust.addLine(to:p.at(a-u,b+u))
                    dust.closeSubpath()
                }
            }
            stroke(p,stream,color.opacity(0.24),3)
            stroke(p,stream,color.opacity(0.84),0.9)
            p.ctx.fill(dust,with:.color(color))
            // The broad face of the vane points along the orbit, so the
            // counter-rotation can be inferred while the moon is stationary.
            let nx=cos(phase),ny=sin(phase)
            let tx = -ny*direction, ty=nx*direction
            let a=nx*r, b=ny*r
            p.glow(color,a,b,40,40)
            p.dot(night,a,b,21,21)
            p.circleLine(color,a,b,10,1.8)
            p.dot(color,a,b,12,12)
            p.dot(paper,a,b,5,5)
            if active {
                for j in 0...1 {
                    let reach=CGFloat(16+j*7)
                    let cx=a+tx*reach, cy=b+ty*reach
                    p.line(warm,1.8,cx-nx*4,cy-ny*4,cx+tx*4,cy+ty*4)
                    p.line(warm,1.8,cx+nx*4,cy+ny*4,cx+tx*4,cy+ty*4)
                }
            }
        }
        let size=base+CGFloat(ending)*29
        hole(p,0,0,size,ice)
        if let f=finger, fade>0 {
            let scale=160/max(160,sqrt(f.x*f.x+f.y*f.y))
            let x=CGFloat(f.x*scale),y=CGFloat(f.y*scale)
            p.circleLine(paper.opacity(0.6),x,y,19,1)
            p.line(ice.opacity(0.33),1,0,0,x,y)
        }
    }

    // The local coordinates of the distant mesh are refracted by the same
    // moving mass as the crossing rays. Distances are softened at the core.
    private func grid(_ p:Painter,_ x:CGFloat,_ y:CGFloat,_ strength:CGFloat) {
        var path=Path()
        for j in -5...5 {
            for axis in 0...1 {
                for k in -12...12 {
                    let h=CGFloat(j*26),v=CGFloat(k*12)
                    let a=axis==0 ? h:v, b=axis==0 ? v:h
                    let dx=a-x, dy=b-y
                    let s=strength/(dx*dx+dy*dy+1350)
                    let q=p.at(a-dx*s,b-dy*s)
                    if k == -12 { path.move(to:q) } else { path.addLine(to:q) }
                }
            }
        }
        stroke(p,path,ice.opacity(0.24),0.65)
    }

    private func drawLens(_ p:Painter) {
        let x=CGFloat(lensX), y=CGFloat(lensY)
        p.plate(ink(0x05161e,0.78),0,0,308,300,18)
        grid(p,x,y,1400+CGFloat(ending)*2300)
        for s:CGFloat in [-1,1] {
            p.line(ink(0x0f181b),17,157*s,-199,157*s,199)
            p.line(ink(0x647276),1,150*s,-198,150*s,198)
            p.line(ink(0x758087),2,161*s,-198,161*s,198)
            for k in 0..<10 {
                let t=CGFloat(k*39-175)
                p.line(night,4,150*s,t,164*s,t)
            }
        }
        for initial in [-47.0,47.0] {
            let start=CGFloat(initial)
            let target:CGFloat=initial>0 ? -88:88
            let c=initial>0 ? warm:ice
            let powered=coupled(initial)
            p.plate(night,-165,start,47,38,7)
            p.plate(ink(0x374649),-163,start,38,29,4)
            p.plate(ink(0x0c181e),-158,start,23,21,3)
            p.line(c,4,-153,start-8,-153,start+8)
            p.glow(c,-148,start,37,29)
            p.plate(night,162,target,35,55,7)
            p.plate(ink(0x55646a),162,target,29,47,5)
            p.plate(night,160,target,27,42,4)
            p.line(c,3,150,target-19,150,target+19)
            for k in -2...2 {
                let t=target+CGFloat(7*k)
                p.line(powered ? paper:c.opacity(0.44),4,157,t,171,t)
            }
            if powered { p.glow(c,155,target,55,73) }

            let aim=landing(initial)
            // Bound misses to the top or bottom of the glass.
            let far=CGFloat(aim ?? lensY)
            let dy=far-start
            let endY=min(142,max(-142,far))
            let fraction=abs(dy)<0.001 ? 1:(endY-start)/dy
            let endX=aim==nil ? x:x+(151-x)*fraction
            var beam=Path()
            beam.move(to:p.at(-150,start))
            beam.addLine(to:p.at(x,start))
            beam.addLine(to:p.at(endX,endY))
            stroke(p,beam,c.opacity(0.11),12)
            stroke(p,beam,c.opacity(0.35),5)
            stroke(p,beam,c,2)
            stroke(p,beam,paper,0.65)
            if aim != nil {
                let phase=CGFloat((time*1.27).truncatingRemainder(dividingBy:1))
                p.dot(paper,x+(endX-x)*phase,start+(endY-start)*phase,4,4)
                p.glow(c,endX,endY,34,29)
            }
        }
        let shrink=CGFloat(1-ending)
        hole(p,x*shrink,y*shrink,19+CGFloat(ending)*69,focus ? paper:ice)
        if stable>0 {
            p.circleLine(ice.opacity(stable),x*shrink,y*shrink,CGFloat(40-stable*12),1.8)
        }
    }

    private func drawInversion(_ p:Painter) {
        let q=CGFloat(ending)
        let r=CGFloat(rim)+q*75
        let outer:CGFloat=163
        let theta=CGFloat(ray)
        let mirror=CGFloat(rim*rim/radius)
        let actual=CGFloat(radius)
        let nx=cos(theta),ny=sin(theta)
        let gap=CGFloat(seam)
        let color=stitched ? ice:warm
        rimArt(p,outer)
        p.dot(ink(0x00050b),0,0,r*2,r*2)
        // The towers grow inward in the reflection. The angular map twists
        // while the player moves, then turns over when the horizon opens.
        var body=Path(), faces=Path(), crowns=Path()
        for k in 0..<24 {
            let a=CGFloat(k)*CGFloat.pi/12
            let length=CGFloat(12+(k*37)%43)
            let curve=CGFloat(sin(ray-Double(a)))*0.07
            for side:CGFloat in [-1,1] {
                let xx=CGFloat(cos(a)),yy=CGFloat(sin(a))
                let radius=r+side*2
                let l=side>0 ? min(length,outer-radius):length
                if l<0.7 { continue }
                let da=curve*side+q*0.52
                let dx=cos(a+da),dy=sin(a+da)
                let x=dx*(radius+side*l),y=dy*(radius+side*l)
                let w:CGFloat=side>0 ? 6:3
                let x0=xx*radius,y0=yy*radius
                body.move(to:p.at(x0+yy*6,y0-xx*6))
                body.addLine(to:p.at(x+dy*w,y-dx*w))
                body.addLine(to:p.at(x-dy*w,y+dx*w))
                body.addLine(to:p.at(x0-yy*6,y0+xx*6))
                body.closeSubpath()
                faces.move(to:p.at(x0+yy*6,y0-xx*6))
                faces.addLine(to:p.at(x+dy*w,y-dx*w))
                faces.addLine(to:p.at(x,y))
                faces.addLine(to:p.at(x0,y0))
                faces.closeSubpath()
                crowns.move(to:p.at(x+dy*w,y-dx*w))
                crowns.addLine(to:p.at(x-dy*w,y+dx*w))
            }
        }
        p.ctx.fill(body,with:.color(ink(0x122830)))
        p.ctx.fill(faces,with:.color(ink(0x213f46)))
        stroke(p,crowns,color.opacity(0.7),0.84)
        p.circleLine(ice.opacity(0.12),0,0,r,18)
        p.circleLine(paper,0,0,r,1)
        p.circleLine(ice.opacity(0.6),0,0,r+4,0.84)

        if !stitched {
            var gate=Path()
            for j in -8...8 {
                let a=gap+CGFloat(j)*0.045
                let v=p.at(r*cos(a),r*sin(a))
                if j == -8 { gate.move(to:v) } else { gate.addLine(to:v) }
            }
            stroke(p,gate,warm.opacity(0.30),14)
            stroke(p,gate,ready ? paper:warm,4)
            for s:CGFloat in [-1,1] {
                let a=gap+s*0.36
                p.line(warm,3,(r-10)*cos(a),(r-10)*sin(a),(r+11)*cos(a),(r+11)*sin(a))
            }
        }
        if time-lastHit<0.82 {
            let f=CGFloat(eased((time-lastHit)/0.82))
            p.circleLine(ice.opacity(Double(1-f)),0,0,88*(1-f),2)
        }
        // Opposed luminous marks make the swap legible without labels.
        let solid=stitched ? mirror:actual
        let hollow=stitched ? actual:mirror
        let hx=nx*hollow,hy=ny*hollow
        let sx=nx*solid,sy=ny*solid
        p.line(color.opacity(0.42),1.2,hx,hy,sx,sy)
        p.circleLine(color,hx,hy,11,1.8)
        p.circleLine(color.opacity(0.38),hx,hy,15,0.7)
        p.glow(color,sx,sy,62,62)
        p.dot(color,sx,sy,19,19)
        p.dot(paper,sx,sy,12,12)
        if ready { p.circleLine(paper,sx,sy,21,2.4) }
        hole(p,0,0,10+q*18,ice)
        if stitched && !escaped {
            for j in 0...2 {
                let spin=CGFloat((time+Double(j)/3).truncatingRemainder(dividingBy:1))
                p.circleLine(ice.opacity(Double(spin)*0.65),0,0,50-35*spin,1.3)
            }
        }
    }
}
#endif
