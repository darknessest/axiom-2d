#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
bin=$(mktemp -d)
trap 'rm -f "$bin/replay"; rmdir "$bin"' EXIT
swiftc Sources/Axiom/{Model,Field,Geometry,Physics,Logic,Cliffs,Motion}.swift Tests/Replay.swift -o "$bin/replay"
"$bin/replay" $(head -n 4 Tests/physics.txt; cat Tests/cliffs.txt; tail -n 4 Tests/physics.txt; cat Tests/{field,geometry,logic}.txt)
