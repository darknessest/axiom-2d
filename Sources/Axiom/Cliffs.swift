// Adjacent floor is a step. An empty edge commits the robot to the next
// lower deck. The selected power changes only horizontal reach.
func cliff(_ title:String,_ hint:String,_ map:[String]) -> Room {
    Room(title:title,scope:"Player",law:"Air stride",
         tip:"A normal drop travels two tiles. Air stride travels three. Miss the next deck and the entire chamber restarts.",
         hint:hint,map:map)
}

let cliffRooms:[Room] = [
    cliff("Open Shaft","From the side with the crystal, use Air stride and step down-left.",[
        "  ..#  ",
        "  P.+  ",
        "       ",
        "       ",
        "  ...  ",
        "  #.E  ",
        "       "]),
    cliff("Switchback","Take a short drop down-left first, then glide down-right from the middle deck.",[
        " .P#   ",
        " ..    ",
        "       ",
        " .+  .#",
        " ..  .E",
        "       ",
        "       "]),
    cliff("Blind Landing","Collect both upper crystals. Glide down-left, then take a short drop down-right.",[
        ".+..   ",
        "P #+   ",
        "       ",
        "       ",
        "..+. .E",
        " .#. . ",
        "       "]),
    cliff("Terminal Speed","Glide down-right from the top. Drop down-left without Air stride. Glide again from the last crystal.",[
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
