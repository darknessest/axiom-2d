import Foundation
import SwiftUI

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
