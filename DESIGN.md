# Axiom • field notes

In First Impulse, tap the cube beside the robot. The ribbed steel wall at its back absorbs the recoil. The cube blasts through cracked concrete, crosses a gap and snaps onto a gold magnet. Walk onto the rubble. Try pushing the second cube without changing the law. This time there is nothing behind the robot to catch it.

Axiom uses a turn-based grid with finite launch energy, momentum transfer and acceleration. Each room has one power. Open Field notes in the menu to learn about it. Tap the lightning button to apply the effect. Tap it again to restore ordinary physics. Drag the button left or right to dock it on your preferred side. The game remembers that choice. The power can affect the robot, a class of objects, or the entire room.

## How to play

Tap a tile to walk along a clear route. Tap an adjacent cube to push. Drag horizontally to rotate the room outside Free Fall. Swipe diagonally to take one step. The direction follows the slopes of the floor even after a turn. Restart restores the starting angle used in hints. Use diagonal swipes near edges or when a tide is running. Mint dots show possible robot landing positions. A long tap route stops if the chamber is solved. Open the upper-left menu for undo, restart and the native sound and haptic controls. Undo works one step at a time, including each step of a tap route and each power change.

Blue curtains between steel emitters hold the robot and flying cargo on the deck. They also absorb recoil. Unguarded edges allow a fall. The robot's red edge lights follow the selected power. Mint dots mark safe destinations, including a safe skip over a gap or a crossing through an active seam. Empty space ignores taps. Swipe to commit to a step. An adjacent cube tap commits to a push, including its recoil. Missing a landing restarts the chamber and clears its undo history.

### Reciprocity

* With a ribbed steel wall directly behind the robot, a push launches a cube. Gold brackets show the stopping tile. Red warns of a loss. A shot starts with five tiles of range. Breaking a cracked panel or hitting a cube costs an extra tile. The first cube stops at contact and the next carries the remaining momentum. A shot can clear a single gap. Gold magnets stop the cube early, and friction can leave it on ordinary steel. A lost cube restarts the room.
* Without steel or a field behind it, an ordinary push kicks the robot backward. Recoil can clear one gap onto a safe tile. A red ring on the cube warns of a fatal kick.
* Follow Through replaces both moves with a one-tile push. The robot walks into the cube’s old spot. Undoing a successful shot also restores broken barriers.

### Free Fall

Collect every crystal on your current deck to lower its amber rails. Walk to a lit edge and follow the dotted path. A mint ring marks a safe landing. Tap the ring or swipe straight down to descend. Diagonal swipes select individual edges. An amber bolt on the path means the other reach would land safely. Tap the amber bolt or the power button to change reach. A normal fall travels two tiles horizontally and Air stride travels three.

A floor tap can take you to the lip. The drop itself takes a separate gesture. The camera stays fixed in rooms 05–08. Every drop goes down the screen, and a horizontal drag leaves the view alone. A miss at an exposed edge still restarts the chamber.

### Other rooms

Orange blocks belong on diamond pads. Loose crystals are picked up by landing on them. Raised blocks and red crosses stop ordinary walking. The violet beacon turns mint when the room is powered. Reach it to unlock the next room. The upper-left menu opens Field notes. Choose “Listen for a clue” for a short riddle. A cleared room is always available through Chambers.

## Sound and motion

The robot and cargo cases use narrow highlights and dark silhouettes against the red shaft. Visual references include the maintenance spaces in [Remedy’s Control gallery](https://www.remedygames.com/games/control) and gameplay in [What is Control](https://store.steampowered.com/app/870780/). SwiftUI draws the original machinery and scenery.

A ventilation drone runs beneath the music. Steps, sliding metal, fractures, falls, mechanical catches and field strikes each have their own sound and haptic pattern. Turn either channel off independently in the menu. Haptic detail depends on device support.

The title appears briefly on entry with a soft metal chime. Gameplay has no persistent text. Each chamber has a quiet instrumental loop. The four original tracks rotate in a different order between chapters. In the upper-left menu, tap Sound on iOS to mute or resume. The app remembers your preference. Music uses the iOS ambient audio session, which respects silent mode. The cloud preview animates the same Swift scenes and runs without native audio or vibration.

The maintenance robot scans the room with a narrow amber visor. Ordinary steps keep its feet on the deck. Quick swipes queue behind the current step. Pushes brace the arms, recoil slides the robot back and free falls accelerate toward the bottom of the shaft.

A short push accelerates the crate under load and then lets it coast. A magnet catches it with some speed left. A launch starts with the same impulse regardless of the destination. Each broken panel and each transfer to a second crate reduces the remaining energy. Once a crate leaves the deck it keeps moving sideways as it falls. The impact sounds, haptics and visual effects use the same timeline.

Cargo casts a short shadow shaped like its base. The footprint turns with the room while the light stays on the left. The brightness of each case panel changes continuously as it turns.

Gold crystals feed the exit. A pulse from each pickup fills one diamond between the rails. When the diamonds are full and any floor pads are satisfied, the exit turns mint. In Free Fall, collecting every crystal on a deck also releases its amber safety rails. Air Stride works independently.

On the final footfall the exit locks around the robot. A scanner passes from the visor to the boots. A column of light carries the charge up the shaft as a ripple crosses the deck. The camera stays in place. The bottom arrow appears as the rails retract.

The app remembers the last chamber entered, including replays. A fresh launch starts that puzzle from its initial layout. If a previous version saved only unlock progress, the first launch opens the furthest unlocked room.

## The nine experiments

| Rooms | Scope | Experiment | What players discover |
|---|---|---|---|
| 01–04 • Reciprocity | Player | Follow Through | Brace to launch, recoil across a gap, or follow a cube to avoid a fall. |
| 05–08 • Free Fall | Player | Air stride | Step over the edge to drop two tiles or glide three. Collect each crystal on your way down. Missing a landing resets the room and clears its undo history. |
| 09–12 • Linked Matter | Object | Entanglement | A push moves the entire set of cubes. One obstructed cube can stop the whole set. |
| 13–16 • Tidal Fields | World | Gravity tide | Cubes drift one tile, then two on consecutive steps. Pads, pushes, collisions and turning off the tide cancel momentum. |
| 17–20 • Discontinuity | Player | Quantum step | Skip the intermediate tile. A long stride can cross danger but can also skip the crystal you need. |
| 21–24 • Seams | World | Edge loop, Twisted loop | Opposite edges connect. Later, the seam reverses the coordinate along the edge too. Cubes travel through it. |
| 25–28 • Reflection | World | Side mirror, Cross mirror | Each step can flip the perpendicular coordinate. Try the same two steps in the opposite order. |
| 29–32 • Distance | Object | Wide field | A cube can power several gold pads. Expanding its reach to the corners can accidentally energize a red pad. |
| 33–36 • Logic | World | Negation | Flip which color wants a cube and which must stay clear. Count the cubes before you commit. |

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

Run the five Python programs in Tests individually to search the actual level maps. Each compares a shortest route with the saved answer and checks that leaving the switch off cannot solve the room. Run Tests/replay.sh with Swift installed to replay all saved routes against the game logic. In the answer files, L and R move up-left and down-right, U and D move up-right and down-left, and ! flips the switch.
