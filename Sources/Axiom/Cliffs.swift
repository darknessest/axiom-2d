// Adjacent floor is a step. An empty edge commits the robot to the next
// lower deck. The selected power changes only horizontal reach.
func cliff(_ title:String,_ hint:String,_ map:[String]) -> Room {
    Room(title:title,scope:"Player",law:"Air stride",
         tip:"A normal drop travels two tiles. Air stride travels three. Miss the next deck and the entire chamber restarts.",
         hint:hint,map:map)
}

let cliffRooms:[Room] = [
    cliff("Open Shaft","The crystal marks the lip of the long descent.",[
        "  ..#  ",
        "  P.+  ",
        "       ",
        "       ",
        "  ...  ",
        "  #.E  ",
        "       "]),
    cliff("Switchback","The first fall is shorter than it looks.",[
        " .P#   ",
        " ..    ",
        "       ",
        " .+  .#",
        " ..  .E",
        "       ",
        "       "]),
    cliff("Blind Landing","Two lights above. Only one way down.",[
        ".+..   ",
        "P #+   ",
        "       ",
        "       ",
        "..+. .E",
        " .#. . ",
        "       "]),
    cliff("Terminal Speed","Long, short, long. The shaft remembers.",[
        ".  .+  ",
        "P  .   ",
        "       ",
        "  +.  .",
        "  .#  +",
        "     E.",
        "       "])
]

func isCliff(_ i:Int) -> Bool { (4...7).contains(i) }
func tier(_ i:Int,_ p:Cell) -> Int {
    switch i {
    case 4: return p.y<4 ? 0:1
    case 5: return p.y<3 ? 0 : (p.x<5 ? 1:2)
    case 6: return p.y<4 ? 0 : (p.x<5 ? 1:2)
    case 7: return p.y<3 ? (p.x<3 ? 0:1) : (p.x<5 ? 2:3)
    default:return 0
    }
}
enum Landing:Equatable {
    case step(Cell), drop(Cell), blocked, miss
}
func landing(_ i:Int,_ state:Run,_ d:Cell) -> Landing {
    let room=rooms[i]
    let start=state.bot
    let level=tier(i,start)
    if room.open(start+d) && tier(i,start+d)==level { return .step(start+d) }
    if room.tile(start+d) != " " { return .blocked }
    let short=start+d+d
    let end=state.active ? short+d:short
    if room.open(end) && tier(i,end)==level+1 { return .drop(end) }
    return .miss
}
