// MARK: Afterimage and Orbit
// Each law changes the destination of a single directional input.
// No objects or switches need to be transported in these chambers.
private func afterimage(_ title:String, _ hint:String, map tiles:[String]) -> Room {
    Room(title:title,  law:"Afterimage",
         tip:"The world remembers your last direction. Switch on to add it to your next step. A turn carries you diagonally. Switching preserves the memory.",
         hint:hint, map:tiles)
}

private func orbitRoom(_ title:String, _ hint:String, map tiles:[String]) -> Room {
    Room(title:title,  law:"Orbit",
         tip:"With Orbit on, aim one tile away. The landing turns a quarter circle clockwise around the spindle. You can aim into empty space.",
         hint:hint, map:tiles)
}

let lateWorldRooms:[Room] = [
    afterimage("Second Wind", "A gap costs two steps in the same direction.", map:[
        "P.. ...",
        ". . . .",
        "... ...",
        "       ",
        "..   E.",
        "..   ..",
        "  ...  "]),
    afterimage("Oblique", "Return to the starting tile from a different side. The floor remembers.", map:[
        "..   E.",
        "..   ..",
        "  ...  ",
        "  ...  ",
        "  ...  ",
        ".P   ..",
        "..   .."]),
    afterimage("Interference", "To keep travelling diagonally, alternate two directions.", map:[
        "  .    ",
        " E.. ..",
        "  .  ..",
        "    .  ",
        "P. ... ",
        "..  .  ",
        "       "]),
    afterimage("Return Signal", "The way home starts with the step that takes you away from the crystal.", map:[
        "   PE  ",
        "   ..  ",
        " ..    ",
        " ..  ..",
        "     .+",
        "  ...  ",
        "  ...  "]),
    orbitRoom("Quarter Turn", "The same direction twice can take you around two sides of the spindle.", map:[
        "   ..  ",
        "   .. E",
        " ..  ..",
        ".. O.. ",
        "   ... ",
        " ..   .",
        " .P  .."]),
    orbitRoom("Vacuum", "The square you aim at can be missing. Only its rotated image matters.", map:[
        "     ..",
        "  .. .E",
        "  ..   ",
        ".. O.. ",
        "..  .P ",
        "  ..   ",
        "  .. .."]),
    orbitRoom("Apogee", "Every corner has a twin one turn earlier. Find the exit’s twin.", map:[
        "       ",
        " .. ...",
        " ..  . ",
        "   O.  ",
        "+  P.  ",
        "..   ..",
        "..   .E"]),
    orbitRoom("Still Point", "Work backwards from the exit. A quarter turn in reverse reveals the final approach.", map:[
        ".. .. +",
        "..    .",
        "  .P  .",
        "  EO   ",
        ".   ...",
        "..  .  ",
        "..    ."])
]

func lateTarget(_ index:Int,_ state:Run,_ d:Cell) -> Cell {
    let aim=state.bot+d
    guard state.active else { return aim }
    if index<32 { return aim+state.lastStep }
    // Rotate around (3,3) on the seven-by-seven lattice. In screen
    // coordinates the positive y axis points down, so east turns south.
    return Cell(6-aim.y,aim.x)
}
