struct FractureChecks {
    static func run() {
        func advance(_ f:inout Fracture,_ n:Int) {
            for _ in 0..<n { _=f.step(1.0/120) }
        }
        func sweep(_ f:inout Fracture,_ a:Double,_ b:Double,_ c:Double,_ d:Double) {
            f.touch(TouchPoint(x:a,y:b))
            f.touch(TouchPoint(x:c,y:d))
            f.lift()
        }
        for stage in 1...3 {
            var f=Fracture(stage:stage)
            advance(&f,500)
            f.touch(TouchPoint(x:0,y:0))
            advance(&f,420)
            f.lift()
            for _ in 0..<4 {
                sweep(&f,0,155,0,-155)
                advance(&f,190)
            }
            precondition(!f.won)
        }
        var rewind=Fracture(stage:1)
        for side in [-125.0,125.0] {
            rewind.touch(TouchPoint(x:side,y:128))
            rewind.touch(TouchPoint(x:side,y:-60))
            advance(&rewind,360)
            rewind.lift()
            if side<0 { precondition(!rewind.won) }
        }
        advance(&rewind,125)
        precondition(rewind.won)

        var pair=Fracture(stage:2)
        sweep(&pair,0,-85,-140,-85)
        advance(&pair,228)
        sweep(&pair,0,85,140,85)
        advance(&pair,210)
        precondition(pair.won)
        var together=Fracture(stage:2)
        sweep(&together,0,-85,-140,-85)
        sweep(&together,0,85,-140,85)
        advance(&together,600)
        precondition(!together.won)

        for sign in [-1.0,1.0] {
            var sky=Fracture(stage:3)
            for p in [(110,0),(78,78),(0,110),(-78,78),(-110,0)] {
                sky.touch(TouchPoint(x:Double(p.0),y:sign*Double(p.1)))
            }
            sky.lift()
            sweep(&sky,0,-60,0,10)
            advance(&sky,150)
            precondition(!sky.won)
            sweep(&sky,0,-60,0,98)
            advance(&sky,120)
            precondition(sky.won)
        }
    }
}
