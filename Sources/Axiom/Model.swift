struct Cell: Hashable {
    var x: Int
    var y: Int
    init(_ x:Int, _ y:Int) { self.x=x; self.y=y }
    static func + (a:Cell,b:Cell) -> Cell { Cell(a.x+b.x,a.y+b.y) }
    static func - (a:Cell,b:Cell) -> Cell { Cell(a.x-b.x,a.y-b.y) }
    var inside: Bool { x >= 0 && x < 7 && y >= 0 && y < 7 }
}

struct Room {
    let title: String
    let law: String
    let tip: String
    let hint: String
    private let tiles: [[Character]]
    let pads: [Cell]
    fileprivate var guards:[Cell:Cell] = [:]
    func field(_ p:Cell,_ d:Cell) -> Bool { guards[p] == d }
    init(title:String,law:String,tip:String,hint:String,map:[String]) {
        self.title=title
        self.law=law
        self.tip=tip
        self.hint=hint
        let chars=map.map { Array($0) }
        self.tiles=chars
        var switches:[Cell]=[]
        for y in 0..<7 {
            for x in 0..<7 where "T*".contains(chars[y][x]) { switches.append(Cell(x,y)) }
        }
        self.pads=switches
    }
    // 7 rows. . floor, # reinforced wall, % cracked wall, space void, P bot, E exit, B cube, T socket, * cube on socket, X hazard, + crystal, A/C/D twins, O spindle
    func tile(_ p:Cell) -> Character { p.inside ? tiles[p.y][p.x] : " " }
    func wall(_ p:Cell) -> Bool { tile(p) == "#" || tile(p) == "%" }
    func open(_ p:Cell) -> Bool { tile(p) != " " && !wall(p) && tile(p) != "X" && tile(p) != "O" }
    func cells(_ symbol:Character) -> [Cell] {
        var result:[Cell]=[]
        for y in 0..<7 { for x in 0..<7 where tile(Cell(x,y)) == symbol { result.append(Cell(x,y)) } }
        return result
    }
}
struct Run:Equatable {
    var bot: Cell
    var cubes: [Cell]
    var chips: [Cell]
    var active = false
    var rubble:Set<Cell> = []
    var lastStep=Cell(0,0)
    func open(_ room:Room,_ p:Cell) -> Bool { room.open(p) || rubble.contains(p) }
    init(_ room:Room) {
        bot = room.cells("P")[0]
        cubes = room.cells("B") + room.cells("*")
        chips = room.cells("+")
    }
    func powered(_ room:Room) -> Bool {
        chips.isEmpty && room.pads.allSatisfy { cubes.contains($0) }
    }
    func won(_ room:Room) -> Bool { room.tile(bot) == "E" && powered(room) }
}

// Field strips in the first two chapters, in the same chapter order as the maps.
// (start X, start Y, outward normal, length). A strip extends along the
// positive axis perpendicular to its normal. Leave all powered routes clear.
let rooms:[Room] = {
    var result = physicsRooms + cliffRooms + earlyWorldRooms + geometryRooms + lateWorldRooms
    let west=Cell(-1,0), east=Cell(1,0), north=Cell(0,-1), south=Cell(0,1)
    let strips:[(Int,Int,Cell,Int)] = [
        (1,3,south,2), (2,6,south,3), (0,1,west,3), (2,0,north,3),
        (2,0,north,2), (1,0,north,3),  (0,0,north,3), (6,4,east,3),
    ]
    precondition(strips.count==8 && result.count==36)
    for (i,(x,y,d,length)) in strips.enumerated() {
        for k in 0..<length {
            let p=Cell(x+abs(d.y)*k,y+abs(d.x)*k)
            precondition(result[i].open(p) && result[i].tile(p+d)==" ",result[i].title)
            result[i].guards[p]=d
        }
    }
    return result
}()
let chapters = ["Reciprocity","Free Fall","Inertia","Resonance","Lattice","Seams","Reflection","Afterimage","Orbit"]
let vectors = [Cell(-1,0), Cell(0,-1), Cell(0,1), Cell(1,0)]

// A fall carries an animation state, never a playable position. The
// solver and move previews only use successful, grounded transitions.
enum Step {
    case blocked
    case moved(Run)
    case fell(Run,Cell)
    case lost(Run)

    var destination:Run? {
        if case let .moved(state) = self { return state }
        return nil
    }
}

// Evaluate the current law before checking the floor. A seam can
// wrap safely, and a double step can skip a hole without landing in it.
func stepTarget(_ index:Int,_ state:Run,_ d:Cell) -> Cell {
    if (8..<16).contains(index) { return earlyTarget(index,state,d) }
    if (16..<28).contains(index) { return geometryTarget(index,state,d) }
    if index>=28 { return lateTarget(index,state,d) }
    return state.bot+d
}

// A tap identifies a physical neighbor. Only a swipe may initiate a
// crossing, a leap, or a drop. Recoil and other forced motion still apply.
func adjacentStep(_ index:Int,_ state:Run,_ target:Cell) -> Cell? {
    let d=target-state.bot
    guard vectors.contains(d), rooms[index].tile(target) != " ",
          tier(index,target)==tier(index,state.bot),
          stepTarget(index,state,d)==target else { return nil }
    return d
}

func stepResult(_ index:Int, _ state:Run, _ d:Cell) -> Step {
    let room = rooms[index]
    if room.field(state.bot,d) { return .blocked }
    var next: Run
    if index < 4 { return impulse(room,state,d) }
    if isCliff(index) {
        next=state
        switch landing(index,state,d) {
        case .step(let to),.drop(let to): next.bot=to
        case .blocked: return .blocked
        case .miss: return .fell(state,d)
        }
    }
    else {
        let target=stepTarget(index,state,d)
        if room.tile(target)==" " { return .fell(state,d) }
        guard target != state.bot && room.open(target) else { return .blocked }
        next=state
        next.bot=target
        if (28..<32).contains(index) { next.lastStep=d }
    }
    let position = next.bot
    next.chips.removeAll { $0 == position }
    return .moved(next)
}

func advance(_ index:Int, _ state:Run, _ d:Cell) -> Run {
    stepResult(index,state,d).destination ?? state
}

struct Obstruction {
    let point:Cell
    let reason:String
    init(_ point:Cell,_ reason:String) { self.point=point; self.reason=reason }
}

// Follow the same destination rules as the step, then identify which body
// couldn't move. A free tile behind the cube is not enough for a recoil.
func obstruction(_ index:Int,_ state:Run,_ d:Cell) -> Obstruction {
    let room=rooms[index]
    let start=state.bot
    let p=stepTarget(index,state,d)
    let symbol=room.tile(p)
    if deckLocked(index,state) && (launchEdge(index,start,d) || tier(index,p)>tier(index,start)) {
        return Obstruction(start,"Collect the gold on this deck to lower the amber rail.")
    }
    if room.field(start,d) { return Obstruction(start,"A containment field seals this edge.") }
    if room.wall(p) && !state.rubble.contains(p) {
        if symbol=="%" { return Obstruction(p,"A launched cube can break this cracked panel.") }
        return Obstruction(p,index<4 ? "Brace against reinforced steel to launch a cube." : "Reinforced steel stops movement.")
    }
    if symbol=="X" { return Obstruction(p,"The red cross marks a live hazard.") }
    if symbol==" " { return Obstruction(p,"Open edge. A step here would drop you.") }
    if state.cubes.contains(p) {
        let target=p+d
        if room.field(p,d) { return Obstruction(p,"The field stops the cube.") }
        if !state.open(room,target) {
            let why=room.tile(target)=="%" ? "A short push cannot break a cracked panel." :
                room.wall(target) ? "Reinforced steel stops the cube." : "The cube needs a clear tile beyond it."
            return Obstruction(room.tile(target)==" " ? p:target,why)
        }
        if state.cubes.contains(target) { return Obstruction(target,"Another cube blocks the push.") }
        if index<4 && !state.active {
            let behind=start-d
            return Obstruction(behind,"Another cube blocks recoil. Switch off the reaction.")
        }
        return Obstruction(p,"Push from another side of the cube.")
    }
    if isCliff(index) { return Obstruction(p,"Stand at the edge and swipe toward the landing.") }
    if symbol=="O" { return Obstruction(p,"The spindle is fixed. Circle around it.") }
    if p==start { return Obstruction(p,"This step returns to its starting point.") }
    return Obstruction(p,"Blocked. Try "+room.law+".")
}

// Older saves know the unlock frontier but have no last-room selection.
func resumeRoom(_ saved:Int,_ solved:Int) -> Int {
    let frontier=min(rooms.count-1,max(0,solved))
    return (0...frontier).contains(saved) ? saved:frontier
}
