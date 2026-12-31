# Axiom

A turn-based SwiftUI puzzle game about rewriting the laws of a miniature world. Experiment with recoil, cliff descents, shared motion, tides, discontinuous steps, twisted space, reflections, distance and logic across 36 chambers.

Tap the orange cube next to the robot to fire it through the cracked concrete. Ribbed steel stays intact. A gold magnet catches it. Walk onto the rubble and activate Follow Through before pushing the second cube. Blue fields absorb impacts. An open edge behind you can turn recoil into a fall.

* [Play guide, design notes, and new experiments](DESIGN.md)
* [Native builds and private IPA releases](BUILD.md)

Open `Axiom.xcodeproj` with Xcode 16 or newer. The game has no external package dependencies.

## Checks

Run `bash Tests/replay.sh` with Swift installed. The five Python solvers in `Tests/` also check that the normal laws alone cannot solve the rooms. Only a version tag or a manual release request starts the macOS workflow.

Drag horizontally to orbit each chamber. Tap the lightning button to change the power, or drag it to the other side. The title fades after arrival. Find the power and optional clue under Field notes in the menu. Swipe diagonally for precise steps. Open the menu for undo and restart. The native iOS build adds industrial effects, a ventilation loop, a chamber chime and four ambient tracks. The menu remembers separate settings for sound and haptics.
