"""Check the law transitions in chambers 09–16, including blind-play stress."""
from collections import deque
from pathlib import Path
import random
import re


MOVES = {'R': 1, 'L': -1, 'D': 1j, 'U': -1j}


def graph(rows, inertia):
    assert len(rows) == 7 and all(len(r) == 7 for r in rows)
    m = {x + y * 1j: v for y,row in enumerate(rows) for x,v in enumerate(row)}
    symbols = ''.join(rows)
    assert set(symbols) <= set(" .#XPE" if inertia else " .ACDPE")
    for glyph in 'ACD':
        assert symbols.count(glyph) in (0, 2)
    floor = {p for p,v in m.items() if v not in " #X"}
    start, = (p for p in floor if m[p] == 'P')
    goal, = (p for p in floor if m[p] == 'E')
    adj = {}
    for p in floor:
        for active in (False, True):
            edges = adj[p,active] = {}
            for k,d in MOVES.items():
                origin = p
                if active and not inertia and m[p] in 'ACD':
                    origin, = (q for q in floor if q != p and m[q] == m[p])
                target = origin + d
                if active and inertia:
                    while m.get(target,' ') not in " #":
                        target += d
                    if m.get(target) == '#':
                        target -= d
                if target not in floor or target == p:
                    continue
                edges[k] = target, active
            edges['!'] = p, not active
    return (start,False),goal,adj


def solve(start, goal, adj, fixed=None):
    """Breadth first. Try the entire room under either fixed law as well."""
    initial = start if fixed is None else (start[0],fixed)
    q = deque([(initial,'')])
    seen = {initial}
    while q:
        state, path = q.popleft()
        if state[0] == goal:
            return path
        for key,dest in adj[state].items():
            if fixed is not None and key == '!':
                continue
            if dest not in seen:
                seen.add(dest)
                q.append((dest,path+key))


def blind(start,goal,adj,attempts=2000):
    """Uniform among safe moves and law changes. Avoid reversing if possible."""
    rng = random.Random(92103)
    choices = {}
    wins = 0
    for _ in range(attempts):
        prev,state = None,start
        for turn in range(40):
            if (prev,state) not in choices:
                moves = list(adj[state].values())
                choices[prev,state] = [n for n in moves if n != prev] or moves
            prev,state = state,rng.choice(choices[prev,state])
            if state[0] == goal:
                wins += 1
                break
    return wins / attempts


if __name__ == '__main__':
    root = Path(__file__).resolve().parents[1]
    source = (root / 'Sources/Axiom/Field.swift').read_text()
    rooms = [re.findall(r'"([^"]+)"',rows) for rows in re.findall(r'map:\s*\[([^\]]+)\]',source)]
    paths = (root / 'Tests/field.txt').read_text().splitlines()
    assert len(paths) == len(rooms) == 8
    for i,rows in enumerate(rooms):
        g = graph(rows,i<4)
        path = solve(*g)
        assert path and path == paths[i], (i,path)
        assert solve(*g,False) is None and solve(*g,True) is None
        # No room can be solved under just one fixed law.
        # The opening experiments teach one crossing, the others need two or more.
        state, _, adj = g
        crossings = 0
        for key in path:
            destination = adj[state][key]
            if key != '!' and destination[0] != state[0] + MOVES[key]:
                crossings += 1
            state = destination
        assert crossings >= (1 if i % 4 == 0 else 2)
        rate = blind(*g)
        assert rate < 0.25, (i+9, rate)
        print(f"Chamber {i+9}: {path}, blind clears {rate:.1%}")
