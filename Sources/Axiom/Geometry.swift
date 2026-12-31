let geometryRooms: [Room] = [
    Room(title: "Outer Circuit", scope: "World", law: "Edge loop",
         tip: "Walk or push off an outer edge to return on the opposite edge.",
         hint: "Walk up-left off the rim. Use a second pair of edges to reach the higher crystal.",
         map: ["  .+   ",
               "  ..###",
               "  ## .E",
               "..P# ..",
               ".##  #.",
               " #   #+",
               "  ....."]),
    Room(title: "Freight Loop", scope: "World", law: "Edge loop",
         tip: "Walk or push off an outer edge to return on the opposite edge.",
         hint: "Send the lower cube down-left twice. Follow it through the edge to reach the crystal.",
         map: ["  .+   ",
               "  T.##E",
               "    X..",
               "BP.  T.",
               ".X. ##.",
               "... ##.",
               "  B  .."]),
    Room(title: "Inside Out", scope: "World", law: "Twisted loop",
         tip: "Cross an outer edge to reappear at its mirror point on the opposite edge.",
         hint: "Cross the middle of the edge first. Cross near a corner to see how the twist works.",
         map: ["..   ..",
               ".+   .E",
               " #   # ",
               ".. # ..",
               ".. # .+",
               "P. # ..",
               "##   ##"]),
    Room(title: "Through the Needle", scope: "World", law: "Twisted loop",
         tip: "Cross an outer edge to reappear at its mirror point on the opposite edge.",
         hint: "Push each cube across a different edge. Keep pushing once more after each cube crosses.",
         map: ["... ..E",
               " T# X..",
               ".T. #..",
               "### #.#",
               "#.# .PB",
               "..X #..",
               ".+  .B."]),
    Room(title: "Skip Stitch", scope: "World", law: "Side mirror",
         tip: "Up-left and down-right steps flip you and pushed cubes to the opposite row.",
         hint: "Step down-right three times. Switch the mirror off for the middle step.",
         map: ["       ",
               " .P# . ",
               " .## E ",
               "   X . ",
               " .## . ",
               " ..+.X ",
               "       "]),
    Room(title: "Bank Shot", scope: "World", law: "Side mirror",
         tip: "Up-left and down-right steps flip you and pushed cubes to the opposite row.",
         hint: "Push twice with the mirror off. Step back, then use two mirrored steps to bank the cube.",
         map: ["  # .. ",
               " PB... ",
               "  # #E ",
               "  # ## ",
               " .X... ",
               " .#+.T ",
               "  # ## "]),
    Room(title: "Order Matters", scope: "World", law: "Cross mirror",
         tip: "Every step mirrors you or a cube across the parallel centerline.",
         hint: "Go up-right with the mirror on. Turn it off to reach the first crystal and retrace your steps.",
         map: ["   #.. ",
               " #P#.. ",
               " # # + ",
               "  #X#  ",
               " +.##. ",
               " .# #E ",
               " #     "]),
    Room(title: "Last Reflection", scope: "World", law: "Cross mirror",
         tip: "Every step mirrors you or a cube across the parallel centerline.",
         hint: "Walk up-left, then down-left. Switch on the mirror and step down-left again to send the cube across.",
         map: [" ###.E ",
               " .#... ",
               " ..P#.+",
               "##.X.##",
               ".+#.B. ",
               " ...#. ",
               " T.### "]),
]

// The bot and the cube traverse the same directed edge rule. Applying a
// mirrored step twice restores the transverse coordinate, including on a push.
private func geometryStep(_ from: Cell, _ d: Cell, _ index: Int, _ active: Bool) -> Cell {
    var p = from + d
    guard active else { return p }

    if index < 4 {
        // Glue opposite edges, reversing the seam in the second pair of rooms.
        if !p.inside {
            if index >= 2 {
                if d.x != 0 { p.y = 6 - p.y }
                else { p.x = 6 - p.x }
            }
            p.x = (p.x + 7) % 7
            p.y = (p.y + 7) % 7
        }
    } else {
        // Shifting and reflecting in perpendicular directions do not commute.
        if d.x != 0 { p.y = 6 - p.y }
        else if index >= 6 { p.x = 6 - p.x }
    }
    return p
}

func geometryMove(_ room: Room, _ state: Run, _ d: Cell, _ index: Int) -> Run {
    let destination = geometryStep(state.bot, d, index, state.active)
    guard room.open(destination) else { return state }
    var next = state
    if let i = state.cubes.firstIndex(of: destination) {
        let target = geometryStep(destination, d, index, state.active)
        guard room.open(target), !state.cubes.contains(target) else { return state }
        next.cubes[i] = target
    }
    next.bot = destination
    return next
}
