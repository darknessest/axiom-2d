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
    let map: [String]
    // 7 rows. . floor, # low wall, space void, P bot, E exit, B cube, T socket, * cube on socket, X laser, + collectible
    func tile(_ p:Cell) -> Character { p.inside ? Array(map[p.y])[p.x] : " " }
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
        chips.isEmpty && (room.cells("T")+room.cells("*")+room.cells("N")).allSatisfy { reaches($0,room) == wantsSignal($0,room) }
    }
    func won(_ room:Room) -> Bool { room.tile(bot) == "E" && powered(room) }
}

let rooms = physicsRooms + fieldRooms + geometryRooms + logicRooms
let chapters = ["Reciprocity","Linked Matter","Tidal Fields","Discontinuity","Seams","Reflection","Distance","Logic"]
let vectors = [Cell(-1,0), Cell(0,-1), Cell(0,1), Cell(1,0)]

func advance(_ index:Int, _ state:Run, _ d:Cell) -> Run {
    let room = rooms[index]
    var next: Run
    if index < 8 { next = physicsMove(room,state,d,index) }
    else if index < 16 { next = fieldMove(room,state,d,index-8) }
    else if index < 24 { next = geometryMove(room,state,d,index-16) }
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
            seen.insert(next.bot)
            queue.append((next,path+[d]))
        }
    }
    return []
}
