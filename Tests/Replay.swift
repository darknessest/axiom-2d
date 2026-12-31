// Run with the pure Swift sources in the repository root using Tests/replay.sh
@main struct Replay {
    static func main() {
        let answers = Array(CommandLine.arguments.dropFirst())
        precondition(answers.count == rooms.count)
        for i in rooms.indices {
            let r = rooms[i]
            var state = Run(r)
            for key in answers[i] {
                precondition(!state.won(r))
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
