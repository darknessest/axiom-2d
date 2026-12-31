// MARK: Chapters 1 and 3. One switch applies to the whole scope.
private func recoilRoom(_ title: String, _ hint: String, _ map: [String]) -> Room {
    Room(title: title, scope: "Player", law: "Follow Through",
         tip: "Brace against steel to launch. Shots break cracked panels. Gold catches the cube. Follow Through gives a short push.",
         hint: hint, map: map)
}

private func linkedRoom(_ title: String, _ hint: String, _ map: [String]) -> Room {
    Room(title: title, scope: "Object", law: "Entanglement",
         tip: "Push one cube at a time. Switch on to move every cube in unison.",
         hint: hint, map: map)
}

let physicsRooms: [Room] = [
    recoilRoom("First Impulse", "One wall lends its strength. Another yields.", [
        "    ## ",
        "  #T.. ",
        "   B..E",
        "#PB% T.",
        "       ",
        "       ",
        "       ",
    ]),
    recoilRoom("Kickback", "A short push buys a long return.", [
        "       ",
        " .#.   ",
        " .E..# ",
        "       ",
        " .#..# ",
        " #PB..%",
        "  ..T  ",
    ]),
    recoilRoom("Chain Reaction", "Twice the void gives you a way back. The third time it keeps you.", [
        " ..E   ",
        " ...   ",
        " .BT   ",
        "   ...#",
        "#. .BT.",
        ".B .P. ",
        ".T  .. ",
    ]),
    recoilRoom("The Far Side", "The broken wall steals just enough speed. The last push turns a corner.", [
        " ....ET",
        "#.B%...",
        "  #....",
        "       ",
        "  #... ",
        " #PB.. ",
        "  ..T# ",
    ]),
    linkedRoom("Twins", "Two islands share a single pulse.", [
        "       ",
        "  .B.T ",
        "  ...# ",
        "       ",
        " .PB.T ",
        " .#.E. ",
        "       ",
    ]),
    linkedRoom("Phase Shift", "One twin must leave before the other.", [
        "  ...# ",
        "  .B.T ",
        "  .... ",
        "       ",
        " .PB..T",
        " .##.E.",
        "    .. ",
    ]),
    linkedRoom("Parallax", "Turn together. Arrive alone.", [
        "  .T.. ",
        "  ..B# ",
        "       ",
        " #...# ",
        " T.... ",
        " ...B. ",
        " .E.P. ",
    ]),
    linkedRoom("Counterpoint", "The far lock closes first.", [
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

// Energy is measured in tiles of sliding range. Breaking a wall or
// transferring momentum to another cube consumes an extra unit.
// A shot can clear one gap, but only with enough range to reach the far lip.
let launchRange=5
func launch(_ room:Room,_ state:Run,_ hit:Int,_ d:Cell) -> Step {
    var next=state
    var moving=hit
    var energy=launchRange
    while energy>0 {
        let source=next.cubes[moving]
        let p=source+d
        if room.field(source,d) || room.tile(p)=="#" { break }
        if !p.inside {
            next.cubes[moving]=p+d+d
            return .lost(next)
        }
        if let struck=next.cubes.firstIndex(of:p) {
            // Equal masses. The incoming cube stops at contact.
            moving=struck
            energy-=1
            continue
        }
        if room.tile(p)==" " {
            let lip=p+d
            if energy<2 || !next.open(room,lip) || next.cubes.contains(lip) {
                next.cubes[moving]=p
                return .lost(next)
            }
            next.cubes[moving]=lip
            energy-=2
        } else {
            if room.tile(p)=="%" && !next.rubble.contains(p) {
                if energy<2 { break }
                next.rubble.insert(p)
                energy-=1
            }
            next.cubes[moving]=p
            energy-=1
        }
        if room.pads.contains(next.cubes[moving]) { break }
    }
    return next==state ? .blocked:.moved(next)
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
    } else if room.field(state.bot,Cell(0,0)-d) {
        // A field absorbs the recoil, leaving the robot in place. Only
        // a solid backstop lets the robot transfer that energy to a shot.
        next.bot=state.bot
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
