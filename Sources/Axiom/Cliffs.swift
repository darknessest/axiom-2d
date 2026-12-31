// Adjacent floor is a step. An empty edge commits the robot to the next
// lower deck. Lower gravity gives the same horizontal speed more time to act.
func cliff(_ title:String,_ hint:String,_ map:[String]) -> Room {
    Room(title:title,law:"Low gravity",
         tip:"Fall two tiles in normal gravity. Lower gravity and the same speed carries you three. Crystals release the rails on their deck.",
         hint:hint,map:map)
}

let cliffRooms:[Room] = [
    cliff("Open Shaft","Gold releases the rail. Fall slowly first. The last drop is shorter.",[
        "  ..#  ",
        "  P.+  ",
        "       ",
        "       ",
        "  ... .",
        "  #.. .",
        "      E"]),
    cliff("Switchback","Take your time on the way down. The next gap is narrower.",[
        " ...P. ",
        " .  .. ",
        "       ",
        "      E",
        " .   ..",
        " . . . ",
        " ...   "]),
    cliff("Blind Landing","One ledge is too close for a slow fall.",[
        ".....  ",
        ".   P. ",
        "..   . ",
        "       ",
        " ..  ..",
        "  .  . ",
        " ..  .E"]),
    cliff("Terminal Speed","The middle shelf passes close beneath the first.",[
        ".  ..+.",
        "P  .  .",
        "       ",
        "  ..   ",
        " ..   .",
        " .   ..",
        " ..  E."])
]

func isCliff(_ i:Int) -> Bool { (4...7).contains(i) }
func tier(_ i:Int,_ p:Cell) -> Int {
    switch i {
    case 4: return p.y<4 ? 0 : (p.x<5 ? 1:2)
    case 5: return p.y<3 ? 0 : (p.x<5 ? 1:2)
    case 6: return p.y<4 ? 0 : (p.x<5 ? 1:2)
    case 7: return p.y<3 ? (p.x<3 ? 0:1) : (p.x<5 ? 2:3)
    default:return 0
    }
}
enum Landing:Equatable {
    case step(Cell), drop(Cell), blocked, miss
}
// Both the view and the simulation use the same world-space landing.
func dropTarget(_ i:Int,_ start:Cell,_ d:Cell,_ long:Bool) -> Cell? {
    let room=rooms[i]
    guard room.tile(start+d)==" ", !room.field(start,d) else { return nil }
    let short=start+d+d
    let end=long ? short+d:short
    return room.open(end) && tier(i,end)==tier(i,start)+1 ? end:nil
}

func deckLocked(_ i:Int,_ state:Run) -> Bool {
    isCliff(i) && state.chips.contains { tier(i,$0)==tier(i,state.bot) }
}

func launchEdge(_ i:Int,_ p:Cell,_ d:Cell) -> Bool {
    dropTarget(i,p,d,false) != nil || dropTarget(i,p,d,true) != nil
}

func landing(_ i:Int,_ state:Run,_ d:Cell) -> Landing {
    let room=rooms[i]
    let start=state.bot
    let level=tier(i,start)
    if room.open(start+d) && tier(i,start+d)==level { return .step(start+d) }
    if room.tile(start+d) != " " { return .blocked }
    if deckLocked(i,state) && launchEdge(i,start,d) { return .blocked }
    if let end=dropTarget(i,start,d,state.active) { return .drop(end) }
    return .miss
}

// In this chapter every departure faces down-screen. A straight swipe
// follows the sole live landing. A diagonal still selects a specific edge.
func cliffSwipe(_ i:Int,_ state:Run,_ dx:Double,_ dy:Double) -> Cell? {
    guard abs(dy)>=13 && abs(dx)<=abs(dy)*2.8 else { return nil }
    if abs(dx)<abs(dy)*0.4 {
        guard dy>0 && !deckLocked(i,state) else { return nil }
        let targets=vectors.filter { dropTarget(i,state.bot,$0,state.active) != nil }
        return targets.count==1 ? targets[0]:nil
    }
    if dy<0 { return dx<0 ? Cell(-1,0):Cell(0,-1) }
    return dx<0 ? Cell(0,1):Cell(1,0)
}
