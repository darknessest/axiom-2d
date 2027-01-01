import Foundation

// Each machine runs continuously, in seconds and drawing units. Contact
// changes the equations of motion, never the positions of the targets.
struct Bell {
    var angle = -0.22, speed = 0.0
    var breaks = [-1.0,-1.0]
    var strike = -10.0
    var won:Bool { breaks[0]>=0 && breaks[1]>=0 }
    var energy:Double { 0.5*speed*speed+15*(1-cos(angle)) }
    var charge:Double { clamp01(energy/9) }
    mutating func tick(_ dt:Double,_ held:Bool,_ t:Double) -> Cue? {
        // A small escapement keeps the resting swing visible. Under touch
        // the damping term changes sign. A governor limits its top speed.
        let gain=held ? 2.15*(1-energy/14) : (energy<0.37 ? 0.65 : -0.29)
        speed += dt*(-15*sin(angle)+gain*speed)
        angle += speed*dt
        let side=angle<0 ? 0:1
        if abs(angle)>=0.87 && breaks[side]<0 {
            angle=side==0 ? -0.87:0.87
            strike=t
            if !held && abs(speed)>0.87 {
                breaks[side]=t
                speed *= -0.91
                return .crush
            }
            speed *= -0.85
            return .shield
        }
        // The safety stop is beyond the broken pane.
        if abs(angle)>1.30 {
            angle=angle<0 ? -1.30:1.30
            speed *= -0.78
        }
        return nil
    }
}

// Clocks ordinarily advance together, preserving their phase differences.
// Neighbouring magnets lock when aligned. Touch arrests the chosen assembly.
struct Orrery {
    var phase=[-0.8,1.35,3.3]
    var gear=[0,1,2]
    var held = -1
    var lastLock = -10.0
    var won:Bool { gear[0]==gear[1] && gear[1]==gear[2] }
    var joined:Bool { gear[0]==gear[1] || gear[0]==gear[2] || gear[1]==gear[2] }
    static func radius(_ i:Int) -> Double { 63+Double(i)*48 }
    func arrested(_ i:Int) -> Bool { held>=0 && gear[i]==gear[held] }
    mutating func grip(_ x:Double,_ y:Double) {
        let r=sqrt(x*x+y*y)
        held=r<87 ? 0:(r<135 ? 1:2)
    }
    mutating func tick(_ dt:Double,_ t:Double) -> Cue? {
        for i in 0...2 where !arrested(i) { phase[i] += dt*1.65 }
        guard held>=0 && !won else { return nil }
        for i in 0...2 where !arrested(i) {
            if cos(phase[i]-phase[held])>0.996 {
                let moving=gear[i]
                for j in 0...2 where gear[j]==moving {
                    phase[j]=phase[held]
                    gear[j]=gear[held]
                }
                // A contact welds the shafts and ejects the brake. The next
                // contact needs a new gesture.
                held = -1
                lastLock=t
                return .clamp
            }
        }
        return nil
    }
}

// A sealed craft with an internal mass twice the mass of its hull. During
// the pull, the centre of mass stays fixed. The back reaction disappears
// on spring return. A closed stroke therefore translates the whole craft.
struct Drive {
    var piston=0.0, hull=0.0, origin=0.0, rest=0.0
    var speed=0.0
    var won=false
    var stroke=0
    static let dock=242.0
    mutating func grip(_ y:Double) { origin=y; rest=piston }
    mutating func pull(_ y:Double) {
        let next=max(-61,min(61,rest+(y-origin)*0.85))
        // A stop constrains both masses. Keep the original grip so a
        // round trip, even past the rail limit, cannot generate thrust.
        let center=hull-piston*2/3
        hull=max(-20,min(257,center+next*2/3))
        piston=(hull-center)*1.5
    }
    mutating func tick(_ dt:Double,_ down:Bool) -> Cue? {
        if down { speed=0; return nil }
        if piston != 0 || speed != 0 {
            speed -= dt*(piston*270+speed*27)
            piston += dt*speed
            if abs(piston)<0.48 && abs(speed)<17 {
                piston=0
                speed=0
                stroke+=1
                if hull>=Self.dock-11 { won=true }
                return .clamp
            }
        }
        return nil
    }
}

struct TouchPoint {
    var x:Double
    var y:Double
}

struct Experiment {
    let act:Int
    let phase:Int
    var anomaly:(any Anomaly)?
    init(act:Int,phase:Int=0) {
        self.act=act
        self.phase=phase
        anomaly=aftermath(act,phase)
    }
    var bell=Bell()
    var orrery=Orrery()
    var drive=Drive()
    var swarm=Gravity()
    var finger:TouchPoint?
    var firstTouch = -1.0
    var age=0.0, completed = -1.0, released = -10.0, lastSound = -10.0
    var won:Bool { completed>=0 }
    var finale:Double { won ? age-completed : -1 }
    var energy:Double {
        if won { return 1 }
        if let anomaly { return clamp01(anomaly.energy) }
        switch act {
        case 0:return bell.charge
        case 1:return swarm.energy
        case 2:return orrery.joined ? 0.72:(orrery.held>=0 ? 0.42:0)
        default:return clamp01(drive.hull/Drive.dock)
        }
    }
    mutating func touch(_ p:TouchPoint) {
        guard !won else { return }
        if firstTouch<0 { firstTouch=age }
        if phase>0 { finger=p; anomaly?.touch(p); return }
        if finger==nil {
            if act==2 { orrery.grip(p.x,p.y) }
            if act==3 { drive.grip(p.y) }
        }
        finger=p
        if act==3 { drive.pull(p.y) }
    }
    mutating func lift() {
        if finger != nil && !won { anomaly?.lift() }
        finger=nil
        orrery.held = -1
        released=age
    }
    mutating func step(_ dt:Double) -> Cue? {
        age+=dt
        var cue:Cue?
        let down=finger != nil && !won
        if phase>0 {
            guard !won else { return nil }
            cue=anomaly?.step(dt)
            if anomaly?.won==true {
                completed=age
                return cue ?? .clamp
            }
            return cue
        }
        var complete=false
        switch act {
        case 0:
            cue=bell.tick(dt,down,age)
            complete=bell.won
        case 1:
            let old=swarm.hits
            swarm.tick(dt,finger?.x ?? 0,finger?.y ?? 0,down)
            if swarm.hits>old && age-lastSound>0.09 { cue = .step }
            complete=swarm.won
        case 2:
            cue=orrery.tick(dt,age)
            complete=orrery.won
        default:
            cue=drive.tick(dt,down)
            complete=drive.won
        }
        if complete && !won {
            completed=age
            if cue==nil { cue = .clamp }
        }
        if cue != nil { lastSound=age }
        return cue
    }
}

// Retain fractional seconds across frames. Cap catch-up after suspension
// so returning from the system menu never solves an experiment offscreen.
final class LabClock {
    var scene=Experiment(act:0)
    var descending=false
    var last=0.0, remainder=0.0
    func start(_ act:Int,_ phase:Int=0) {
        scene=Experiment(act:act,phase:phase)
        last=0
        remainder=0
    }
    func advance(_ stamp:Double) -> Cue? {
        guard stamp>last else { return nil }
        if last>0 { remainder += min(0.20,stamp-last) }
        last=stamp
        let dt=1.0/120.0
        var cue:Cue?
        while remainder>=dt {
            if let event=scene.step(dt) { cue=event }
            remainder-=dt
        }
        return cue
    }
}
