// Run with the pure Swift sources in the repository root using Tests/replay.sh
@main struct Replay {
    static func main() {
        Machines.run()
        FractureChecks.run()
        SingularityChecks.run()
        ParadoxChecks.run()
        InversionChecks.run()
        let answers = Array(CommandLine.arguments.dropFirst())
        precondition(answers.count == rooms.count)
        precondition(resumeRoom(-1,0)==0 && resumeRoom(-1,8)==8)
        precondition(resumeRoom(2,8)==2 && resumeRoom(0,8)==0)
        precondition(resumeRoom(13,8)==8 && resumeRoom(-1,rooms.count)==rooms.count-1)
        precondition(resumeRoom(rooms.count-1,rooms.count)==rooms.count-1)
        let first = Run(rooms[0])
        let west = Cell(-1,0), east = Cell(1,0), north = Cell(0,-1)
        let south=Cell(0,1)
        guard case .blocked=stepResult(0,first,west) else { fatalError("walked through steel") }
        precondition(adjacentStep(0,first,Cell(2,3))==east)
        precondition(adjacentStep(0,first,Cell(3,3))==nil)
        let fired=advance(0,first,east)
        precondition(adjacentStep(0,fired,Cell(2,3))==east)
        precondition(adjacentStep(0,fired,Cell(3,3))==nil)
        precondition(fired.bot==first.bot && fired.cubes.contains(Cell(5,3)))
        precondition(fired.rubble==[Cell(3,3)] && first.rubble.isEmpty)
        var exposed=advance(0,advance(0,fired,east),east)
        guard case let .fell(scene,back)=stepResult(0,exposed,north) else { fatalError("missing recoil fall") }
        precondition(back==south && scene.cubes.contains(Cell(3,1)))
        exposed.active=true
        precondition(advance(0,exposed,north).bot==Cell(3,2))
        guard case let .lost(flying)=stepResult(1,Run(rooms[1]),east) else { fatalError("missed ejection") }
        precondition(!flying.cubes[0].inside && flying.rubble.contains(Cell(6,5)))
        var chain=first
        chain.cubes=[Cell(2,3),Cell(3,3)]
        chain.rubble.insert(Cell(3,3))
        precondition(advance(0,chain,east).cubes==[Cell(2,3),Cell(5,3)])
        // The field only guards the marked side. It arrests both a robot
        // and a fired cube without erasing momentum on unguarded edges.
        precondition(rooms[0].field(first.bot,south) && !rooms[0].field(first.bot,north))
        guard case .blocked=stepResult(0,first,south) else { fatalError("walked through field") }
        guard case .fell=stepResult(0,first,north) else { fatalError("sealed an open edge") }
        guard case .blocked=launch(rooms[0],first,1,south) else { fatalError("shot through field") }
        guard case .lost=launch(rooms[0],chain,1,south) else { fatalError("shot flew over two gaps") }
        var impact=first
        impact.bot=Cell(5,2)
        guard case let .moved(arrested)=launch(rooms[0],impact,1,west) else { fatalError("no steel impact") }
        precondition(arrested.cubes[1]==first.bot && arrested.rubble.isEmpty)
        var caught=Run(rooms[1])
        caught.bot=Cell(3,6)
        let short=advance(1,caught,north)
        precondition(short.bot==caught.bot && short.cubes==[Cell(3,4)])
        // Animation and feedback share the impact clock, including rapid
        // motion through more than one tile and the final magnetic catch.
        let timing=Shot(first,fired,east)
        let shot=Motion(states:[first,fired],duration:timing.duration,flight:timing)
        let events=shot.contacts(0)
        let crack=events.first { $0.cue == .crush }!
        precondition(abs(timing.position(crack.delay/shot.duration)-timing.offset(Cell(3,3)))<0.0001)
        precondition(events.filter { $0.cue == .crush }.count==1)
        precondition(events.last!.cue == .clamp && events.last!.delay>crack.delay)
        let arrest=Motion(states:[caught,short],duration:0.43)
        precondition(arrest.contacts(1).contains { $0.cue == .shield })
        let miss=Motion(states:[first,first],duration:1.04,miss:north)
        precondition(miss.contacts(0).map { $0.cue } == [.drop])
        let walking=Motion(states:[fired,advance(0,fired,east),advance(0,advance(0,fired,east),east)],duration:0.265)
        precondition(walking.contacts(0).filter { $0.cue == .step }.count==4)
        for frame in 0...120 {
            let time=Double(frame)/120*shot.duration
            let sample=shot.sample(time,fired)
            let clock=shot.clock(time)
            precondition((0...1).contains(clock) && (0...1).contains(sample.2))
            if frame>0 {
                let previous=shot.clock(Double(frame-1)/120*shot.duration)
                let travel=timing.position(clock)
                let before=timing.position(previous)
                precondition(travel>=before && travel-before<0.1)
            }
        }
        let contact=shot.boxArrival
        precondition(abs(timing.position(contact)-3)<0.00001)
        precondition(abs(events.last!.delay-timing.arrival)<0.00001)
        // The break consumes energy. Speed drops at contact, then friction
        // continues to slow the crate until the magnet takes the load.
        let hit=crack.delay/shot.duration
        let incoming=timing.position(hit)-timing.position(hit-0.01)
        let outgoing=timing.position(hit+0.01)-timing.position(hit)
        precondition(incoming>outgoing && outgoing>timing.position(contact)-timing.position(contact-0.01))
        let transfer=Shot(chain,advance(0,chain,east),east)
        precondition(transfer.offset(Cell(3,3))==0 && transfer.distance==2)
        precondition(transfer.travel(Cell(3,3),Cell(5,3),0.25)>0)
        let lost=Shot(Run(rooms[1]),flying,east,lost:true)
        let lip=lost.arrival/lost.duration
        precondition(lost.distance==3.5 && lost.endSpeed>0)
        precondition(abs(lost.position(lip+0.2)+lost.position(lip)-2*lost.position(lip+0.1))<0.00001)
        // A second cube crossing the edge must leave from its own lip.
        var tandem=Run(rooms[1])
        tandem.cubes.append(Cell(4,5))
        guard case let .lost(pair)=stepResult(1,tandem,east) else { fatalError("missing transfer") }
        let finalShot=Shot(tandem,pair,east,lost:true)
        let release=finalShot.arrival/finalShot.duration
        precondition(abs(finalShot.airborneOffset(release)-3.5)<0.00001)
        precondition(pushFraction(0,caught:false)==0 && pushFraction(1,caught:false)==1)
        precondition(pushFraction(0.99,caught:false)>pushFraction(0.99,caught:true))
        var previousSpeed=0.0
        for frame in 1...100 {
            let t=Double(frame)/100
            let speed=pushFraction(t,caught:false)-pushFraction(t-0.01,caught:false)
            precondition(speed>0)
            if frame<=28 { precondition(speed>previousSpeed) }
            if frame>29 { precondition(speed<previousSpeed) }
            previousSpeed=speed
        }
        var brace=Run(rooms[3])
        brace.bot=Cell(1,1)
        let stopped=advance(3,brace,east)
        precondition(stopped.cubes.contains(Cell(6,1)) && stopped.rubble.contains(Cell(3,1)))
        precondition(rooms.dropFirst(4).allSatisfy { Run($0).cubes.isEmpty && $0.pads.isEmpty })
        var echo=Run(rooms[28])
        echo=advance(28,echo,east)
        precondition(echo.lastStep==east)
        echo.active=true
        precondition(stepTarget(28,echo,south)==echo.bot+east+south)
        precondition(advance(28,echo,west)==echo)
        precondition(!rooms[32].open(Cell(3,3)))
        var seam=Run(rooms[20])
        seam.bot=Cell(0,3)
        guard case .fell=stepResult(20,seam,west) else { fatalError("closed rim") }
        precondition(adjacentStep(20,seam,Cell(1,3))==east)
        seam.active=true
        precondition(adjacentStep(20,seam,Cell(6,3))==nil)
        precondition(adjacentStep(20,seam,Cell(-1,3))==nil)
        precondition(adjacentStep(20,seam,Cell(1,3))==east)
        precondition(adjacentStep(20,seam,Cell(2,3))==nil)
        var leap=Run(rooms[16])
        leap.active=true
        precondition(adjacentStep(16,leap,leap.bot+east)==nil)
        precondition(advance(20,seam,west).bot==Cell(6,3))
        // Free Fall locks only the departure lips of unfinished decks.
        var shaft=Run(rooms[4])
        precondition(cliffSwipe(4,shaft,0,60)==nil)
        shaft.active=true
        guard case .blocked=stepResult(4,shaft,south) else { fatalError("skipped crystal") }
        shaft=advance(4,advance(4,shaft,east),east)
        precondition(!deckLocked(4,shaft))
        let landingPad=Cell(4,4)
        precondition(adjacentStep(4,shaft,landingPad)==nil)
        precondition(landing(4,shaft,south) == .drop(landingPad))
        shaft.active=false
        precondition(cliffSwipe(4,shaft,0,60)==nil)
        guard case .fell=stepResult(4,shaft,south) else { fatalError("short stride reached the far deck") }
        // A shortfall and a clean landing must be indistinguishable until
        // contact. Reverse playback follows the same points back to the lip.
        func close(_ a:Double,_ b:Double) -> Bool { abs(a-b)<0.00001 }
        func checkFall(_ i:Int,_ start:Run,_ d:Cell,_ pad:Cell) {
            var end=start
            end.bot=pad
            let path=Descent(i,start,end,nil)
            let undo=Descent(i,end,start,nil)
            let strike=Descent.contact(start.active)
            precondition(close(path.duration,Descent.duration(start.active)))
            let lip=path.sample(path.release)
            precondition(close(lip.height,0))
            precondition(close(lip.x,Double(start.bot.x)+0.5*Double(d.x)))
            precondition(close(lip.y,Double(start.bot.y)+0.5*Double(d.y)))
            for n in 0...40 {
                let t=Double(n)/40
                let phase=path.release+(strike-path.release)*t
                let down=path.sample(phase), up=undo.sample(1-phase)
                precondition(close(down.height,t*t) && close(up.height,down.height))
                precondition(close(down.x,up.x) && close(down.y,up.y))
                precondition(close(down.x,lip.x+(Double(pad.x)-lip.x)*t))
                precondition(close(down.y,lip.y+(Double(pad.y)-lip.y)*t))
            }
            precondition(close(path.sample(1).compression,0))
            let motion=Motion(states:[start,end],duration:path.duration)
            let sound=motion.contacts(i).first { $0.cue == .clamp }!
            precondition(close(sound.delay,path.approach+path.span))
            precondition(close(CrystalTransfer.pickup(true,start.active),strike))
        }
        let failure=Descent(4,shaft,shaft,south)
        precondition(close(failure.sample(failure.release).height,0))
        precondition(failure.sample(1).height>2 && failure.sample(1).visibility==0)
        precondition(failure.sample(1).y<3.5)
        let plunge=Descent(0,first,first,north)
        precondition(plunge.sample(1).height>2 && plunge.sample(1).y<2)
        var glide=Run(rooms[8])
        glide.active=true
        let track=Descent(8,glide,glide,east)
        precondition(track.edge==earlyTarget(8,glide,east)-east)
        precondition(close(track.sample(track.release).x,Double(track.edge.x)+0.5))
        var echoFall=Run(rooms[28])
        echoFall.active=true
        echoFall.lastStep=east
        let diagonal=Descent(28,echoFall,echoFall,south)
        precondition(diagonal.target==echoFall.bot+south+east && diagonal.phase)
        for i in 4...7 {
            let r=rooms[i]
            var state=Run(r)
            state.chips=[]
            for x in 0..<7 {
                for y in 0..<7 where r.open(Cell(x,y)) {
                    state.bot=Cell(x,y)
                    for d in vectors where launchEdge(i,state.bot,d) {
                        for active in [true,false] {
                            state.active=active
                            if let pad=dropTarget(i,state.bot,d,active) {
                                checkFall(i,state,d,pad)
                                precondition(tier(i,pad)==tier(i,state.bot)+1)
                                precondition(cliffSwipe(i,state,0,60)==d)
                                let dx=Double(d.x-d.y)*48
                                precondition(cliffSwipe(i,state,dx,32)==d)
                                precondition(cliffSwipe(i,state,120,0)==nil)
                                precondition(cliffSwipe(i,state,-120,18)==nil)
                            } else {
                                guard case .fell=stepResult(i,state,d) else { fatalError(r.title) }
                            }
                        }
                    }
                }
            }
        }
        let scan=Extraction(age:Extraction.lock)
        precondition(scan.rails==1 && scan.scan==0 && scan.next==0)
        let discharge=Extraction(age:Extraction.release)
        precondition(discharge.scan==1 && discharge.discharge==0 && discharge.next==0)
        let ready=Extraction(age:1.6)
        precondition(ready.rails==0 && ready.discharge==1 && ready.next==1 && ready.focus==0)
        // Check every exposed floor edge in the two chapters with fields.
        for i in 0..<8 {
            let r=rooms[i]
            var sample=Run(r)
            var sealed=0, exposedEdges=0
            sample.cubes=[]
            sample.chips=[]
            for x in 0..<7 {
                for y in 0..<7 where r.open(Cell(x,y)) {
                    sample.bot=Cell(x,y)
                    for d in vectors where r.tile(sample.bot+d)==" " {
                        if r.field(sample.bot,d) {
                            sealed+=1
                            guard case .blocked=stepResult(i,sample,d) else { fatalError(r.title) }
                            sample.active=true
                            guard case .blocked=stepResult(i,sample,d) else { fatalError(r.title) }
                            if isCliff(i) {
                                precondition(landing(i,sample,d) == .miss)
                            } else {
                                precondition(!r.open(stepTarget(i,sample,d)))
                            }
                            sample.active=false
                            continue
                        }
                        if isCliff(i), case .drop=landing(i,sample,d) { continue }
                        exposedEdges+=1
                        guard case let .fell(_,dir)=stepResult(i,sample,d), dir==d else { fatalError(r.title) }
                    }
                }
            }
            precondition(sealed>0 && exposedEdges>0,r.title)
        }
        for i in rooms.indices {
            let r = rooms[i]
            var state = Run(r)
            precondition(swipeStep(i,state,0,0)==nil && swipeStep(i,state,7,-6)==nil)
            precondition(swipeStep(i,state,90,5)==nil)
            var routeStates=[state]
            for key in answers[i] {
                precondition(!state.won(r))
                // Check all four choices along each solution, including failed moves.
                for direction in vectors {
                    let trial = advance(i,state,direction)
                    precondition(trial.open(r,trial.bot) && trial.cubes.allSatisfy { trial.open(r,$0) })
                    if case .blocked=stepResult(i,state,direction) {
                        precondition(trial==state)
                        precondition(!obstruction(i,state,direction).reason.isEmpty)
                    }
                }
                if key == "!" { state.active.toggle() }
                else {
                    let d = vectors[Array("LUDR").firstIndex(of:key)!]
                    let dx=Double(d.x-d.y)*48, dy=Double(d.x+d.y)*30
                    guard let swipe=swipeStep(i,state,dx,dy), swipe==d else { fatalError(r.title) }
                    let next = advance(i,state,swipe)
                    precondition(next != state)
                    precondition(!next.cubes.contains(next.bot))
                    precondition(Set(next.cubes).count == next.cubes.count)
                    state = next
                }
                routeStates.append(state)
            }
            precondition(state.won(r),r.title)
            let final=Motion(states:routeStates,start:0,duration:0.34)
            let count=r.cells("+").count
            let signals=final.transfers(i,count)
            precondition(signals.count==count)
            for (slot,signal) in signals.enumerated() {
                precondition(signal.slot==slot && r.tile(signal.source)=="+")
                precondition(signal.start>0 && signal.start<final.end)
            }
            let cues=final.contacts(i).suffix(2)
            precondition(cues.first?.cue == .clamp && cues.first?.delay == final.end+Extraction.lock)
            precondition(cues.last?.cue == .shield && cues.last?.delay == final.end+Extraction.release)
            print("Passed " + r.title)
        }
    }
}
