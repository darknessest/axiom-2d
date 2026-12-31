// MARK: Chapters 1–2. One switch applies to the whole scope.
private func recoilRoom(_ title: String, _ hint: String, _ map: [String]) -> Room {
    Room(title: title, scope: "Player", law: "Follow Through",
         tip: "Push to kick back across gaps. Switch on to follow the cube instead.",
         hint: hint, map: map)
}

private func linkedRoom(_ title: String, _ hint: String, _ map: [String]) -> Room {
    Room(title: title, scope: "Object", law: "Entanglement",
         tip: "Push one cube at a time. Switch on to move every cube in unison.",
         hint: hint, map: map)
}

let physicsRooms: [Room] = [
    recoilRoom("First Impulse", "Push toward the wall, then round the corner. Use Follow Through to push without room for recoil.", [
        "   .## ",
        "  #.T..",
        " ..#..#",
        ". PB.# ",
        ".....E ",
        " ...## ",
        "  #.   ",
    ]),
    recoilRoom("Kickback", "Follow the cube for one push. Stand between it and the gap, then switch off and push again.", [
        "       ",
        " .#.   ",
        " .E..# ",
        "       ",
        " .#..# ",
        " #PB.. ",
        "  ..T  ",
    ]),
    recoilRoom("Chain Reaction", "Push away from each gap. Two kicks in a row take you to the last cube. Watch the wall there.", [
        " ..E   ",
        " ...   ",
        "#.BT   ",
        "   ...#",
        "#. .BT.",
        ".B .P. ",
        ".T  .. ",
    ]),
    recoilRoom("The Far Side", "Kick across the rift by docking the first cube. Walk around the second cube before pushing.", [
        "  ....E",
        "  .B.T.",
        "  #...#",
        "       ",
        "  #... ",
        " #PB.. ",
        "  ..T# ",
    ]),
    linkedRoom("Twins", "The other cube is out of reach. Link the pair before pushing your cube onto its socket.", [
        "       ",
        "  .B.T ",
        "  ...# ",
        "       ",
        " .PB.T ",
        " .#.E. ",
        "       ",
    ]),
    linkedRoom("Phase Shift", "Your cube has one extra tile to travel. Give it a head start, then link the pair.", [
        "  ...# ",
        "  .B.T ",
        "  .... ",
        "       ",
        " .PB..T",
        " .##.E.",
        "    .. ",
    ]),
    linkedRoom("Parallax", "Turn the corner together. Once the remote cube docks, unlink it to finish the longer path.", [
        "  .T.. ",
        "  ..B# ",
        "       ",
        " #...# ",
        " T.... ",
        " ...B. ",
        " .E.P. ",
    ]),
    linkedRoom("Counterpoint", "Push both cubes away from your socket until the far one docks. Unlink and circle back.", [
        "   ... ",
        "  .B.T ",
        "       ",
        " ..... ",
        " .B... ",
        " T..P# ",
        " E..#  ",
    ]),
]

func physicsMove(_ room: Room, _ state: Run, _ d: Cell, _ index: Int) -> Run {
    var next = state
    let front = state.bot + d
    guard room.open(front) else { return state }
    next.bot = front
    guard let hit = state.cubes.firstIndex(of: front) else { return next }

    if index >= 4 && state.active {
        // Simultaneous translation permits entering a cell another cube vacates.
        next.cubes = state.cubes.map { $0 + d }
        guard next.cubes.allSatisfy({ room.open($0) }) else { return state }
    } else {
        let target = front + d
        guard room.open(target), !state.cubes.contains(target) else { return state }
        next.cubes[hit] = target
    }

    if index < 4 && !state.active {
        // A kick carries the bot across exactly one empty cell. The impulse
        // requires a valid landing for both bodies or the entire move fails.
        var landing = state.bot - d
        if room.tile(landing) == " " { landing = landing - d }
        guard room.open(landing), !next.cubes.contains(landing) else { return state }
        next.bot = landing
    }
    return next
}
