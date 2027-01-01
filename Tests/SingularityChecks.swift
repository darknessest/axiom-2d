import Foundation

struct SingularityChecks {
    static func run() {
        let dt=1.0/120
        func wait(_ s:inout Singularity,_ n:Int) {
            for _ in 0..<n { _=s.step(dt) }
        }
        let center=TouchPoint(x:0,y:0)
        func at(_ a:Double,_ r:Double) -> TouchPoint {
            TouchPoint(x:r*cos(a),y:r*sin(a))
        }
        for i in 1...3 {
            var s=Singularity(stage:i)
            wait(&s,600)
            precondition(!s.won)
            for _ in 0..<3 {
                s.touch(center)
                wait(&s,240)
                s.lift()
                wait(&s,140)
                precondition(!s.won)
            }
        }

        func wind(_ s:inout Singularity,_ direction:Double) {
            for j in 0...48 {
                let a=direction*Double(j)*Double.pi/24
                s.touch(at(a,109))
                wait(&s,2)
            }
            s.lift()
            wait(&s,106)
        }
        var cores=Singularity(stage:1)
        wind(&cores,-1)
        wind(&cores,-1)
        wind(&cores,-1)
        precondition(!cores.won)
        wind(&cores,1)
        wind(&cores,-1)
        wait(&cores,125)
        precondition(cores.won)

        var lens=Singularity(stage:2)
        lens.touch(TouchPoint(x:-54,y:47))
        wait(&lens,180)
        lens.lift()
        wait(&lens,180)
        precondition(!lens.won)
        lens.touch(TouchPoint(x:-54,y:0))
        wait(&lens,180)
        precondition(!lens.won)
        lens.lift()
        wait(&lens,130)
        precondition(lens.won)

        var inversion=Singularity(stage:3)
        let seam = -Double.pi/2+0.35*0.75
        inversion.touch(at(seam,100))
        wait(&inversion,90)
        inversion.lift()
        wait(&inversion,90)
        precondition(!inversion.won)
        for j in 0...20 {
            inversion.touch(at(seam,100-4*Double(j)))
            wait(&inversion,4)
        }
        inversion.lift()
        wait(&inversion,160)
        precondition(inversion.won)
    }
}
