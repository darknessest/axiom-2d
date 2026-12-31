// Three experiments in what it means for two points to be adjacent.
// The exit is always live. Nothing has to be collected or pushed.
let geometryRooms:[Room] = [
    // Lattice
    Room(title:"Measured Mile",  law:"Double spacing",
         tip:"Change the spacing of the world. Every step spans two tiles instead of one. Only the landing counts.",
         hint:"The missing floor counts as one beat. Watch which foot reaches the corner.",
         map:[" .P.X..",
              "     ..",
              "E    ..",
              ".    ..",
              ".    ..",
              ".... ..",
              "..X... "]),
    Room(title:"Half Steps",  law:"Double spacing",
         tip:"Change the spacing of the world. Every step spans two tiles instead of one. Only the landing counts.",
         hint:"A long stride keeps finding the same half of the grid. Break the rhythm.",
         map:["     E ",
              "...  . ",
              ".....X ",
              "...X...",
              " X. ...",
              " P  ...",
              "       "]),
    Room(title:"Stairwell",  law:"Double spacing",
         tip:"Change the spacing of the world. Every step spans two tiles instead of one. Only the landing counts.",
         hint:"Take the diagonal apart. Each break has a near bank and a far bank.",
         map:["E.   ..",
              "..   ..",
              " X .. .",
              " ..X.. ",
              ".... X ",
              " .   ..",
              "..   .P"]),
    Room(title:"Between Beats",  law:"Double spacing",
         tip:"Change the spacing of the world. Every step spans two tiles instead of one. Only the landing counts.",
         hint:"The neighboring exit lies a world away. Cross the middle before you turn.",
         map:[" ...  .",
              " ......",
              "   ..X.",
              "E  X  P",
              ". ..   ",
              "...... ",
              ".  ... "]),
    // Seams
    Room(title:"Outer Circuit",  law:"Edge loop",
         tip:"One pair of opposite edges meets at a time. Switch to join the other pair. Swipe out across a joined edge.",
         hint:"Two different horizons lead home. The far side of the first is the beginning of the second.",
         map:["  ...  ",
              "  E..  ",
              "  X  ..",
              "..PX ..",
              "..    .",
              " X   ..",
              "  ....."]),
    Room(title:"Three Folds",  law:"Edge loop",
         tip:"One pair of opposite edges meets at a time. Switch to join the other pair. Swipe out across a joined edge.",
         hint:"The exit is close enough to see. The way to it touches three horizons.",
         map:["  . .. ",
              "...X...",
              " .E    ",
              "  X   .",
              "  P   .",
              "...X...",
              "    .. "]),
    Room(title:"Inside Out",  law:"Twisted loop",
         tip:"One pair of opposite edges meets at a time. Each crossing reverses your position along the edge. Switch to change the joined pair.",
         hint:"A shore two steps from one corner meets a shore two steps from its opposite.",
         map:["  E..  ",
              "    X..",
              "     ..",
              "..XP.. ",
              "...    ",
              " ..    ",
              " ..    "]),
    Room(title:"Through the Needle",  law:"Twisted loop",
         tip:"One pair of opposite edges meets at a time. Each crossing reverses your position along the edge. Switch to change the joined pair.",
         hint:"The far corner is a decoy. Count from the other end.",
         map:[" .E  . ",
              " .X  . ",
              "  P ...",
              " ..X...",
              "... .. ",
              ".    ..",
              "     .."]),
    // Reflection
    Room(title:"Butterfly",  law:"Side mirror",
         tip:"Switch on to reflect your row with every step along the left–right axis. Steps along the other axis stay ordinary.",
         hint:"The two wings touch where one short step casts a long shadow.",
         map:["....   ",
              "....X..",
              "     ..",
              "E.   .P",
              "..     ",
              "..X....",
              "   ...."]),
    Room(title:"Inverted Arch",  law:"Side mirror",
         tip:"Switch on to reflect your row with every step along the left–right axis. Steps along the other axis stay ordinary.",
         hint:"Walk down to climb. Keep the high bridge still until its last step.",
         map:[" ... . ",
              "X.....X",
              "E     P",
              ".     .",
              ".     .",
              ".     .",
              ".     ."]),
    Room(title:"Order Matters",  law:"Cross mirror",
         tip:"Switch on to reflect your position across the axis of each step. Changing the order of two steps changes where you land.",
         hint:"The missing rung is reflected across the shaft. Try the other direction first.",
         map:["   ....",
              "     . ",
              " .  .. ",
              " .X... ",
              " P.X   ",
              "       ",
              "E...   "]),
    Room(title:"Last Reflection",  law:"Cross mirror",
         tip:"Switch on to reflect your position across the axis of each step. Changing the order of two steps changes where you land.",
         hint:"The middle line absorbs a reflection. Cross it before seeking the far corner.",
         map:["   .  P",
              "  .. ..",
              ". ..X..",
              "...   .",
              "       ",
              " ..X   ",
              "...E   "]),
]

// Campaign indices are zero-based. The solver and the renderer both use
// this destination before testing the landing for a wall, gap or hazard.
func geometryTarget(_ index:Int,_ state:Run,_ d:Cell) -> Cell {
    var p=state.bot+d
    if index<20 { return state.active ? p+d:p }
    if index<24 {
        // A cylinder joins one pair of boundaries. A half twist reverses
        // distance along the crossing. An unjoined edge remains a cliff.
        if state.active && !(0...6).contains(p.x) {
            p.x=(p.x+7)%7
            if index>=22 { p.y=6-p.y }
        } else if !state.active && !(0...6).contains(p.y) {
            p.y=(p.y+7)%7
            if index>=22 { p.x=6-p.x }
        }
        return p
    }
    if state.active {
        if d.x != 0 { p.y=6-p.y }
        else if index>=26 { p.x=6-p.x }
    }
    return p
}
