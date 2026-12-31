import Foundation
import SwiftUI

struct Observatory:View {
    let time:Double
    let index:Int
    let angle:Double
    let surge:Double
    var body:some View {
        Canvas { context,size in
            let w=size.width, h=size.height
            let scale = min(w,h)/400
            let tint = [0xad181b,0xe5231b,0x96161a,0x82181b,0xbc2420,0x95151e,0x8e1115,0xbf2e1f,0x9c0e0e][index/4]
            let sky=Gradient(colors:[ink(0x0b0b0e),ink(0x301114),ink(tint),ink(0x471215),ink(0x0d0d10)])
            context.fill(Path(CGRect(origin:.zero,size:size)),with:.linearGradient(sky,startPoint:.zero,endPoint:CGPoint(x:0,y:h)))
            var brush=Painter(ctx:context,u:scale,x:w*0.50,y:h*0.5)
            let hue=ink(0xffb89b)
            // Suspended concrete piers, receding into illuminated haze.
            for i in 0...10 {
                let x=CGFloat(i)*w/9-w*0.055+CGFloat(sin(angle))*10*scale
                let base=h*CGFloat(0.26+Double(i*7%5)*0.051)
                let span=CGFloat(9+i%3*13)
                brush.x=x
                brush.y=base
                brush.poly(ink(0x0c0b10,0.42),-span,0,0,-span*0.42,span,0,span,h/scale,-span,h/scale)
                brush.poly(ink(0x110e11,0.32),0,-span*0.42,span,0,span,h/scale,0,h/scale)
                brush.line(hue.opacity(0.10),0.8,-span,0,0,-span*0.42)
                brush.line(hue.opacity(0.13),0.7,0,-span*0.42,0,125)
                for k in 0...2 { brush.dot(hue.opacity(0.48),-span*0.45,CGFloat(10+k*6),1.5,2.4) }
            }
            for side:CGFloat in [-1,1] {
                brush.x=w*(0.5+side*0.49)+CGFloat(sin(angle))*scale*6
                brush.y=h*(side>0 ? 0.30:0.23)
                brush.poly(ink(0x0e0d10,0.88),-34,-h/scale,34,-h/scale,34,0,0,18,-34,0)
                brush.line(ink(0xed3127,0.7),1.0,-17*side,-90,-17*side,6)
                brush.line(ink(0xffb1a3,0.7),1.0,-17*side,6,-17*side,17)
                for j in 0...2 {
                    let x = -side*CGFloat(3+j*5)
                    brush.line(ink(0x180f11),0.9,x,8,x,CGFloat(42+j*18))
                }
            }
            for i in 0...16 {
                let f=Double(i)
                brush.x=CGFloat((i*97+20)%400)/400*w+CGFloat(sin(f*83+time*0.18))*6
                brush.y=h*CGFloat(0.28+Double(i*37%47)/100)+CGFloat(sin(f*7+time*0.44))*9
                let r=CGFloat(2+i%4)
                brush.poly(ink(0x140e11,0.65),-r,-r*0.5,0,-r,r,-r*0.5,r,r,0,r*1.6,-r,r)
                brush.line(hue.opacity(0.3),0.8,-r,-r*0.5,0,-r)
            }
            for i in 0...36 {
                let f = Double(i)
                let px = CGFloat((i*179+5)%397)/397*w
                let py = (f*0.36-time*0.013).truncatingRemainder(dividingBy:1)
                let pulse=0.56+sin(time*1.6+f*72)*0.38
                let width=CGFloat(0.9+Double(i%3)*0.45)
                brush.x=px+scale*CGFloat(sin(time*0.28+f))*8
                brush.y=h*CGFloat(py-floor(py))
                brush.dot(hue.opacity(pulse),0,0,width,width)
            }
            if surge>0 { context.fill(Path(CGRect(origin:.zero,size:size)),with:.color(ice.opacity(0.13*surge))) }
        }.ignoresSafeArea().allowsHitTesting(false)
    }
}

struct Chamber<Labels:View>:View {
    let index:Int
    let run:Run
    let motion:Motion
    let angle:Double
    let time:Double
    let entry:Double
    let victory:Double
    let flash:Double
    let blocked:Cell?
    let action:(Cell)->Void
    let turn:(Int,Double)->Void
    let step:(Cell)->Void
    let captions:()->Labels
    @GestureState private var drag:CGFloat = 0

    func frame(_ context:GraphicsContext,_ size:CGSize) {
        let room=rooms[index]
        let deck=decks[index]
        let camera=Camera(size,index,angle+Double(drag)*0.009)
        let (old,new,t)=motion.sample(time,run)
        let u=camera.unit
        let arrival = eased((time-entry)/0.6)
        let missed = time < motion.end ? motion.miss:nil
        let powered=new.powered(room)
        let pulse = old.active != new.active ? sin(t*Double.pi):0
        let wave = CGFloat(sin(time*2.7))
        let legal = vectors.map { advance(index,new,$0).bot }
        var brush=Painter(ctx:context,u:u)
        let phase = clamp01(victory/1.45)
        let cliffs=isCliff(index)
        for p in camera.depth {
            let pt=camera.center(p)
            brush.x=pt.x
            let delay=CGFloat(p.x+p.y)*0.025
            let lift = CGFloat(eased((arrival-Double(delay))*1.45))
            brush.y=pt.y+(1-lift)*u*CGFloat(1.5+delay*6)
            let symbol=room.tile(p)
            let dist=Double(abs(p.x-deck.exit.x)+abs(p.y-deck.exit.y))
            let light=max(0,1-abs(dist-phase*16)*0.55)
            brush.pillar(camera,p,new.active,max(pulse,phase>0 ? light:0))
            if symbol=="#" {
                brush.wall(camera,blocked==p ? flash:0)
            } else if cliffs {
                if p==new.bot && missed==nil && victory<=0 {
                    for d in vectors where landing(index,new,d) == .miss {
                        brush.guardEdge(camera,d,ink(0xff443a),0.11)
                    }
                }
            } else if room.open(p) {
                for d in vectors where room.tile(p+d)==" " {
                    let seam = (20..<24).contains(index) && new.active && !(p+d).inside
                        && room.open(geometryStep(p,d,index-20,true))
                    let warning = flash>0 && blocked==p+d && p==new.bot
                    let rim = seam ? ice:ink(0xffefcf)
                    brush.guardEdge(camera,d,ink(0x302929),0.13)
                    brush.guardEdge(camera,d,warning ? ink(0xff473b):rim,warning ? 0.14:0.064)
                }
            }
            if symbol=="X" {
                brush.diamond(ink(0x482840),0.85,0)
                for a:CGFloat in [-1,1] { brush.line(ink(0xff7c86),0.14,-0.36*a,-0.20,0.36*a,0.20) }
            }
            if deck.pads.contains(p) {
                if index>=28 {
                    let satisfied = new.reaches(p,room) == new.wantsSignal(p,room)
                    let color = symbol=="N" ? ink(0xff5574) : warm
                    brush.diamond(satisfied ? ice:color,0.97,0)
                    brush.diamond(ink(0x272336),0.82,0)
                    brush.diamond(color,0.67,0)
                    brush.diamond(ink(0x29233c),0.47,0)
                    if new.wantsSignal(p,room) { brush.diamond(color,0.25,0) }
                } else { brush.socket(new.cubes.contains(p)) }
            }
            if symbol=="E" {
                brush.gate(powered)
                brush.ring((powered ? ice:violet).opacity(0.7),0.54+wave*0.08,-0.25+wave*0.11,0.04)
            }
            if cliffs && legal.contains(p) && tier(index,p)>tier(index,new.bot) {
                brush.ring(ice,0.77+wave*0.08,-0.03,0.09)
                brush.glow(ice,0,0,1.9,1.1)
            }
            if legal.contains(p) && p != new.bot && symbol != "E" && victory<=0 {
                brush.dot(ice,0,0,0.25,0.15)
                brush.ring(ice.opacity(0.55),0.24+wave*0.05,0,0.028)
            }
        }
        let altitude=CGFloat(1-arrival)*u*2.1
        for p in new.chips {
            let pt=camera.center(p)
            brush.x=pt.x
            brush.y=pt.y+wave*u*0.12+altitude
            brush.chip()
        }
        for i in new.cubes.indices {
            let p=new.cubes[i]
            let a=camera.center(old.cubes[i]), b=camera.center(p)
            let progress=CGFloat(t)
            brush.x=a.x+(b.x-a.x)*progress
            brush.y=a.y+(b.y-a.y)*progress+altitude
            let docked=deck.pads.contains(p) && new.wantsSignal(p,room)
            brush.crate(camera,docked)
            if docked && old.cubes[i] != p { brush.ring(ice.opacity(1-t),0.6+progress,0,0.06) }
        }
        if flash>0, let p=blocked, room.tile(p) != "#" {
            let pt=camera.center(room.tile(p)==" " ? new.bot:p)
            brush.x=pt.x
            brush.y=pt.y
            brush.ring(ink(0xff5142).opacity(flash),0.68+CGFloat(1-flash)*0.43,0,0.10)
        }
        let a=camera.center(old.bot), b=camera.center(new.bot)
        let travel=CGFloat(t)
        let distance=abs(old.bot.x-new.bot.x)+abs(old.bot.y-new.bot.y)
        let dropping=tier(index,new.bot) != tier(index,old.bot)
        let shifting=distance>1 && !dropping && index>=16
        let pushing=old.cubes != new.cubes && distance>0 && !dropping
        let ascent=CGFloat(eased((victory-0.18)/0.9))
        let fall:CGFloat = missed != nil ? min(1,travel*3) : (dropping ? CGFloat(sin(t*Double.pi)):0)
        let forward:CGFloat = (b.x-a.x)/max(u,abs(b.x-a.x))
        let recoil=pushing && index<4 && !new.active
        let landing=CGFloat(max(0,1-abs(t-0.9)*10))
        let pose=Stance(time:time,progress:t,heading:recoil ? -forward:forward,
                        walking:distance==1 && !recoil,pushing:pushing,
                        drop:fall,impact:dropping ? landing:0,alert:CGFloat(flash))
        // The feet translate on the floor plane. Only a change of deck has
        // a vertical trajectory. Long spatial moves phase between endpoints.
        let along:CGFloat = shifting ? (travel<0.5 ? 0:1):travel
        let heightDelta=CGFloat(tier(index,new.bot)-tier(index,old.bot))*4.8*camera.tilt*u
        let fallDelay = heightDelta*along*(along-1)
        brush.x=a.x+(b.x-a.x)*along
        brush.y=a.y+(b.y-a.y)*along+altitude+fallDelay
        if let d=missed {
            let tx=camera.a*CGFloat(d.x)+camera.b*CGFloat(d.y)
            let ty = -camera.b*CGFloat(d.x)+camera.a*CGFloat(d.y)
            brush.x += tx*u*min(1.7,travel*3.2)
            brush.y += ty*camera.tilt*u*min(1.7,travel*3.2) + travel*travel*size.height*0.78
            brush.u=u*(1-travel)
            if travel < 0.97 { brush.robot(new.active,pose) }
        } else if ascent<1 {
            let scale:CGFloat = shifting ? abs(2*travel-1):1
            if shifting || (recoil && distance>1) {
                let trail = CGFloat(sin(Double.pi*t))
                brush.line(ice.opacity(Double(trail)*0.46),0.065,(a.x-brush.x)/u,(a.y-brush.y)/u,(b.x-brush.x)/u,(b.y-brush.y)/u)
                brush.glow(ice,0,-0.6,1.8*trail,2.4*trail)
            }
            brush.dot(ink(0x0b1020,0.52),0,0.04,1.35*scale*(1-fall),0.58*scale*(1-fall))
            brush.y -= ascent*2*u
            brush.u=u*(1-ascent)*scale
            if brush.u>0.01 { brush.robot(new.active,pose) }
        }
        brush.u=u
        if old.chips.count>new.chips.count {
            brush.x=b.x
            brush.y=b.y
            for k in 0..<7 {
                let theta=Double(k)*2*Double.pi/7
                let r = CGFloat(t)*1.24
                let w = CGFloat(1-t)*0.24
                brush.dot(warm,r*CGFloat(cos(theta)),-0.62-r+r*CGFloat(sin(theta)),w,w)
            }
        }
        if let _=missed {
            let f=sin(t*Double.pi)
            context.fill(Path(CGRect(origin:.zero,size:size)),with:.color(ink(0xb10f0a,0.17*f)))
        }
        if pulse>0 { brush.ring(ice.opacity(1-t),0.6+CGFloat(t)*1.8,-0.2,0.05) }
        if victory>0 {
            let exit=camera.center(deck.exit)
            brush.x=exit.x
            brush.y=exit.y
            let glow=CGFloat(sin(phase*Double.pi))
            brush.glow(ice,0,-1.3,2+glow*4,2+glow*6)
            for i in 0...25 {
                let v=Double(i)*2.399
                let radius = CGFloat(phase)*CGFloat(2+i%4)
                let x=radius*CGFloat(cos(v))
                let y=radius*CGFloat(sin(v))*0.55-ascent*2
                brush.dot(i%3==0 ? warm:ice,x,y,0.13*glow,0.13*glow)
            }
            brush.ring(ice.opacity(1-phase),CGFloat(phase)*7,0,0.095)
        }
    }

    var body:some View {
        GeometryReader { geo in
            ZStack {
                Canvas { context,size in frame(context,size) }
                captions().allowsHitTesting(false)
            }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance:0)
                    .updating($drag) { value,state,_ in
                        let delta=value.translation
                        state=abs(delta.width)>abs(delta.height)*2.8 ? delta.width:0
                    }
                    .onEnded { v in
                        let x=v.translation.width
                        let y=v.translation.height
                        if abs(y)>=13 && abs(x)<=abs(y)*2.8 {
                            if y<0 { step(x<0 ? Cell(-1,0):Cell(0,-1)) }
                            else { step(x<0 ? Cell(0,1):Cell(1,0)) }
                        } else if abs(x)>9 {
                            let n=abs(x)>30 ? (x>0 ? 1:-1) : 0
                            turn(n,Double(x)*0.009)
                        } else if abs(v.translation.height)<12 {
                            let camera=Camera(geo.size,index,angle)
                            let p=camera.pick(v.location,run)
                            if p.inside || isCliff(index) { action(p) }
                        }
                    })
        }
    }
}
