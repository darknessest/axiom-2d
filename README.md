# Axiom

A one-finger physics game for iPhone and iPad. Four machines hang in a vertical research facility. Each one lets you break a different physical law. The robot on the observation deck is there to watch what happens.

## Live experiments

Each of the four machines has four stages. Start with **The Bell**. Hold anywhere while the pendulum swings. Watch the core heat up and the glass stiffen. Lift your finger to let the hammer strike. Now try to put the glass back together while the hammer keeps moving.

A discovery carries you into the next stage once you lift your finger. After the fourth stage, tap to descend. The upper-left menu pauses time. Tap a machine name to pick up the first unfinished stage, or choose a number to revisit a specific stage. A mint number marks a discovery. On iOS, the game remembers the stage you opened. Discoveries from v0.9.0 unlock the second stage of their respective machines.

**Original chambers** opens the earlier 36-room campaign. Choose **Live experiments** in its menu to come back. Each mode remembers its place separately on iOS.

## Install with LiveContainer

Open **Sources → +** in LiveContainer and paste this URL.

```text
https://github.com/darknessest/axiom-2d/releases/latest/download/apps.json
```

[Download the latest unsigned IPA](https://github.com/darknessest/axiom-2d/releases/latest/download/Axiom.ipa) in Safari. From LiveContainer, use **+** and select the downloaded file. Releases may lag the source on main.

* [Play guide, design notes, and new experiments](DESIGN.md)
* [Native builds and IPA releases](BUILD.md)

Open `Axiom.xcodeproj` with Xcode 16 or newer. The game has no external package dependencies.

## Checks

Run `bash Tests/replay.sh` with Swift installed to check solutions and failed attempts across 16 stages and replay all 36 original solutions. The five Python solvers in `Tests/` also check that neither fixed setting can solve a room. Run `python3 Tests/audit.py` to measure how often a random sequence of safe actions reaches the exit. Only a version tag or a manual release request starts the macOS workflow.

## Original chambers

Tap the adjacent orange cube or swipe down and right to fire it through the cracked concrete. Ribbed steel stays intact. A gold magnet catches it. Walk onto the rubble and activate One-way force before pushing the second cube. Blue fields absorb impacts. An open edge behind you can turn recoil into a fall.

In this mode, Axiom reopens the last chamber you entered on iOS. Each launch starts the room from its original layout. On the first launch after upgrading an older save, Axiom opens the furthest unlocked room.

In rooms with gold crystals, collect one for every diamond on the exit. In Free Fall, clearing a deck also lowers its amber rails. Crystals and the lightning button work independently. When the exit turns mint, step inside and wait for the scanner to pass. Tap the arrow to continue.

Drag horizontally to orbit the chamber against a fixed skyline. Free Fall keeps a fixed view so you can swipe down toward a marked landing. Tap the lightning button to change the power, or drag it to the other side. The title fades after arrival. Find the power and optional clue under Field notes in the menu. Tap a neighboring tile or cube for one step or push. Distant taps never plan a route. Swipe diagonally for directional moves, including leaps and seam crossings. Open the menu for undo and restart. The native iOS build adds industrial effects, a ventilation loop, a chamber chime and four ambient tracks. The menu remembers separate settings for sound and haptics.
