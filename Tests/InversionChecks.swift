import Foundation

struct InversionChecks {
    static func run() {
        let o=TouchPoint(x:0,y:0)
        func wait(_ s:inout Inversion,_ ticks:Int) {
            for _ in 0..<ticks { _=s.step(1.0/120) }
        }
        func pull(_ s:inout Inversion,_ x:Double,_ y:Double) {
            s.touch(o)
            s.touch(TouchPoint(x:x,y:y))
            s.lift()
        }
        for stage in 1...3 {
            var s=Inversion(stage:stage)
            for _ in 0...8 {
                pull(&s,0,145)
                wait(&s,180)
            }
            precondition(!s.won)
        }
        var debt=Inversion(stage:1)
        for a in Inversion.roots {
            pull(&debt,a.x,a.y)
            wait(&debt,265)
        }
        precondition(debt.broken==3 && debt.won)
        var two=Inversion(stage:2)
        pull(&two,0,80)
        precondition(two.horizontal && !two.vertical)
        pull(&two,0,65)
        pull(&two,-100,0)
        wait(&two,170)
        precondition(two.won)
        for sign in [1.0,-1.0] {
            var sky=Inversion(stage:3)
            for j in 0...72 {
                let a=sign*Double(j)*Double.pi/24
                sky.touch(TouchPoint(x:100*cos(a),y:100*sin(a)))
                wait(&sky,2)
                if j==24 { precondition(!sky.curled && !sky.won) }
            }
            precondition(sky.curled && !sky.won)
            sky.lift()
            wait(&sky,340)
            precondition(sky.won)
        }
    }
}
