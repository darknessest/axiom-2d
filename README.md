# Axiom

A turn-based SwiftUI puzzle game about rewriting the laws of a miniature world. Experiment with recoil, cliff descents, shared motion, tides, discontinuous steps, twisted space, reflections, distance and logic across 36 chambers.

Tap the adjacent orange cube or swipe down and right to fire it through the cracked concrete. Ribbed steel stays intact. A gold magnet catches it. Walk onto the rubble and activate Follow Through before pushing the second cube. Blue fields absorb impacts. An open edge behind you can turn recoil into a fall.

* [Play guide, design notes, and new experiments](DESIGN.md)
* [Native builds and private IPA releases](BUILD.md)

Open `Axiom.xcodeproj` with Xcode 16 or newer. The game has no external package dependencies.

## Checks

Run `bash Tests/replay.sh` with Swift installed. The five Python solvers in `Tests/` also check that the normal laws alone cannot solve the rooms. Only a version tag or a manual release request starts the macOS workflow.

Axiom reopens the last chamber you entered on iOS. Each launch starts the room from its original layout. On the first launch after upgrading an older save, Axiom opens the furthest unlocked room.

In rooms with gold crystals, collect one for every diamond on the exit. In Free Fall, clearing a deck also lowers its amber rails. Crystals and the lightning button work independently. When the exit turns mint, step inside and wait for the scanner to pass. Tap the arrow to continue.

Drag horizontally to orbit the chamber against a fixed skyline. Free Fall keeps a fixed view so you can swipe down toward a marked landing. Tap the lightning button to change the power, or drag it to the other side. The title fades after arrival. Find the power and optional clue under Field notes in the menu. Tap a neighboring tile or cube for one step or push. Distant taps never plan a route. Swipe diagonally for directional moves, including leaps and seam crossings. Open the menu for undo and restart. The native iOS build adds industrial effects, a ventilation loop, a chamber chime and four ambient tracks. The menu remembers separate settings for sound and haptics.
