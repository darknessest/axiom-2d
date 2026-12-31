"""Breadth-first check of the eight geometry puzzles, using their actual Swift maps."""
from collections import deque
from pathlib import Path
import re

MOVES = dict(U=(0,-1), D=(0,1), L=(-1,0), R=(1,0))


def next_tile(cell, delta, law):
    x, y = cell
    dx, dy = delta
    x += dx
    y += dy
    if law in (0, 1):
        if law == 1:
            if x not in range(7):
                y = 6 - y
            elif y not in range(7):
                x = 6 - x
        x %= 7
        y %= 7
    if law in (2, 3) and dx:
        y = 6 - y
    if law == 3 and dy:
        x = 6 - x
    return x, y


def solve(rows, law, fixed=None):
    assert len(rows) == 7 and all(len(row) == 7 for row in rows)
    tiles = {(x, y): v for y,row in enumerate(rows) for x,v in enumerate(row) if v not in " #X"}
    def find(symbols):
        return frozenset(p for p,v in tiles.items() if v in symbols)
    start, = find('P')
    goal, = find('E')
    targets = find('T*')
    blocks = find('B*')
    assert len(blocks) == len(targets)
    adj = {}
    for on in (True, False):
        for cell in tiles:
            adj[cell, on] = {m:n for m,d in MOVES.items()
                             if (n:=next_tile(cell, d, law if on else -1)) in tiles}
    state = start, blocks, find('+'), bool(fixed)
    seen = {state}
    queue = deque([(state,'')])
    while queue:
        (p, blocks, chips, on), path = queue.popleft()
        if p == goal and not chips and targets == blocks:
            return path
        def add(m, state):
            if state not in seen:
                queue.append((state, path + m))
                seen.add(state)
        if fixed is None:
            add('!', (p, blocks, chips, not on))
        for m,n in adj[p, on].items():
            new = blocks
            if n in blocks:
                b = adj[n, on].get(m)
                if b is None or b in blocks:
                    continue
                new = blocks.difference([n]).union([b])
            add(m, (n, new, chips.difference([n]), on))
    return None

if __name__ == '__main__':
    root = Path(__file__).resolve().parents[1]
    source = (root / 'Sources' / 'Axiom' / 'Geometry.swift').read_text()
    rooms = [re.findall(r'"([^"]+)"',rows) for rows in re.findall(r'map:\s*\[([^\]]+)\]',source)]
    assert len(rooms) == 8
    proofs = (root / 'Tests' / 'geometry.txt').read_text().splitlines()
    assert len(proofs) == len(rooms)
    for i, rows in enumerate(rooms):
        law = i//2
        path = solve(rows, law)
        assert path and path == proofs[i], (i,path)
        assert solve(rows, law, False) is None
        if law in (1, 3):
            # The harder variants cannot be solved with the introductory law.
            assert solve(rows, law - 1) is None
        if law >= 2:
            assert solve(rows, law, True) is None
        print(f"Chamber {i+17}: {path} ({len(path)} actions)")
