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
    let scope: String
    let law: String
    let tip: String
    let hint: String
    private let tiles: [[Character]]
    let pads: [Cell]
    fileprivate var guards:[Cell:Cell] = [:]
    func field(_ p:Cell,_ d:Cell) -> Bool { guards[p] == d }
    init(title:String,scope:String,law:String,tip:String,hint:String,map:[String]) {
        self.title=title
        self.scope=scope
        self.law=law
        self.tip=tip
        self.hint=hint
        let chars=map.map { Array($0) }
        self.tiles=chars
        var switches:[Cell]=[]
        for y in 0..<7 {
            for x in 0..<7 where "T*N".contains(chars[y][x]) { switches.append(Cell(x,y)) }
        }
        self.pads=switches
    }
    // 7 rows. . floor, # reinforced wall, % cracked wall, space void, P bot, E exit, B cube, T socket, * cube on socket, X laser, + collectible
    func tile(_ p:Cell) -> Character { p.inside ? tiles[p.y][p.x] : " " }
    func wall(_ p:Cell) -> Bool { tile(p) == "#" || tile(p) == "%" }
    func open(_ p:Cell) -> Bool { tile(p) != " " && !wall(p) && tile(p) != "X" }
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
    var drifting:Set<Cell> = []
    func open(_ room:Room,_ p:Cell) -> Bool { room.open(p) || rubble.contains(p) }
    init(_ room:Room) {
        bot = room.cells("P")[0]
        cubes = room.cells("B") + room.cells("*")
        chips = room.cells("+")
    }
    func powered(_ room:Room) -> Bool {
        chips.isEmpty && room.pads.allSatisfy { reaches($0,room) == wantsSignal($0,room) }
    }
    func won(_ room:Room) -> Bool { room.tile(bot) == "E" && powered(room) }
}

// One field strip per room, in the same chapter order as the maps.
// (start X, start Y, outward normal, length). A strip extends along the
// positive axis perpendicular to its normal. Leave all powered routes clear.
let rooms:[Room] = {
    var result = Array(physicsRooms.prefix(4)) + cliffRooms + Array(physicsRooms.suffix(4))
    result += fieldRooms + geometryRooms + logicRooms
    let west=Cell(-1,0), east=Cell(1,0), north=Cell(0,-1), south=Cell(0,1)
    let strips:[(Int,Int,Cell,Int)] = [
        (1,3,south,2), (2,6,south,3), (1,0,north,3), (2,0,north,3),
        (2,0,north,2), (1,0,west,2),  (0,0,north,3), (6,3,east,3),
        (1,4,north,3), (2,2,south,3), (1,4,west,3),  (1,3,west,3),
        (1,2,south,3), (1,4,west,2),  (6,4,east,3),  (4,0,north,3),
        (3,1,north,3), (6,3,east,3),  (1,0,north,3), (0,1,west,3),
        (2,6,north,2), (0,3,north,3), (1,3,east,3),  (2,0,east,1),
        (5,1,east,3),  (5,0,east,3),  (5,0,east,3),  (4,0,north,2),
        (5,1,east,3),  (1,5,south,3), (1,1,west,3),  (2,5,south,3),
        (1,1,north,3), (1,2,west,3),  (2,1,north,3), (1,1,north,3)
    ]
    precondition(strips.count==result.count)
    for (i,(x,y,d,length)) in strips.enumerated() {
        for k in 0..<length {
            let p=Cell(x+abs(d.y)*k,y+abs(d.x)*k)
            precondition(result[i].open(p) && result[i].tile(p+d)==" ",result[i].title)
            result[i].guards[p]=d
        }
    }
    return result
}()
let chapters = ["Reciprocity","Free Fall","Linked Matter","Tidal Fields","Discontinuity","Seams","Reflection","Distance","Logic"]
let vectors = [Cell(-1,0), Cell(0,-1), Cell(0,1), Cell(1,0)]

// A fall carries an animation state, never a playable position. The
// solver and automatic walking only use successful, grounded transitions.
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
// wrap safely, and a quantum step can skip a hole without landing in it.
func stepTarget(_ index:Int,_ state:Run,_ d:Cell) -> Cell {
    if (20..<28).contains(index) { return geometryStep(state.bot,d,index-20,state.active) }
    if (16..<20).contains(index) && state.active { return state.bot+d+d }
    return state.bot+d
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
    else if room.tile(stepTarget(index,state,d))==" " { return .fell(state,d) }
    else if index < 12 { next = physicsMove(room,state,d) }
    else if index < 20 { next = fieldMove(room,state,d,index-12) }
    else if index < 28 { next = geometryMove(room,state,d,index-20) }
    else { next = physicsMove(room,state,d) }
    if next == state { return .blocked }
    let position = next.bot
    next.chips.removeAll { $0 == position }
    return .moved(next)
}

func advance(_ index:Int, _ state:Run, _ d:Cell) -> Run {
    stepResult(index,state,d).destination ?? state
}

// Walk only through unoccupied tiles. A tap never pushes a distant block by surprise.
func route(_ index:Int, _ state:Run, _ target:Cell) -> [Cell] {
    // A direct tap on a neighboring cube commits to its push, including
    // a dangerous recoil. Never infer a push from a distant floor tap.
    if index<4, state.cubes.contains(target), vectors.contains(target-state.bot) {
        return [target-state.bot]
    }
    var queue:[(Run,[Cell])] = [(state,[])]
    var seen:Set<Cell> = [state.bot]
    var cursor = 0
    while cursor < queue.count {
        let (current,path) = queue[cursor]
        cursor += 1
        for d in vectors {
            let next = advance(index,current,d)
            if next.bot == current.bot { continue }
            if path.isEmpty && (next.bot == target || (state.cubes.contains(target) && state.bot+d == target && next.cubes != state.cubes)) {
                return [d]
            }
            if next.cubes != current.cubes || seen.contains(next.bot) { continue }
            // Floor taps can take us to the lip, but a descent needs its
            // own gesture once the player can see the trajectory.
            if tier(index,current.bot) != tier(index,next.bot) {
                if next.bot == target { return path }
                continue
            }
            if next.bot == target { return path+[d] }
            seen.insert(next.bot)
            queue.append((next,path+[d]))
        }
    }
    return []
}

struct Obstruction {
    let point:Cell
    let reason:String
    init(_ point:Cell,_ reason:String) { self.point=point; self.reason=reason }
}

// Follow the same destination rules as the step, then identify which body
// couldn't move. A free tile behind the cube is not enough for a recoil.
func obstruction(_ index:Int,_ state:Run,_ direction:Cell?,_ tap:Cell?) -> Obstruction {
    let room=rooms[index]
    let start=state.bot
    let d=direction ?? Cell(0,0)
    let p=direction == nil ? (tap ?? start):stepTarget(index,state,d)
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
        if direction == nil { return Obstruction(p,"Stand next to the cube to push it.") }
        if (8..<12).contains(index) && state.active {
            for cube in state.cubes where !room.open(cube+d) {
                return Obstruction(cube,"A linked cube is blocked. Unlink to move one.")
            }
        }
        let target=(20..<28).contains(index) ? geometryStep(p,d,index-20,state.active):p+d
        if room.field(p,d) { return Obstruction(p,"The field stops the cube.") }
        if !state.open(room,target) {
            let why=room.tile(target)=="%" ? "A short push cannot break a cracked panel." :
                room.wall(target) ? "Reinforced steel stops the cube." : "The cube needs a clear tile beyond it."
            return Obstruction(room.tile(target)==" " ? p:target,why)
        }
        if state.cubes.contains(target) { return Obstruction(target,"Another cube blocks the push.") }
        if index<4 && !state.active {
            let behind=start-d
            return Obstruction(behind,"Another cube blocks recoil. Try Follow Through.")
        }
        return Obstruction(p,"Push from another side of the cube.")
    }
    if isCliff(index) { return Obstruction(p,"Stand at the edge and swipe toward the landing.") }
    if (12..<16).contains(index) && state.active {
        return Obstruction(p,"Swipe one step at a time while the cubes drift.")
    }
    return Obstruction(p,"No walking route. Try "+room.law+".")
}

// Older saves know the unlock frontier but have no last-room selection.
func resumeRoom(_ saved:Int,_ solved:Int) -> Int {
    let frontier=min(rooms.count-1,max(0,solved))
    return (0...frontier).contains(saved) ? saved:frontier
}
