// Physics regression tests. No rendering, delays or random input.
struct Machines {
    static func run() {
        let dt=1.0/120
        let migrated=Record(mask:Record.migrate(13))
        precondition(migrated.next(0)==1 && migrated.next(1)==0 && migrated.next(3)==1)
        precondition(migrated.accessible(0,1) && !migrated.accessible(0,2))
        for act in 0...3 {
            for phase in 1...3 {
                let m=LabClock()
                m.start(act,phase)
                precondition(m.scene.anomaly != nil && m.scene.phase==phase)
                _=m.advance(1.0)
                _=m.advance(1.5)
                precondition(!m.scene.won && m.scene.age<0.21)
                m.start(act,phase)
                precondition(m.scene.age==0 && m.scene.finger==nil)
            }
        }
        func wait(_ s:inout Experiment,_ ticks:Int) {
            for _ in 0..<ticks { _=s.step(dt) }
        }
        let center=TouchPoint(x:0,y:0)
        for act in 0..<4 {
            var idle=Experiment(act:act)
            wait(&idle,1200)
            precondition(!idle.won)
            idle.touch(center)
            wait(&idle,1200)
            precondition(!idle.won)
        }
        for start in stride(from:0,to:200,by:13) {
            var bell=Experiment(act:0)
            wait(&bell,start)
            bell.touch(center)
            wait(&bell,390)
            precondition(!bell.won && bell.bell.charge>0.8)
            bell.lift()
            wait(&bell,240)
            precondition(bell.won)
        }
        var well=Experiment(act:1)
        for p in [TouchPoint(x:0,y:-140),TouchPoint(x:121,y:70),TouchPoint(x:-121,y:70)] {
            well.touch(p)
            wait(&well,230)
            well.lift()
        }
        precondition(well.won && well.swarm.hits==30)
        for radius in [60.0,111,160] {
            var clock=Experiment(act:2)
            let point=TouchPoint(x:radius,y:0)
            clock.touch(point)
            wait(&clock,600)
            precondition(!clock.won && clock.orrery.joined)
            clock.lift()
            wait(&clock,120)
            clock.touch(point)
            wait(&clock,600)
            precondition(clock.won)
        }
        var ship=Experiment(act:3)
        ship.touch(center)
        ship.touch(TouchPoint(x:0,y:158))
        precondition(abs(ship.drive.hull-ship.drive.piston*2/3)<0.0001)
        ship.touch(center)
        precondition(abs(ship.drive.hull)<0.0001)
        ship.lift()
        for n in 1...6 {
            ship.touch(center)
            ship.touch(TouchPoint(x:0,y:120))
            ship.lift()
            wait(&ship,85)
            precondition(ship.drive.piston==0 && ship.won==(n==6))
        }
        let slow=LabClock(),fast=LabClock()
        for runner in [slow,fast] { runner.scene.touch(center) }
        for n in 0...48 { _=slow.advance(1+Double(n)/24) }
        for n in 0...120 { _=fast.advance(1+Double(n)/60) }
        precondition(abs(slow.scene.bell.angle-fast.scene.bell.angle)<0.05)
    }
}
