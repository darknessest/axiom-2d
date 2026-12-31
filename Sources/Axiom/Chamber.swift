import Foundation
import SwiftUI

struct Chamber<Labels:View>:View {
    let index:Int
    let run:Run
    let motion:Motion
    let signals:[CrystalTransfer]
    let angle:Double
    let time:Double
    let entry:Double
    let victory:Double
    let flash:Double
    let blocked:Cell?
    let tapStep:(Cell)->Void
    let changeReach:()->Void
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
        let clock=motion.clock(time)
        let recovery=motion.ejected || motion.miss != nil
        let origin=recovery && time>=motion.end ? motion.end:entry
        let arrival = eased((time-origin)/0.58)
        let missed = time < motion.end ? motion.miss:nil
        let shot=time<motion.end ? motion.flight:nil
        let contact=motion.boxArrival
        let pending=signals.filter { $0.start<=time && time<$0.end }.count
        let descending=tier(index,new.bot) != tier(index,old.bot)
        let collecting=clock>=CrystalTransfer.pickup(descending)
        let chips=collecting ? new.chips:old.chips
        let loaded=deck.crystals-chips.count-pending
        let powered=(clock<contact ? old:new).powered(room) && pending==0
        let pulse = old.active != new.active ? sin(t*Double.pi):0
        let wave = CGFloat(sin(time*2.7))
        let visible=clock>0.70 || old==new
        let options:[Step]=visible && index<5 ? vectors.map { stepResult(index,new,$0) }:[]
        let legal=options.compactMap { $0.destination?.bot }
        let showing=visible && missed==nil && shot==nil && victory<=0
        var aim:(Cell,Cell,Bool)?
        var risk:Cell?
        if showing && index<4 {
            for i in vectors.indices where new.cubes.contains(new.bot+vectors[i]) {
                let p=new.bot+vectors[i]
                guard let j=new.cubes.firstIndex(of:p) else { continue }
                switch options[i] {
                case .moved(let final) where final.bot==new.bot && room.tile(new.bot-vectors[i])=="#":
                    let moving=final.cubes.indices.last(where:{final.cubes[$0] != new.cubes[$0]}) ?? j
                    aim=(p,final.cubes[moving],true)
                case .lost(let final): aim=(p,final.cubes[j],false)
                case .fell: risk=p
                default:break
                }
            }
        }
        var brush=Painter(ctx:context,u:u)
        let sequence=Extraction(age:victory)
        let phase=clamp01((victory-Extraction.release)/0.69)
        let cliffs=isCliff(index)
        func near(_ d:Cell) -> Bool {
            camera.a*CGFloat(d.y)-camera.b*CGFloat(d.x)>0
        }
        func fieldImpact(_ p:Cell,_ d:Cell) -> Double {
            let struck=blocked==p+d && (p==new.bot || new.cubes.contains(p))
            var hit=0.0
            if old.cubes != new.cubes {
                for i in new.cubes.indices where old.cubes[i] != new.cubes[i] {
                    let delta=new.cubes[i]-old.cubes[i]
                    let heading=Cell(delta.x.signum(),delta.y.signum())
                    if p==new.cubes[i] && d==heading {
                        hit=max(hit,1-abs(clock-contact)*7)
                    } else if p==new.bot && old.bot==new.bot && d+heading==Cell(0,0) {
                        hit=max(hit,1-abs(clock-0.21)*6)
                    }
                }
            }
            return max(hit,struck ? flash:0)
        }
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
            if room.wall(p) {
                let pending = shot.map { $0.offset(p)>$0.position(clock) } ?? false
                if !new.rubble.contains(p) || (pending && !old.rubble.contains(p)) {
                    brush.wall(camera,symbol=="%",blocked==p ? flash:0)
                    if let (cube,_,safe)=aim, p==new.bot-(cube-new.bot) {
                        brush.ring(safe ? warm:ink(0xff443a),0.65+wave*0.06,-0.98,0.065)
                    }
                } else { brush.rubble() }
            }
            for d in vectors where room.field(p,d) && !near(d) {
                brush.barrier(camera,d,time,fieldImpact(p,d))
            }
            if p==new.bot && showing && index<5 {
                for i in vectors.indices {
                    let d=vectors[i]
                    switch options[i] {
                    case .fell(_,let fallDirection):
                        brush.guardEdge(camera,fallDirection,ink(0xff4539),0.105)
                    case .moved where room.tile(p+d)==" ":
                        brush.guardEdge(camera,d,ice,0.085)
                    default:break
                    }
                }
            }
            if symbol=="X" { brush.hazard(camera) }
            if deck.pads.contains(p) {
                brush.socket(camera,(clock<contact ? old:new).cubes.contains(p))
            }
            if (12..<16).contains(index) && "ACD".contains(symbol) {
                let paired=new.active && room.tile(new.bot)==symbol
                brush.resonator(camera,symbol,new.active,paired,wave)
            }
            if (20..<24).contains(index) && room.open(p) {
                for d in vectors where !(p+d).inside && (d.x != 0)==new.active {
                    let light=index>=22 ? violet:ice
                    brush.guardEdge(camera,d,night,0.16)
                    brush.guardEdge(camera,d,light,0.082)
                }
            }
            if new.active && (16..<20).contains(index) && room.open(p) {
                // A stride preserves the parity of both coordinates.
                // Thin mint registration marks show the current sublattice.
                if (p.x-new.bot.x)%2==0 && (p.y-new.bot.y)%2==0 {
                    for d in vectors { brush.guardEdge(camera,d,ice.opacity(0.78),0.046) }
                }
            }
            if new.active && (24..<28).contains(index) {
                // The two fixed lines of the reflections are physical
                // markings. The room can turn without changing either axis.
                if p.y==3 { brush.mark(camera,violet,0.07,-0.46,0,0.46,0) }
                if index>=26 && p.x==3 { brush.mark(camera,ice,0.07,0,-0.46,0,0.46) }
            }
            if symbol=="O" { brush.spindle(camera,time,new.active) }
            if symbol=="E" && victory<=0 {
                brush.gate(powered,time,sequence,deck.crystals,loaded)
            }
            if showing && legal.contains(p) && vectors.contains(p-new.bot) && symbol != "E" {
                brush.dot(ice,0,0,0.25,0.15)
                brush.ring(ice.opacity(0.55),0.24+wave*0.05,0,0.028)
            }
        }
        func rise(_ p:Cell) -> CGFloat {
            let delay=Double(p.x+p.y)*0.025
            return CGFloat((1-eased((arrival-delay)*1.45))*(1.5+delay*6))*u
        }
        let altitude=rise(new.bot)
        if cliffs {
            let level=tier(index,new.bot)
            let locked=deckLocked(index,new)
            let wasLocked=deckLocked(index,old) && !descending
            let retract=CGFloat(eased((clock-0.68)/0.31))
            let lift=locked ? CGFloat(1):(wasLocked ? 1-retract:0)
            for (p,d) in deck.lips where tier(index,p)==level {
                let point=camera.center(p)
                brush.x=point.x
                brush.y=point.y+rise(p)
                if lift>0 { brush.safetyRail(camera,d,lift) }
                else {
                    brush.guardEdge(camera,d,ice.opacity(0.50),0.056)
                }
            }
            if index==4 && showing && !locked && clock>=0.97 && arrival>=0.96 {
                for (p,d) in deck.lips where p==new.bot {
                    let target=dropTarget(index,p,d,new.active)
                    if let to=target ?? dropTarget(index,p,d,!new.active) {
                        brush.guide(camera,p,to,target != nil,time)
                    }
                }
            }
        }
        for p in chips {
            let pt=camera.center(p)
            brush.x=pt.x
            brush.y=pt.y+wave*u*0.12+rise(p)
            brush.chip()
        }
        if let (from,to,safe)=aim {
            let at=camera.center(safe ? to:from)
            brush.x=at.x
            brush.y=at.y+rise(safe ? to:from)
            brush.lock(safe ? warm:ink(0xff443a),0.80+wave*0.065,safe ? 0:-0.53)
        }
        // A turn can reverse the order of two overlapping cubes. Sort
        // their feet at the current instant, including a partial slide.
        func travelFraction(_ i:Int) -> CGFloat {
            let start=old.cubes[i], end=new.cubes[i]
            if start==end { return 1 }
            if let flight=shot { return flight.travel(start,end,clock) }
            return motion.slide(clock,caught:deck.pads.contains(end))
        }
        let fractions=new.cubes.indices.map { travelFraction($0) }
        func foot(_ i:Int) -> CGFloat {
            let a=camera.center(old.cubes[i]).y
            return a+(camera.center(new.cubes[i]).y-a)*fractions[i]
        }
        for i in new.cubes.indices.sorted(by:{ foot($0)<foot($1) }) {
            let p=new.cubes[i], start=old.cubes[i]
            let a=camera.center(start), b=camera.center(p)
            let moving=start != p
            let progress=fractions[i]
            brush.x=a.x+(b.x-a.x)*progress
            brush.y=a.y+(b.y-a.y)*progress+rise(p)
            let out=motion.ejected && shot != nil && room.tile(p)==" "
            if !out && brush.u>0.01 { brush.contactShadow(camera) }
            if let flight=shot, moving {
                if out {
                    let fall=CGFloat(clamp01((clock-contact)/(1-contact)))
                    brush.y += fall*fall*size.height*0.68
                    brush.u=u*(1-fall*fall)
                } else {
                    // A brief lift clears a single gap. Staying on the deck
                    // keeps the mass grounded for the rest of the slide.
                    let d=flight.direction
                    let count=abs(start.x-p.x)+abs(start.y-p.y)
                    var tile=start
                    for k in 1...max(1,count) {
                        tile=tile+d
                        if room.tile(tile)==" " {
                            let q=CGFloat(k)-CGFloat(count)*progress
                            brush.y -= max(0,1-q*q)*0.34*u
                        }
                    }
                }
            }
            if brush.u<0.01 { brush.u=u; continue }
            let docked=deck.pads.contains(p) && progress>=1
            brush.crate(camera,docked)
            brush.u=u
            if risk==p { brush.ring(ink(0xff443a),0.81+wave*0.1,-0.76,0.07) }
            if docked && moving {
                let snap=CGFloat(clamp01((clock-contact)/(1-contact)))
                brush.lock(ice.opacity(Double(1-snap)),1.02-0.29*snap,-0.48)
            }
        }
        if let flight=shot {
            let d=flight.direction
            let dx=camera.a*CGFloat(d.x)+camera.b*CGFloat(d.y)
            let dy=(-camera.b*CGFloat(d.x)+camera.a*CGFloat(d.y))*camera.tilt
            for p in new.rubble.subtracting(old.rubble) {
                let at=camera.center(p)
                brush.x=at.x
                brush.y=at.y
                let impact=flight.impactTime(p)
                brush.burst((clock-impact)/0.54,dx,dy)
            }
        }
        if flash>0, let p=blocked, !room.wall(p), room.tile(p) != " " {
            let pt=camera.center(room.tile(p)==" " ? new.bot:p)
            brush.x=pt.x
            brush.y=pt.y
            brush.ring(ink(0xff5142).opacity(flash),0.68+CGFloat(1-flash)*0.43,0,0.10)
        }
        let a=camera.center(old.bot), b=camera.center(new.bot)
        let travel=CGFloat(t)
        let distance=abs(old.bot.x-new.bot.x)+abs(old.bot.y-new.bot.y)
        let dropping=descending
        let orbiting=index>=32 && old.active && new.active && distance>0
        let shifting=distance>1 && index>=12 && index<28
        if (28..<32).contains(index) && showing && new.lastStep != Cell(0,0) {
            brush.x=b.x
            brush.y=b.y+altitude
            brush.memory(camera,new.lastStep,new.active)
        }
        let pushing=old.cubes != new.cubes && !dropping && (index<4 || old.cubes.contains(new.bot))
        let fall:CGFloat = missed != nil ? min(1,travel*3) : (dropping ? CGFloat(sin(t*Double.pi)):0)
        let forward:CGFloat = (b.x-a.x)/max(u,abs(b.x-a.x))
        let recoil=pushing && index<4 && !new.active
        let landing=CGFloat(max(0,1-abs(clock-0.89)*9))
        let heading=shot.map { camera.a*CGFloat($0.direction.x)+camera.b*CGFloat($0.direction.y) } ?? (recoil ? -forward:forward)
        let pose=Stance(time:time,progress:t,heading:heading,
                        walking:distance==1 && !recoil,pushing:pushing,
                        drop:fall,impact:dropping ? landing:CGFloat(sequence.rails)*0.49,alert:CGFloat(flash))
        // The feet translate on the floor plane. Only a change of deck has
        // a vertical trajectory. Long spatial moves phase between endpoints.
        let descent=CGFloat(clamp01(clock/0.84))
        let kick=CGFloat(clamp01((clock-0.08)/0.92))
        let ground=recoil ? kick*(2-kick):travel
        let along:CGFloat = shifting ? (travel<0.5 ? 0:1):(dropping ? descent:ground)
        var location=camera.fallPoint(old.bot,new.bot,along)
        if orbiting {
            location=camera.quarterTurn(old.bot,new.bot,travel)
        }
        brush.x=location.x
        brush.y=location.y+altitude
        if let d=missed {
            let tx=camera.a*CGFloat(d.x)+camera.b*CGFloat(d.y)
            let ty = -camera.b*CGFloat(d.x)+camera.a*CGFloat(d.y)
            var gravity=CGFloat(clock)
            // A failed glide still travels to the last solid tile. A
            // resonant misstep falls from the far copy of the mark.
            if old.active && (8..<16).contains(index) {
                let edge=earlyTarget(index,old,d)-d
                if edge != old.bot {
                    let end=camera.center(edge)
                    let part=CGFloat(clamp01(clock/0.48))
                    if index<12 {
                        brush.x=a.x+(end.x-a.x)*part
                        brush.y=a.y+(end.y-a.y)*part
                    } else {
                        if part>0.5 { brush.x=end.x; brush.y=end.y }
                        brush.u=u*abs(2*part-1)
                    }
                    gravity=CGFloat(clamp01((clock-0.48)/0.52))
                }
            }
            brush.x += tx*u*min(1.7,gravity*2.7)
            brush.y += ty*camera.tilt*u*min(1.7,gravity*2.7) + gravity*gravity*size.height*0.78
            brush.u *= 1-gravity*gravity
            if brush.u>0.01 { brush.robot(new.active,pose) }
        } else if victory<=0 {
            let scale:CGFloat = shifting ? abs(2*travel-1):1
            if shifting || orbiting || (recoil && distance>1) {
                let trail = CGFloat(sin(Double.pi*t))
                brush.glow(ice,0,-0.6,1.8*trail,2.4*trail)
            }
            brush.dot(ink(0x0b1020,0.52),0,0.04,1.35*scale*(1-fall),0.58*scale*(1-fall))
            brush.u=u*scale
            if brush.u>0.01 { brush.robot(new.active,pose) }
        }
        brush.u=u
        // The near curtain passes in front of the cargo and the robot’s boots.
        for (p,d) in deck.fields where near(d) {
            let v=camera.center(p)
            brush.x=v.x
            brush.y=v.y+rise(p)
            brush.barrier(camera,d,time,fieldImpact(p,d))
        }
        if recovery {
            let veil = 1-eased(abs(time-motion.end)/0.23)
            if veil>0 { context.fill(Path(CGRect(origin:.zero,size:size)),with:.color(night.opacity(veil))) }
        }
        if let _=missed {
            let f=sin(t*Double.pi)
            context.fill(Path(CGRect(origin:.zero,size:size)),with:.color(ink(0xb10f0a,0.17*f)))
        }
        brush.x=location.x
        brush.y=location.y+altitude
        if pulse>0 { brush.ring(ice.opacity(1-t),0.6+CGFloat(t)*1.8,-0.2,0.05) }
        if victory>0 {
            if sequence.focus>0 {
                context.fill(Path(CGRect(origin:.zero,size:size)),with:.color(night.opacity(0.47*sequence.focus)))
            }
            let exit=camera.center(deck.exit)
            brush.x=exit.x
            brush.y=exit.y
            brush.gate(true,time,sequence,deck.crystals,deck.crystals)
            brush.extract(new.active,pose,sequence)
        } else {
            for transfer in signals { brush.signal(transfer,camera,deck,time) }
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
                        state = !isCliff(index) && abs(delta.width)>abs(delta.height)*2.8 ? delta.width:0
                    }
                    .onEnded { v in
                        let x=v.translation.width
                        let y=v.translation.height
                        if let d=swipeStep(index,run,Double(x),Double(y)) {
                            step(d)
                        } else if !isCliff(index) && abs(x)>9 && abs(x)>abs(y)*2.8 {
                            let n=abs(x)>30 ? (x>0 ? 1:-1) : 0
                            turn(n,Double(x)*0.009)
                        } else if abs(x)<=9 && abs(y)<12 && time>=motion.end {
                            // The amber bolt changes reach. It never initiates a drop.
                            let camera=Camera(geo.size,index,angle)
                            for (lip,d) in decks[index].lips where index==4 && lip==run.bot && !deckLocked(index,run) {
                                guard dropTarget(index,lip,d,run.active)==nil,
                                      let to=dropTarget(index,lip,d,!run.active) else { continue }
                                let bolt=camera.fallPoint(lip,to,0.68)
                                let radius=max(22,camera.unit*0.4)
                                if abs(v.location.x-bolt.x)<radius && abs(v.location.y-bolt.y)<radius {
                                    changeReach()
                                    return
                                }
                            }
                            if let d=camera.tappedNeighbor(v.location,run) { tapStep(d) }
                        }
                    })
        }
    }
}
