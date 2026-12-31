// World experiments. There is no cargo, inventory or separate win condition.
// Every exit is reachable only by combining both regimes of the same law.
let earlyWorldRooms:[Room] = [
    Room(title:"Runout",law:"Inertia",
         tip:"Remove friction to glide over red strips. Steel stops a glide. An open end drops you. Restore friction to walk.",
         hint:"The nearest red strip has no brake. Look one row farther down.",
         map:[" ... ..",
              " ... ..",
              ".P.X...",
              "...X..#",
              " .. ...",
              "#..X...",
              "    ..E"]),
    Room(title:"The Elbow",law:"Inertia",
         tip:"Remove friction to glide over red strips. Steel stops a glide. An open end drops you. Restore friction to walk.",
         hint:"Steel catches the first run one lane wide of the next.",
         map:[" .. ...",
              ".P.X...",
              "...X..#",
              "... ...",
              " .. XX ",
              "   ... ",
              "E...#. "]),
    Room(title:"Counterflow",law:"Inertia",
         tip:"Remove friction to glide over red strips. Steel stops a glide. An open end drops you. Restore friction to walk.",
         hint:"Move between the tracks before each crossing.",
         map:[" E  #..",
              " ..X...",
              "#..X...",
              "  X XX ",
              "...X..#",
              "... ...",
              ".P.. .."]),
    Room(title:"Return Circuit",law:"Inertia",
         tip:"Remove friction to glide over red strips. Steel stops a glide. An open end drops you. Restore friction to walk.",
         hint:"The shortest line to the exit has no backstop.",
         map:["..# .#.",
              "...X...",
              "#..X..#",
              " XX XX ",
              "...X...",
              "... ..#",
              "E.# .P#"]),
    Room(title:"Two Places",law:"Resonance",
         tip:"With resonance on, step off a mark as if standing on its twin. Switch off to leave from here.",
         hint:"A twin alone in the void has no neighbors. Silence the link.",
         map:["... ...",
              ".P. .A.",
              "... ...",
              "..A  C ",
              "    ...",
              " C ....",
              "    .E."]),
    Room(title:"Relay Station",law:"Resonance",
         tip:"With resonance on, step off a mark as if standing on its twin. Switch off to leave from here.",
         hint:"The relay can pass through two islands before it goes quiet.",
         map:["... E..",
              "C.. ...",
              " D  .A.",
              "   A . ",
              "..  ...",
              ".DP ..C",
              "... ..."]),
    Room(title:"Split Signal",law:"Resonance",
         tip:"With resonance on, step off a mark as if standing on its twin. Switch off to leave from here.",
         hint:"The paired marks side by side are easier to walk past in silence.",
         map:["D.  .. ",
              ".AA ...",
              " .   C ",
              "..C P..",
              "  .   .",
              "..  D. ",
              "... E.."]),
    Room(title:"False Origin",law:"Resonance",
         tip:"With resonance on, step off a mark as if standing on its twin. Switch off to leave from here.",
         hint:"On the narrow bridge, the nearest tile must remain itself.",
         map:["... ..A",
              "..A ...",
              ".P.  C ",
              "   C . ",
              "D..  D.",
              "... ...",
              ".E. ..."]),
]

// The two printed marks become one point in space. Movement starts from
// the far impression, so the chosen direction still matters at a ledge.
func resonantTwin(_ room:Room,_ p:Cell) -> Cell? {
    let glyph=room.tile(p)
    guard "ACD".contains(glyph) else { return nil }
    return room.cells(glyph).first { $0 != p }
}

func earlyTarget(_ index:Int,_ state:Run,_ d:Cell) -> Cell {
    let room=rooms[index]
    let start=state.bot
    guard state.active, d != Cell(0,0) else { return start+d }
    if index>=12 {
        return (resonantTwin(room,start) ?? start)+d
    }

    // Steel is a brake, holes are falls, and a live strip is safe only
    // in transit. Return the actual impact tile for the shared step check.
    var p=start+d
    if room.wall(p) { return p }
    while room.tile(p) != " " {
        if room.wall(p+d) { return p }
        p=p+d
    }
    return p
}
