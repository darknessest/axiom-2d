"""Breadth-first check of the tide and quantum chambers."""
from collections import deque
from pathlib import Path
import re

dirs = {'R': 1, 'L': -1, 'D': 1j, 'U': -1j}


def drift(floor, pads, robot, cubes, momentum, pushed, accelerate=True):
    # The swift game keeps indices. Here a cube is identified by its old square.
    moving = {c: c for c in cubes}
    free = floor - pads - {pushed}
    sliding = {c for c in cubes if c in free}
    for phase in range(2 if accelerate else 1):
        for c in sorted(sliding, key=lambda x: -moving[x].real):
            if phase and c not in momentum:
                continue
            target = moving[c] + 1
            if target not in floor or target == robot or target in moving.values():
                sliding.remove(c)
                continue
            moving[c] = target
            if target in pads:
                sliding.remove(c)
    # Contact with a stationary obstacle removes speed before the next turn.
    stopped = {robot} | {p for c, p in moving.items() if c not in sliding}
    for c in sorted(sliding, key=lambda x: -moving[x].real):
        if moving[c] + 1 not in floor or moving[c] + 1 in stopped:
            stopped.add(moving[c])
    return frozenset(moving.values()), frozenset(moving.values()) - stopped


def solve(m, tide, switch=True, accelerate=True):
    floor = {p for p in m if m[p] not in ' #X'}
    a, = [p for p in m if m[p] == 'P']
    b = frozenset(p for p in m if m[p] == 'B')
    c = frozenset(p for p in m if m[p] == '+')
    pads = {p for p in m if m[p] == 'T'}
    exit_, = [p for p in m if m[p] == 'E']
    q = deque([(a, b, c, False, frozenset(), '')])
    seen = set()
    while q:
        a, b, c, on, momentum, path = q.popleft()
        key = (a, b, c, on, momentum)
        if key in seen:
            continue
        assert len(seen) <= 500000
        seen.add(key)
        if a == exit_ and not c and pads == b:
            return path
        for direction, d in dirs.items():
            p = a + d * (2 if on and not tide else 1)
            if p not in floor:
                continue
            v = b
            pushed = None
            if p in b:
                pushed = p + d
                if pushed in b or pushed not in floor:
                    continue
                v = b - {p} | {pushed}
            sliding = frozenset()
            if on and tide:
                v, sliding = drift(floor, pads, p, v, momentum, pushed, accelerate)
            q.append((p, v, c - {p}, on, sliding, path + direction))
        if switch:
            q.append((a, b, c, not on, frozenset(), path + '!'))
    return ''


def verify_momentum():
    row = set(range(7))
    # A second pulse accelerates. Neither a magnet nor a blocking body can
    # be skipped even when momentum would carry a cube beyond it.
    assert drift(row, set(), -1, {0}, set(), None) == ({1}, {1})
    assert drift(row, set(), -1, {1}, {1}, None) == ({3}, {3})
    assert drift(row, {2}, -1, {1}, {1}, None) == ({2}, set())
    assert drift(row, {2}, -1, {2}, set(), None) == ({2}, set())
    assert drift(row, set(), 3, {0, 1}, {0, 1}, None) == ({1, 2}, set())
    assert drift(row, set(), -1, {1, 2}, {1, 2}, None) == ({3, 4}, {3, 4})
    assert drift(row, set(), -1, {1}, set(), 1) == ({1}, set())


if __name__ == '__main__':
    verify_momentum()
    root = Path(__file__).resolve().parents[1]
    source = (root / 'Sources' / 'Axiom' / 'Field.swift').read_text()
    rooms = [re.findall(r'"([^"]+)"', rows) for rows in re.findall(r'map:\s*\[([^\]]+)\]', source)]
    answers = (root / 'Tests' / 'field.txt').read_text().splitlines()
    assert len(answers) == len(rooms) == 8
    for i, rows in enumerate(rooms):
        assert len(rows) == 7 and all(len(row) == 7 for row in rows)
        m = {x + 1j*y: c for y, row in enumerate(rows) for x, c in enumerate(row)}
        assert solve(m, i < 4) == answers[i]
        assert not solve(m, i < 4, False)
        if i < 4:
            assert solve(m, True, accelerate=False) != answers[i]
        print(i + 13, answers[i])
