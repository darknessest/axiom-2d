let fieldRooms: [Room] = [
    Room(title: "Free Drift", scope: "World", law: "Gravity tide",
         tip: "Every step pulls all cubes one tile down-right. You can block their slide.",
         hint: "Pace back and forth to line up the cube with the pad. Then push down-left.",
         map: ["       ",
               " . . # ",
               "  ..EP ",
               "   B.. ",
               "   . T ",
               "  . .. ",
               "       "]),
    Room(title: "Counterweight", scope: "World", law: "Gravity tide",
         tip: "Every step pulls all cubes one tile down-right. You can block their slide.",
         hint: "Take one step down-right before starting the tide. Stop it after four steps.",
         map: [" .. .#.",
               " . .  .",
               "#...T .",
               " #.....",
               "B...E #",
               " P...+.",
               "..... ."]),
    Room(title: "Docking Bay", scope: "World", law: "Gravity tide",
         tip: "Every step pulls all cubes one tile down-right. You can block their slide.",
         hint: "Push the nearer cube down-left once. Let the tide do the rest.",
         map: [" ......",
               " .P ...",
               ". #..#.",
               "#B.T. .",
               "..B#...",
               " ..T...",
               "# ...E."]),
    Room(title: "Dead Reckoning", scope: "World", law: "Gravity tide",
         tip: "Every step pulls all cubes one tile down-right. You can block their slide.",
         hint: "Dock the back cube first. A pulse of gravity will make room for the second cube.",
         map: [". . E .",
               ".# ..T.",
               ". T. .#",
               " .B... ",
               " .. .  ",
               " .B ...",
               "P..## ."]),
    Room(title: "Missing Steps", scope: "Player", law: "Quantum step",
         tip: "Leap two tiles with each step. Only the landing tile matters.",
         hint: "Leap up-right from the start. Chain two more long strides before walking.",
         map: ["       ",
               " X ... ",
               "  .. . ",
               " . .E. ",
               "  ...+ ",
               " PX .  ",
               "       "]),
    Room(title: "Blind Spot", scope: "Player", law: "Quantum step",
         tip: "Leap two tiles with each step. Only the landing tile matters.",
         hint: "Reach the far ridge on foot. Leap toward the leftmost crystal from there.",
         map: [" + .   ",
               "..  ...",
               " ...X..",
               "  .X  .",
               " X. EX+",
               " .. . P",
               ".X... ."]),
    Room(title: "Resonance", scope: "Player", law: "Quantum step",
         tip: "Leap two tiles with each step. Only the landing tile matters.",
         hint: "Take one short step up-right. Leap down-right twice to approach the top crystal.",
         map: [".+....X",
               "..   . ",
               "E  . ..",
               " ...X +",
               " +. X .",
               " .. ...",
               "  P.  ."]),
    Room(title: "Between Beats", scope: "Player", law: "Quantum step",
         tip: "Leap two tiles with each step. Only the landing tile matters.",
         hint: "Jump down-right, then up-right. Use short steps to line up your next leaps.",
         map: ["  .  .X",
               "+    .X",
               ".XX....",
               "...X  +",
               " .+.EX.",
               ". .  X ",
               " . .P ."]),
]

func fieldMove(_ room:Room, _ state:Run, _ d:Cell, _ index:Int) -> Run {
    var next = state
    let tide = index < 4
    let dest = state.bot + (state.active && !tide ? d+d : d)
    guard room.open(dest) else { return state }
    if let i = state.cubes.firstIndex(of:dest) {
        let target = dest+d
        guard room.open(target), !state.cubes.contains(target) else { return state }
        next.cubes[i] = target
    }
    next.bot = dest
    if state.active && tide {
        // Process the leading edge first so a touching pair drifts together.
        let order = next.cubes.indices.sorted { next.cubes[$0].x > next.cubes[$1].x }
        for i in order {
            let target = next.cubes[i] + Cell(1,0)
            if room.open(target) && target != dest && !next.cubes.contains(target) {
                next.cubes[i] = target
            }
        }
    }
    return next
}
