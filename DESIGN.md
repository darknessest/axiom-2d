# Axiom • field notes

A push is the first experiment. Try pushing the orange cube immediately. It moves one tile while your robot kicks backward over the gap. Undo, switch on Follow Through, and push the same cube. This time both pieces move forward. The puzzle starts with one question. Which side of the gap do you want to end up on?

Axiom translates nonreciprocal forces into a discrete movement rule. Its turns describe outcomes, without calculating forces or accelerations. Each room has a single switch. A label tells you whether it changes the player, a class of objects, or the whole world. No pair selection is needed.

## How to play

Tap a tile to walk along a clear route. Tap an adjacent cube to push. The four arrows follow the slopes of the floor. Use them for a single precise move, especially near edges or when a tide is running. Bright arrows mark legal actions. Mint dots show possible robot landing positions. A long tap route stops if the chamber is solved. Undo works one step at a time, including each step of a tap route and each switch change. Reset starts the room over.

Orange blocks belong on diamond pads. Loose crystals are picked up by landing on them. Raised blocks, gaps and red crosses block ordinary walking. The violet beacon turns mint when the room is powered. Reach it to unlock the next room. The question mark shows the local law and an optional hint. A cleared room is always available through Chambers.

## The eight experiments

| Rooms | Scope | Experiment | What players discover |
|---|---|---|---|
| 01–04 • Reciprocity | Player | Follow Through | Recoil can cross a gap. Following the cube instead lets you push with your back to a wall. |
| 05–08 • Linked Matter | Object | Entanglement | A push moves the entire set of cubes. One obstructed cube can stop the whole set. |
| 09–12 • Tidal Fields | World | Gravity tide | After each step the cubes drift down-right. Block the current with your body, or move aside at just the right time. |
| 13–16 • Discontinuity | Player | Quantum step | Skip the intermediate tile. A long stride can cross danger but can also skip the crystal you need. |
| 17–20 • Seams | World | Edge loop, Twisted loop | Opposite edges connect. Later, the seam reverses the coordinate along the edge too. Cubes travel through it. |
| 21–24 • Reflection | World | Side mirror, Cross mirror | Each step can flip the perpendicular coordinate. Try the same two steps in the opposite order. |
| 25–28 • Distance | Object | Wide field | A cube can power several gold pads. Expanding its reach to the corners can accidentally energize a red pad. |
| 29–32 • Logic | World | Negation | Flip which color wants a cube and which must stay clear. Count the cubes before you commit. |

## Other laws worth prototyping

These sketches are experiments for future rooms. Each uses a single switch and shows its consequences directly on the floor.

* **Player • Borrowed impulse.** Each push stores a kick instead of applying it. A trail of arrows records the debt. Turn the law off to discharge it. Build two kicks against a wall, walk around the corner, then release them over a two-tile chasm.
* **Object • Negative response.** Walking away from a blue cube sends it in the opposite direction to your step. Stand between two cubes and walk toward one. The other retreats into a socket you cannot approach.
* **World • Conservation of motion.** There is only one moving object at a time. Hitting a cube hands it your remaining steps. Launch a cube down an ice channel, then intercept it before it passes the pad.
* **Object • Delayed cause.** A struck cube displays a translucent destination. The push arrives one turn later, so you can get out of the way, step in to cancel the motion, or allow it to close a bridge behind you.
* **Player • Direction has memory.** Carry a compass whose arrow rotates when crossing a marked seam. Walk a loop to change which way a locked launcher points without changing your position. This is a toy example of holonomy.
* **World • No global left.** Walking around a twisted belt mirrors the robot's handedness. A left-handed key fits a right-handed socket only after one circuit. Two circuits restore the original state.
* **World • Order of events.** Each beat has a rising floor and a moving cube. Change whether the floor rises before or after movement. Trap one cube on a shelf while another rolls beneath it.
* **Object • Local time.** Lit cubes experience two ticks for every one in shadow. Move a shade across twin tracks so two independently moving cubes reach distant pads on the same beat.
* **Player • Exclusion.** You can occupy a cube’s cell while the law is off. Restore it to eject the lighter body into the last empty cell on its approach line. Enter a blocked corridor from the wrong end.
* **World • Parity.** A bridge exists when an odd number of sensors are active. Turning on a second sensor removes it. Move one cube onto two pads at once to preserve a bridge while opening a gate.

## Verification

Run the four Python programs in Tests individually to search the actual level maps. Each compares a shortest route with the saved answer and checks that leaving the switch off cannot solve the room. Run Tests/replay.sh with Swift installed to replay all saved routes against the game logic. In the answer files, L and R move up-left and down-right, U and D move up-right and down-left, and ! flips the switch.
