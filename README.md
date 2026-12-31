# Axiom

A turn-based SwiftUI puzzle game about rewriting the laws of a miniature world. Experiment with recoil, shared motion, tides, discontinuous steps, twisted space, reflections, distance and logic across 32 chambers.

Tap the orange cube in the first chamber, undo, switch on Follow Through, and tap it again. The same action takes the robot to opposite sides of the gap.

* [Play guide, design notes, and new experiments](DESIGN.md)
* [Native builds and private IPA releases](BUILD.md)

Open `Axiom.xcodeproj` with Xcode 16 or newer. The game has no external package dependencies.

## Checks

Run `bash Tests/replay.sh` with Swift installed. The four Python solvers in `Tests/` also check that the normal laws alone cannot solve the rooms. Only a version tag or a manual release request starts the macOS workflow.
