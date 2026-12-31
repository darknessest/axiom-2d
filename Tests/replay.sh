#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
bin=$(mktemp -d)
trap 'rm -f "$bin/replay"; rmdir "$bin"' EXIT
swiftc Sources/Axiom/{Model,Field,Geometry,Physics,Logic}.swift Tests/Replay.swift -o "$bin/replay"
"$bin/replay" $(cat Tests/{physics,field,geometry,logic}.txt)
