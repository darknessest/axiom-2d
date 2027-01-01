#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
bin=$(mktemp -d)
trap 'rm -f "$bin/replay"; rmdir "$bin"' EXIT
swiftc -D AXIOM_TEST Sources/Axiom/{Model,Field,Geometry,Physics,Logic,Cliffs,Motion,Experiments,Gravity,Anomaly,Fracture,Singularity,Paradox,Inversion}.swift Tests/Machines.swift Tests/{Fracture,Singularity,Paradox,Inversion}Checks.swift Tests/Replay.swift -o "$bin/replay"
"$bin/replay" $(cat Tests/{physics,cliffs,field,geometry,logic}.txt)
