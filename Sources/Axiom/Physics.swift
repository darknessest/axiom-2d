// MARK: Chapters 1 and 3. One switch applies to the whole scope.
private func recoilRoom(_ title: String, _ hint: String, _ map: [String]) -> Room {
    Room(title: title, scope: "Player", law: "Follow Through",
         tip: "With stripes at your back, fire a cube through walls and across gaps. Only a gold magnet stops it. Follow Through trades the shot or recoil for a short push.",
         hint: hint, map: map)
}

private func linkedRoom(_ title: String, _ hint: String, _ map: [String]) -> Room {
    Room(title: title, scope: "Object", law: "Entanglement",
         tip: "Push one cube at a time. Switch on to move every cube in unison.",
         hint: hint, map: map)
}

let physicsRooms: [Room] = [
    recoilRoom("First Impulse", "Tap the cube beside you to break the wall. Walk onto the rubble. Use Follow Through to push the second cube up-right.", [
        "    ## ",
        "  #T.. ",
        "   B..E",
        "#PB# T.",
        "       ",
        "       ",
        "       ",
    ]),
    recoilRoom("Kickback", "Follow the cube for one push. Stand between it and the gap, then switch off and push again.", [
        "       ",
        " .#.   ",
        " .E..# ",
        "       ",
        " .#..# ",
        " #PB..#",
        "  ..T  ",
    ]),
    recoilRoom("Chain Reaction", "Push away from each gap. Two kicks in a row take you to the last cube. Turn on Follow Through at the last ledge.", [
        " ..E   ",
        " ...   ",
        " .BT   ",
        "   ...#",
        "#. .BT.",
        ".B .P. ",
        ".T  .. ",
    ]),
    recoilRoom("The Far Side", "Kick across the rift by docking the first cube. Brace against the striped wall to fire the second cube across the gap.", [
        "  ....E",
        " #.B T.",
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

func physicsMove(_ room: Room, _ state: Run, _ d: Cell) -> Run {
    var next = state
    let front = state.bot + d
    guard state.open(room,front) else { return state }
    next.bot = front
    guard let hit = state.cubes.firstIndex(of: front) else { return next }

    if state.active {
        // Simultaneous translation permits entering a cell another cube vacates.
        next.cubes = state.cubes.map { $0 + d }
        guard next.cubes.allSatisfy({ room.open($0) }) else { return state }
    } else {
        let target = front + d
        guard room.open(target), !state.cubes.contains(target) else { return state }
        next.cubes[hit] = target
    }

    return next
}

// A braced push keeps moving through empty space. A wall breaks
// down to its floor slab. A loose cube struck in flight takes over the
// momentum, while the incoming one occupies the contact point.
func launch(_ room:Room,_ state:Run,_ hit:Int,_ d:Cell) -> Step {
    var next=state
    var moving=hit
    var p=next.cubes[hit]
    while true {
        p=p+d
        if !p.inside {
            // Keep the off-board position only for drawing the escape.
            next.cubes[moving]=p+d+d
            return .lost(next)
        }
        if room.tile(p)=="#" { next.rubble.insert(p) }
        let other=next.cubes.firstIndex(of:p)
        next.cubes[moving]=p
        if let struck=other { moving=struck }
        else if room.pads.contains(p) { return .moved(next) }
    }
}

func impulse(_ room:Room,_ state:Run,_ d:Cell) -> Step {
    let front=state.bot+d
    if room.tile(front)==" " { return .fell(state,d) }
    guard state.open(room,front) else { return .blocked }
    var next=state
    guard let hit=state.cubes.firstIndex(of:front) else {
        next.bot=front
        return .moved(next)
    }
    let behind=state.bot-d
    if !state.active && room.tile(behind)=="#" && !state.rubble.contains(behind) {
        return launch(room,state,hit,d)
    }
    let target=front+d
    guard state.open(room,target), !state.cubes.contains(target) else { return .blocked }
    next.cubes[hit]=target
    if state.active {
        next.bot=front
    } else {
        // Recoil still clears one narrow gap if there is floor beyond it.
        let gap=room.tile(behind)==" "
        let landing=gap ? behind-d:behind
        if state.open(room,landing) && !next.cubes.contains(landing) {
            next.bot=landing
        } else if gap {
            return .fell(next,Cell(0,0)-d)
        } else { return .blocked }
    }
    return .moved(next)
}
