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
    // 7 rows. . floor, # low wall, space void, P bot, E exit, B cube, T socket, * cube on socket, X laser, + collectible
    func tile(_ p:Cell) -> Character { p.inside ? tiles[p.y][p.x] : " " }
    func open(_ p:Cell) -> Bool { tile(p) != " " && tile(p) != "#" && tile(p) != "X" }
    func cells(_ symbol:Character) -> [Cell] {
        var result:[Cell]=[]
        for y in 0..<7 { for x in 0..<7 where tile(Cell(x,y)) == symbol { result.append(Cell(x,y)) } }
        return result
    }
}
struct Run {
    var bot: Cell
    var cubes: [Cell]
    var chips: [Cell]
    var active = false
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

let rooms = Array(physicsRooms.prefix(4)) + cliffRooms + Array(physicsRooms.suffix(4)) + fieldRooms + geometryRooms + logicRooms
let chapters = ["Reciprocity","Free Fall","Linked Matter","Tidal Fields","Discontinuity","Seams","Reflection","Distance","Logic"]
let vectors = [Cell(-1,0), Cell(0,-1), Cell(0,1), Cell(1,0)]

func advance(_ index:Int, _ state:Run, _ d:Cell) -> Run {
    let room = rooms[index]
    var next: Run
    if isCliff(index) {
        next=state
        switch landing(index,state,d) {
        case .step(let to),.drop(let to): next.bot=to
        case .blocked,.miss: return state
        }
    }
    else if index < 12 { next = physicsMove(room,state,d,index<4 ? index:index-4) }
    else if index < 20 { next = fieldMove(room,state,d,index-12) }
    else if index < 28 { next = geometryMove(room,state,d,index-20) }
    else { next = physicsMove(room,state,d,4) }
    let position = next.bot
    next.chips.removeAll { $0 == position }
    return next
}

// Walk only through unoccupied tiles. A tap never pushes a distant block by surprise.
func route(_ index:Int, _ state:Run, _ target:Cell) -> [Cell] {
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
            if next.bot == target { return path+[d] }
            if tier(index,current.bot) != tier(index,next.bot) { continue }
            seen.insert(next.bot)
            queue.append((next,path+[d]))
        }
    }
    return []
}
