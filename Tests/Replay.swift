// Run with the pure Swift sources in the repository root using Tests/replay.sh
@main struct Replay {
    static func main() {
        let answers = Array(CommandLine.arguments.dropFirst())
        precondition(answers.count == rooms.count)
        let first = Run(rooms[0])
        let west = Cell(-1,0), east = Cell(1,0), north = Cell(0,-1)
        precondition(advance(0,first,west).bot == first.bot)
        precondition(obstruction(0,first,west,nil).reason.contains("rim"))
        let besideWall = advance(0,first,north)
        precondition(advance(0,besideWall,east).bot == besideWall.bot)
        let wall = obstruction(0,besideWall,east,nil)
        precondition(rooms[0].tile(wall.point) == "#" && wall.reason.contains("wall"))
        precondition(advance(0,first,east).bot == Cell(0,3))
        var corner = first
        corner.bot = Cell(4,3)
        corner.cubes = [Cell(3,3)]
        precondition(advance(0,corner,west).bot == corner.bot)
        precondition(obstruction(0,corner,west,nil).reason.contains("recoil"))
        corner.active = true
        precondition(advance(0,corner,west).bot == Cell(3,3))
        let ledge = Run(rooms[4])
        precondition(landing(4,ledge,west) == .miss)
        for i in rooms.indices {
            let r = rooms[i]
            var state = Run(r)
            for key in answers[i] {
                precondition(!state.won(r))
                // Check all four choices along each solution, including failed moves.
                for direction in vectors {
                    let trial = advance(i,state,direction)
                    precondition(r.open(trial.bot) && trial.cubes.allSatisfy { r.open($0) })
                    if trial.bot == state.bot {
                        precondition(trial.cubes == state.cubes)
                        if !isCliff(i) || landing(i,state,direction) != .miss {
                            precondition(!obstruction(i,state,direction,nil).reason.isEmpty)
                        }
                    }
                }
                if key == "!" { state.active.toggle() }
                else {
                    let d = vectors[Array("LUDR").firstIndex(of:key)!]
                    let next = advance(i,state,d)
                    precondition(next.bot != state.bot)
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
