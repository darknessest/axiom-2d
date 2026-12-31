import Foundation

func now() -> Double { Date().timeIntervalSince1970 }
func clamp01(_ x:Double) -> Double { min(1,max(0,x)) }
func eased(_ x:Double) -> Double { let a = clamp01(x); return a*a*(3-2*a) }

// Distances are measured in tiles along the floor and deck heights down
// the shaft. Screen size and camera rotation never change a fall.
struct Descent {
    static let deckHeight=3.95
    static let toeOff=0.24
    static let strideSpeed=1.0/toeOff
    static let settle=0.22
    let origin:Cell
    let edge:Cell
    let direction:Cell
    let target:Cell
    let approach:Double
    let span:Double
    let reversed:Bool
    let phase:Bool
    let rotating:Bool
    let gliding:Bool
    let missed:Bool
    let speed:Double
    let limit:Double

    static func airtime(_ low:Bool) -> Double { (low ? 2.5:1.5)/strideSpeed }
    static func duration(_ low:Bool) -> Double { toeOff+airtime(low)+settle }
    static func contact(_ low:Bool) -> Double { 1-settle/duration(low) }

    init(_ index:Int,_ a:Run,_ b:Run,_ miss:Cell?) {
        missed=miss != nil
        reversed=tier(index,a.bot)>tier(index,b.bot)
        let from=reversed ? b.bot:a.bot
        let to=reversed ? a.bot:b.bot
        origin=from
        let cliff=isCliff(index)
        span=Self.airtime(cliff && a.active)
        let delta=to-from
        let d=miss ?? Cell(delta.x.signum(),delta.y.signum())
        direction=d
        let destination=miss == nil ? to:(index>=8 ? stepTarget(index,a,d):from+d)
        target=destination
        gliding=(8..<12).contains(index) && a.active
        rotating=index>=32 && a.active && missed
        phase=missed && index>=12 && destination != from+d && !rotating
        let lip=gliding ? destination-d:from
        edge=lip
        let run=Double(abs(lip.x-from.x)+abs(lip.y-from.y))
        speed=cliff ? Self.strideSpeed:(gliding ? 6.4:(a.cubes != b.cubes ? 4.9:2.85))
        approach=rotating ? 0.73:(phase ? 0.43:(run+1)/speed)
        // A shortfall meets the vertical face of the next platform.
        // Leave enough clearance for the chassis inside a one-tile well.
        var stop=Double.infinity
        if missed && !phase && !rotating {
            var p=lip+d
            for k in 1...7 {
                if !p.inside { break }
                if rooms[index].tile(p) != " " {
                    let contact=Double(k)-0.5
                    let depth=max(0,(contact-0.5)/(speed*span))
                    if depth*depth>=Double(tier(index,p)-tier(index,from)) {
                        stop=contact-0.24
                        break
                    }
                }
                p=p+d
            }
        }
        limit=stop
    }

    var duration:Double { approach+(missed ? span*1.78+0.18:span+Self.settle) }
    var release:Double { approach/duration }

    struct Frame {
        let x:Double
        let y:Double
        let height:Double
        let flight:Double
        let stride:Double
        let compression:Double
        let impactAge:Double
        let transition:Double
        let visibility:Double
    }
    func sample(_ clock:Double) -> Frame {
        let seconds=(reversed ? 1-clock:clock)*duration
        let age=seconds-approach
        let air=max(0,age/span)
        let f=missed ? air:min(1,air)
        let progress=clamp01(seconds/approach)
        let settleTime=(age-span)/Self.settle
        let compression=missed ? 0:eased(settleTime/0.28)-eased((settleTime-0.28)/0.72)
        var x=Double(origin.x), y=Double(origin.y)
        if phase || rotating {
            if progress>=0.5 { x=Double(target.x); y=Double(target.y) }
        } else {
            // Ramp up over the first half tile, then conserve the horizontal
            // velocity of the last grounded foot through the descent.
            let ramp=1/speed
            var length=seconds<ramp ? 0.5*pow(seconds/ramp,2):speed*seconds-0.5
            if !missed { length=min(length,0.5+speed*span) }
            if length>limit { length=limit-0.10*(1-exp(-5*(length-limit))) }
            x+=Double(direction.x)*length
            y+=Double(direction.y)*length
        }
        let visible=missed ? 1-eased((air-1.10)/0.65):1
        let stance=missed ? eased(air/0.62):eased(air/0.48)*(1-eased((air-0.65)/0.35))
        return Frame(x:x,y:y,height:f*f,flight:stance,stride:progress,
                     compression:compression,impactAge:settleTime,transition:eased(progress),
                     visibility:visible)
    }
}

// The final footfall is time zero, even on a queued multi-tile walk.
// These same two mechanical stops drive the physical feedback on iOS.
struct Extraction {
    static let lock = 0.26
    static let release = 0.98
    let age:Double
    var rails:Double { eased(age/Self.lock)-eased((age-Self.release)/0.42) }
    var scan:Double { eased((age-Self.lock-0.04)/0.63) }
    var discharge:Double { eased((age-Self.release)/0.41) }
    var focus:Double { eased(age/0.28)-eased((age-Self.release)/0.55) }
    var next:Double { eased((age-Self.release-0.18)/0.34) }
}

// One snapshot per tile. The same sequence drives walking, pushes and reverse motion.
struct Motion {
    var states:[Run] = []
    var start:Double = 0
    var duration:Double = 0.235
    var miss:Cell? = nil
    var flight:Shot? = nil
    var ejected:Bool { flight?.lost == true }
    var boxArrival:Double {
        if let flight { return flight.arrival/duration }
        // An ejected robot takes longer to fall than its cargo takes to slide.
        return miss == nil ? 0.94:0.43/duration
    }
    func slide(_ clock:Double,caught:Bool) -> CGFloat {
        let start=0.08*boxArrival
        return CGFloat(pushFraction((clock-start)/(boxArrival-start),caught:caught))
    }
    var end:Double { start+duration*Double(max(0,states.count-1)) }
    // Linear time is essential for gravity and constant deceleration.
    func clock(_ time:Double) -> Double {
        guard states.count>1 && time<end else { return 1 }
        let step=max(0,(time-start)/duration)
        return step-Double(Int(step))
    }
    func sample(_ time:Double,_ fallback:Run) -> (Run,Run,Double) {
        if states.count < 2 || time >= end { return (fallback,fallback,1) }
        let step = max(0,(time-start)/duration)
        let i = min(states.count-2,Int(step))
        return (states[i],states[i+1],eased(step-Double(i)))
    }
}

// Taps, short drags and horizontal camera gestures never commit a move.
func swipeStep(_ index:Int,_ state:Run,_ dx:Double,_ dy:Double) -> Cell? {
    if isCliff(index) { return cliffSwipe(index,state,dx,dy) }
    guard abs(dy)>=13 && abs(dx)<=abs(dy)*2.8 else { return nil }
    if dy<0 { return dx<0 ? Cell(-1,0):Cell(0,-1) }
    return dx<0 ? Cell(0,1):Cell(1,0)
}

struct Orbit {
    var turns = 0
    var from = 0.0
    var start = 0.0
    var target:Double { Double(turns)*Double.pi/2 }
    func angle(_ time:Double) -> Double {
        from+(target-from)*eased((time-start)/0.42)
    }
    func direction(_ d:Cell) -> Cell {
        var v = d
        for _ in 0..<((turns%4+4)%4) { v = Cell(v.y,-v.x) }
        return v
    }
    mutating func go(_ count:Int,_ offset:Double) {
        from = angle(now()) + offset
        turns += count
        start = now()
    }
}

enum Cue: String, CaseIterable {
    case step = "Step"
    case drag = "Drag"
    case crush = "Crush"
    case drop = "Drop"
    case clamp = "Clamp"
    case shield = "Shield"
}

// Push briefly against the load, then let friction bleed off the speed.
// The area under the velocity curve is one tile. A catch absorbs residual
// velocity while an unrestrained slide comes to rest on its own.
func pushFraction(_ phase:Double, caught:Bool) -> Double {
    let t=clamp01(phase)
    let drive=0.28
    let residual:Double=caught ? 0.28:0
    let peak=2/(1+residual*(1-drive))
    if t<drive { return 0.5*peak*t*t/drive }
    let remaining=1-t
    return 1-peak*remaining*(residual+0.5*(1-residual)*remaining/(1-drive))
}

// Integrate once per launch, in tiles and seconds. Each moving tile costs
// one unit of range, as does each fracture or transfer in Physics.launch.
struct Shot {
    static let release=0.11
    private static let drag=7.0
    private struct Leg {
        let start:Double
        let end:Double
        let origin:Double
        let speed:Double
    }
    let source:Cell
    let direction:Cell
    let lost:Bool
    private var legs:[Leg]=[]
    private var offsets:[Cell:Double]=[:]
    private var arrivals:[Cell:Double]=[:]
    private var transfers=0
    private(set) var distance=0.0
    private(set) var endSpeed=0.0
    private(set) var arrival=Shot.release
    var duration:Double { arrival+(lost ? 0.64:0.14) }

    init(_ old:Run,_ new:Run,_ d:Cell,lost:Bool=false) {
        source=old.bot+d
        direction=d
        self.lost=lost
        var length=0
        for i in old.cubes.indices where old.cubes[i] != new.cubes[i] {
            let v=new.cubes[i]-source
            length=max(length,v.x*d.x+v.y*d.y)
        }
        var cell=source
        offsets[cell]=0
        var energy=Double(launchRange)
        for k in 0..<length {
            cell=cell+d
            if old.cubes.contains(cell) {
                // Touching cubes trade momentum without an empty tile of travel.
                transfers+=1
                energy-=1
            } else {
                let edge=lost && (!cell.inside || k+1==length)
                let span:Double=edge ? 0.5:1
                let speed=sqrt(2*Self.drag*max(0,energy))
                energy-=span
                endSpeed=sqrt(2*Self.drag*max(0,energy))
                let end=arrival+2*span/(speed+endSpeed)
                legs.append(Leg(start:arrival,end:end,origin:distance,speed:speed))
                arrival=end
                distance+=span
                if edge { break }
                if new.rubble.contains(cell) && !old.rubble.contains(cell) { energy-=1 }
            }
            offsets[cell]=distance
            arrivals[cell]=arrival
        }
    }

    func position(_ clock:Double) -> Double {
        let seconds=clock*duration
        if let leg=legs.first(where:{ seconds<$0.end }) {
            let dt=max(0,seconds-leg.start)
            return leg.origin+dt*(leg.speed-0.5*Self.drag*dt)
        }
        // Once airborne there is no more floor friction.
        return distance+(lost ? endSpeed*max(0,seconds-arrival):0)
    }
    func offset(_ p:Cell) -> Double { offsets[p] ?? distance }
    // The last cube starts one tile farther along for each handoff.
    // Those tiles cost energy but contribute no sliding distance.
    func airborneOffset(_ clock:Double) -> Double { position(clock)+Double(transfers) }
    func impactTime(_ p:Cell) -> Double { (arrivals[p] ?? arrival)/duration }
    func travel(_ a:Cell,_ b:Cell,_ clock:Double) -> CGFloat {
        let span=Double(abs(a.x-b.x)+abs(a.y-b.y))
        let fraction=max(0,position(clock)-offset(a))/max(1,span)
        return CGFloat(lost && offsets[b]==nil ? fraction:min(1,fraction))
    }
}

// Cue times are derived from the same path and normalized contact times as
// the renderer. Multi-cube moves share a sound, scaled by the load.
struct Contact {
    let cue:Cue
    let delay:Double
    let weight:Double
}

extension Motion {
    func contacts(_ index:Int) -> [Contact] {
        let room=rooms[index]
        var result:[Contact]=[]
        for (i,pair) in zip(states,states.dropFirst()).enumerated() {
            let (a,b)=pair
            func emit(_ c:Cue,_ phase:Double,_ strength:Double) {
                result.append(Contact(cue:c,delay:(Double(i)+phase)*duration,weight:strength))
            }
            if a.active != b.active { emit(.shield,0.12,0.34); continue }
            let moving=a.cubes.indices.filter { a.cubes[$0] != b.cubes[$0] }
            let launched=flight != nil
            let walking=a.bot != b.bot
            let drop=tier(index,a.bot) != tier(index,b.bot)
            if let j=moving.first {
                let v=b.cubes[j]-a.cubes[j]
                let d=Cell(v.x.signum(),v.y.signum())
                if let flight {
                    emit(.clamp,Shot.release/duration,0.83)
                    for p in b.rubble.subtracting(a.rubble) {
                        emit(.crush,flight.impactTime(p),1)
                    }
                    for k in moving where a.cubes[k] != flight.source {
                        emit(.clamp,flight.impactTime(a.cubes[k]),0.64)
                    }
                }
                emit(.drag,launched ? Shot.release/duration:0.08*boxArrival,moving.count>1 ? 0.95:0.66)
                if !walking && !launched && room.field(a.bot,Cell(0,0)-d) {
                    emit(.shield,0.21,0.86)
                }
                if !ejected {
                    let dock=moving.contains { room.pads.contains(b.cubes[$0]) }
                    let field=moving.contains { room.field(b.cubes[$0],d) }
                    if field { emit(.shield,boxArrival,0.87) }
                    else {
                        emit(.clamp,boxArrival,dock ? 1:0.52)
                    }
                }
            }
            if ejected { emit(.drop,boxArrival,1) }
            else if let miss { emit(.drop,Descent(index,a,b,miss).release,1) }
            else if drop {
                emit(.step,Descent.toeOff/Descent.duration(a.active),0.42)
                emit(.clamp,Descent.contact(a.active),a.active ? 0.70:0.98)
            }
            else if walking {
                let delta=b.bot-a.bot
                if index<4 && !moving.isEmpty && !b.active { emit(.step,0.88,0.88) }
                else if (8..<12).contains(index) && a.active {
                    emit(.drag,0.06,0.54)
                    emit(.clamp,0.94,0.75)
                }
                else if abs(delta.x)+abs(delta.y)>1 { emit(.shield,0.48,0.5) }
                else {
                    emit(.step,0.45,0.43)
                    emit(.step,0.93,0.60)
                }
            }
        }
        if miss == nil && !ejected && states.count>1 && states.last?.won(room)==true {
            let arrival=duration*Double(states.count-1)
            result.append(Contact(cue:.clamp,delay:arrival+Extraction.lock,weight:0.64))
            result.append(Contact(cue:.shield,delay:arrival+Extraction.release,weight:0.93))
        }
        return result
    }
}

// A pickup can outlive its step, including during queued swipes.
struct CrystalTransfer {
    let source:Cell
    let slot:Int
    let start:Double
    static let duration=0.43
    var end:Double { start+Self.duration }
    static func pickup(_ falling:Bool,_ low:Bool) -> Double { falling ? Descent.contact(low):0.80 }
    static func offset(_ slot:Int,_ count:Int) -> CGFloat {
        (CGFloat(slot)-CGFloat(count-1)*0.5)*0.32
    }
}

extension Motion {
    func transfers(_ index:Int,_ count:Int) -> [CrystalTransfer] {
        var signals:[CrystalTransfer]=[]
        for (i,pair) in zip(states,states.dropFirst()).enumerated() {
            let (a,b)=pair
            guard a.chips.count>b.chips.count else { continue }
            let drop=tier(index,a.bot) != tier(index,b.bot)
            let phase=CrystalTransfer.pickup(drop,a.active)
            signals.append(CrystalTransfer(source:b.bot,slot:count-a.chips.count,
                                           start:start+(Double(i)+phase)*duration))
        }
        return signals
    }
}
