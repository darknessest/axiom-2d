import Foundation

func now() -> Double { Date().timeIntervalSince1970 }
func clamp01(_ x:Double) -> Double { min(1,max(0,x)) }
func eased(_ x:Double) -> Double { let a = clamp01(x); return a*a*(3-2*a) }

// One snapshot per tile. The same sequence drives walking, pushes and reverse motion.
struct Motion {
    var states:[Run] = []
    var start:Double = 0
    var duration:Double = 0.235
    var miss:Cell? = nil
    var ejected = false
    var shot = false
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

// Distance along a single line of impact drives the projectile, the instant
// each barrier breaks, and the hand-off between colliding cubes.
struct Shot {
    let source:Cell
    let direction:Cell
    let distance:Double
    let position:Double
    let progress:Double

    init?(_ old:Run,_ new:Run,_ t:Double) {
        guard old.bot==new.bot, old.cubes != new.cubes,
              let i=old.cubes.indices.first(where:{old.cubes[$0] != new.cubes[$0]}) else { return nil }
        let delta=new.cubes[i]-old.cubes[i]
        let d=Cell(delta.x.signum(),delta.y.signum())
        source=old.bot+d
        direction=d
        var length=1
        for j in old.cubes.indices where old.cubes[j] != new.cubes[j] {
            let v=new.cubes[j]-(old.bot+d)
            length=max(length,v.x*d.x+v.y*d.y)
        }
        distance=Double(length)
        let elapsed=clamp01((t-0.135)/0.73)
        // Friction dissipates the initial impulse. The last part of the
        // travel is slower, with a little velocity left for the catch.
        progress=elapsed*(1.72-0.72*elapsed)
        position=Double(length)*progress
    }
    func offset(_ p:Cell) -> Double {
        let v=p-source
        return Double(v.x*direction.x+v.y*direction.y)
    }
    func impactTime(_ p:Cell) -> Double {
        let q=clamp01(offset(p)/distance)
        return 0.135+0.73*(1.72-sqrt(1.72*1.72-2.88*q))/1.44
    }
    func travel(_ a:Cell,_ b:Cell) -> CGFloat {
        CGFloat(clamp01((position-offset(a))/max(1,offset(b)-offset(a))))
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
            let launched=shot || ejected
            let walking=a.bot != b.bot
            let drop=tier(index,a.bot) != tier(index,b.bot)
            if let j=moving.first {
                let v=b.cubes[j]-a.cubes[j]
                let d=Cell(v.x.signum(),v.y.signum())
                if launched {
                    emit(.clamp,0.10,0.83)
                    if let flight=Shot(a,b,0) {
                        for p in b.rubble.subtracting(a.rubble) {
                            emit(.crush,flight.impactTime(p),1)
                        }
                        for k in moving where a.cubes[k] != flight.source {
                            emit(.clamp,flight.impactTime(a.cubes[k]),0.64)
                        }
                    }
                }
                emit(.drag,launched ? 0.17:0.11,moving.count>1 ? 0.95:0.66)
                if !walking && !launched && room.field(a.bot,Cell(0,0)-d) {
                    emit(.shield,0.21,0.86)
                }
                if !ejected {
                    let dock=moving.contains { room.pads.contains(b.cubes[$0]) }
                    let field=moving.contains { room.field(b.cubes[$0],d) }
                    if field { emit(.shield,launched ? 0.865:0.94,0.87) }
                    else if dock || launched || b.drifting.isEmpty {
                        emit(.clamp,launched ? 0.865:0.94,dock ? 1:0.52)
                    }
                }
            }
            if miss != nil || ejected { emit(.drop,ejected ? 0.46:0.15,1) }
            else if drop { emit(.clamp,0.84,0.91) }
            else if walking {
                let delta=b.bot-a.bot
                if index<4 && !moving.isEmpty && !b.active { emit(.step,0.88,0.88) }
                else if abs(delta.x)+abs(delta.y)>1 { emit(.shield,0.48,0.5) }
                else {
                    emit(.step,0.45,0.43)
                    emit(.step,0.93,0.60)
                }
            }
        }
        return result
    }
}
