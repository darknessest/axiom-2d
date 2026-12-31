let fieldRooms: [Room] = [
    Room(title: "Free Drift", scope: "World", law: "Gravity tide",
         tip: "Cubes gather speed with each step. Gold holds them.",
         hint: "The second pulse carries farther.",
         map: ["       ",
               " ##  # ",
               " B..T.#",
               "       ",
               " P.E#  ",
               " ....  ",
               "   ##  "]),
    Room(title: "Counterweight", scope: "World", law: "Gravity tide",
         tip: "A push breaks the drift. A second step doubles it.",
         hint: "For an instant, the current and the crossing coincide.",
         map: ["   ##  ",
               "   T.. ",
               "   .## ",
               "B.....#",
               " P...+.",
               " ...E. ",
               "  ###  "]),
    Room(title: "Docking Bay", scope: "World", law: "Gravity tide",
         tip: "Gold holds a cube until another push.",
         hint: "One berth lies outside the current.",
         map: [" ###  #",
               " P.... ",
               "  #... ",
               "#B...T#",
               "..B#...",
               " ...T..",
               "# ...E."]),
    Room(title: "Dead Reckoning", scope: "World", law: "Gravity tide",
         tip: "A collision stops the whole line.",
         hint: "Even a shadow can dam a river.",
         map: ["    .E.",
               "  #T . ",
               "BB...T.",
               "# #...#",
               "   .P..",
               "  #..+.",
               "    ## "]),
    Room(title: "Missing Steps", scope: "Player", law: "Quantum step",
         tip: "Leap two tiles with each step. Only the landing tile matters.",
         hint: "A missing stair still counts.",
         map: ["       ",
               " X ... ",
               "  .. . ",
               " . .E. ",
               "  ...+ ",
               " PX .  ",
               "       "]),
    Room(title: "Blind Spot", scope: "Player", law: "Quantum step",
         tip: "Leap two tiles with each step. Only the landing tile matters.",
         hint: "The far ridge is closer than it looks.",
         map: [" + .   ",
               "..  ...",
               " ...X..",
               "  .X  .",
               " X. EX+",
               " .. . P",
               ".X... ."]),
    Room(title: "Resonance", scope: "Player", law: "Quantum step",
         tip: "Leap two tiles with each step. Only the landing tile matters.",
         hint: "The first echo arrives a beat late.",
         map: [".+....X",
               "..   . ",
               "E  . ..",
               " ...X +",
               " +. X .",
               " .. ...",
               "  P.  ."]),
    Room(title: "Between Beats", scope: "Player", law: "Quantum step",
         tip: "Leap two tiles with each step. Only the landing tile matters.",
         hint: "The rhythm has a deliberate flaw.",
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
    let pushed = state.cubes.firstIndex(of:dest)
    if let i = pushed {
        let target = dest+d
        guard room.open(target), !state.cubes.contains(target) else { return state }
        next.cubes[i] = target
    }
    next.bot = dest
    guard tide else { return next }
    next.drifting.removeAll()
    guard state.active else { return next }

    // One step of acceleration per turn, capped at two tiles. Work from
    // the front in each substep so adjacent cubes never pass each other.
    let current = Cell(1,0)
    let order = next.cubes.indices.sorted { next.cubes[$0].x > next.cubes[$1].x }
    var moving = Set(order.filter { $0 != pushed && !room.pads.contains(next.cubes[$0]) })
    for phase in 0..<2 {
        for i in order where moving.contains(i) {
            if phase == 1 && !state.drifting.contains(state.cubes[i]) { continue }
            let target = next.cubes[i]+current
            guard room.open(target), target != dest, !next.cubes.contains(target) else {
                moving.remove(i)
                continue
            }
            next.cubes[i] = target
            if room.pads.contains(target) { moving.remove(i) }
        }
    }

    // A stationary cube stops the whole line. A moving one does not.
    for i in order where moving.contains(i) {
        let p = next.cubes[i]
        let ahead = p+current
        guard room.open(ahead), ahead != dest else { continue }
        if next.cubes.contains(ahead) && !next.drifting.contains(ahead) { continue }
        next.drifting.insert(p)
    }
    return next
}
