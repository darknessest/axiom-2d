// Run with the pure Swift sources in the repository root using Tests/replay.sh
@main struct Replay {
    static func main() {
        let answers = Array(CommandLine.arguments.dropFirst())
        precondition(answers.count == rooms.count)
        let first = Run(rooms[0])
        let west = Cell(-1,0), east = Cell(1,0), north = Cell(0,-1)
        let south=Cell(0,1)
        guard case .blocked=stepResult(0,first,west) else { fatalError("walked through stripes") }
        precondition(route(0,first,Cell(2,3)) == [east])
        let fired=advance(0,first,east)
        precondition(fired.bot==first.bot && fired.cubes.contains(Cell(5,3)))
        precondition(fired.rubble==[Cell(3,3)] && first.rubble.isEmpty)
        precondition(route(0,fired,Cell(3,3)) == [east,east])
        var exposed=advance(0,advance(0,fired,east),east)
        guard case let .fell(scene,back)=stepResult(0,exposed,north) else { fatalError("missing recoil fall") }
        precondition(back==south && scene.cubes.contains(Cell(3,1)))
        precondition(route(0,exposed,Cell(3,2)) == [north])
        exposed.active=true
        precondition(advance(0,exposed,north).bot==Cell(3,2))
        guard case let .lost(flying)=stepResult(1,Run(rooms[1]),east) else { fatalError("missed ejection") }
        precondition(!flying.cubes[0].inside && flying.rubble.contains(Cell(6,5)))
        var chain=first
        chain.cubes=[Cell(2,3),Cell(3,3)]
        chain.rubble.insert(Cell(3,3))
        precondition(advance(0,chain,east).cubes==[Cell(2,3),Cell(5,3)])
        guard case .lost=launch(rooms[0],first,1,south) else { fatalError("shot flew over two gaps") }
        var brace=Run(rooms[3])
        brace.bot=Cell(1,1)
        let stopped=advance(3,brace,east)
        precondition(stopped.cubes.contains(Cell(6,1)) && stopped.rubble.contains(Cell(3,1)))
        var tide=Run(rooms[12])
        tide.active=true
        tide=advance(12,tide,east)
        precondition(tide.cubes==[Cell(2,2)] && tide.drifting==[Cell(2,2)])
        tide=advance(12,tide,east)
        precondition(tide.cubes==[Cell(4,2)] && tide.drifting.isEmpty && tide.won(rooms[12]))
        var seam=Run(rooms[20])
        seam.bot=Cell(0,3)
        guard case .fell=stepResult(20,seam,west) else { fatalError("closed rim") }
        seam.active=true
        precondition(advance(20,seam,west).bot==Cell(6,3))
        // Check every exposed floor edge in every room with the power off.
        for i in rooms.indices {
            let r=rooms[i]
            var sample=Run(r)
            sample.cubes=[]
            for x in 0..<7 {
                for y in 0..<7 where r.open(Cell(x,y)) {
                    sample.bot=Cell(x,y)
                    for d in vectors where r.tile(sample.bot+d)==" " {
                        if isCliff(i), case .drop=landing(i,sample,d) { continue }
                        guard case let .fell(_,dir)=stepResult(i,sample,d), dir==d else { fatalError(r.title) }
                    }
                }
            }
        }
        for i in rooms.indices {
            let r = rooms[i]
            var state = Run(r)
            for key in answers[i] {
                precondition(!state.won(r))
                // Check all four choices along each solution, including failed moves.
                for direction in vectors {
                    let trial = advance(i,state,direction)
                    precondition(trial.open(r,trial.bot) && trial.cubes.allSatisfy { trial.open(r,$0) })
                    if case .blocked=stepResult(i,state,direction) {
                        precondition(trial==state)
                        precondition(!obstruction(i,state,direction,nil).reason.isEmpty)
                    }
                }
                if key == "!" { state.active.toggle(); state.drifting=[] }
                else {
                    let d = vectors[Array("LUDR").firstIndex(of:key)!]
                    let next = advance(i,state,d)
                    precondition(next != state)
                    precondition(!next.cubes.contains(next.bot))
                    precondition(Set(next.cubes).count == next.cubes.count)
                    state = next
                }
            }
            precondition(state.won(r),r.title)
            print("Passed " + r.title)
        }
    }
}
