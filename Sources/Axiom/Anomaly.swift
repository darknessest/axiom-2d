import Foundation

// A machine changes which law is local after its first successful use.
// Render and input consume the same state, including in fixed-step replays.
protocol Anomaly {
    init(stage:Int)
    var won:Bool { get }
    var energy:Double { get }
    var instruction:String { get }
    var title:String { get }
    var note:String { get }
    var discovery:String { get }
    mutating func touch(_ p:TouchPoint)
    mutating func lift()
    mutating func step(_ dt:Double) -> Cue?
    #if !AXIOM_TEST
    func draw(_ brush:Painter)
    #endif
}
extension Fracture:Anomaly {}
extension Singularity:Anomaly {}
extension Paradox:Anomaly {}
extension Inversion:Anomaly {}

func aftermath(_ act:Int,_ phase:Int) -> (any Anomaly)? {
    guard (1...3).contains(phase) else { return nil }
    switch act {
    case 0:return Fracture(stage:phase)
    case 1:return Singularity(stage:phase)
    case 2:return Paradox(stage:phase)
    default:return Inversion(stage:phase)
    }
}

struct Record {
    var mask:Int
    func complete(_ act:Int,_ phase:Int) -> Bool {
        mask & (1 << (act*4+phase)) != 0
    }
    func accessible(_ act:Int,_ phase:Int) -> Bool {
        phase==0 || complete(act,phase-1)
    }
    func next(_ act:Int) -> Int {
        for phase in 0...3 where !complete(act,phase) { return phase }
        return 0
    }
    // A v0.9.0 discovery counts as completing the opening of its chapter.
    static func migrate(_ legacy:Int) -> Int {
        var result=0
        for i in 0...3 where legacy & (1<<i) != 0 { result |= 1<<(i*4) }
        return result
    }
}
