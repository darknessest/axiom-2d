import Foundation

struct ParadoxChecks {
    static func run() {
        func advance(_ s:inout Paradox,_ ticks:Int) {
            for _ in 0..<ticks { _=s.step(1.0/120) }
        }
        let origin=TouchPoint(x:0,y:0)
        func drag(_ s:inout Paradox,_ x:Double,_ y:Double,_ dx:Double,_ dy:Double) {
            for i in 0...24 {
                let k=Double(i)/24
                s.touch(TouchPoint(x:x+dx*k,y:y+dy*k))
                advance(&s,2)
            }
        }
        func orbit(_ s:inout Paradox,_ sign:Double) {
            for i in 0...60 {
                let a=sign*Double(i)*Double.pi/30
                s.touch(TouchPoint(x:120*cos(a),y:120*sin(a)))
                advance(&s,3)
            }
        }
        for stage in 1...3 {
            var s=Paradox(stage:stage)
            advance(&s,480)
            s.touch(origin)
            advance(&s,720)
            s.lift()
            for _ in 0..<6 {
                drag(&s,-45,60,0,-169)
                advance(&s,210)
                s.lift()
            }
            precondition(!s.won)
        }

        // Two movements at right angles cannot tear the sun. The first
        // gesture remains recorded after the second attempt fails.
        var tear=Paradox(stage:1)
        drag(&tear,0,0,130,0)
        tear.lift()
        drag(&tear,0,0,0,-130)
        advance(&tear,360)
        tear.lift()
        precondition(!tear.won)
        drag(&tear,0,0,-130,0)
        advance(&tear,156)
        tear.lift()
        advance(&tear,150)
        precondition(tear.won)

        var pair=Paradox(stage:2)
        drag(&pair,-103,85,0,-170)
        pair.lift()
        advance(&pair,200)
        precondition(!pair.won)
        drag(&pair,108,-75,0,150)
        pair.lift()
        advance(&pair,160)
        precondition(pair.won)

        for sign in [-1.0,1.0] {
            var sun=Paradox(stage:3)
            orbit(&sun,sign)
            sun.lift()
            orbit(&sun,sign)
            advance(&sun,550)
            sun.touch(origin)
            sun.lift()
            precondition(!sun.won)
            orbit(&sun,-sign)
            advance(&sun,360)
            precondition(!sun.won)
            sun.touch(origin)
            sun.lift()
            advance(&sun,150)
            precondition(sun.won)
        }
    }
}
