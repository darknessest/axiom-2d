"""Find shortest solutions and verify mechanical dependencies of chapters 1 and 3."""

from collections import deque
from pathlib import Path
import re

MOVES = dict(U=-7, D=7, L=-1, R=1)


def shift(i, step):
    j = i + step
    if 0 <= j < 49 and (abs(step) == 7 or j // 7 == i // 7):
        return j
    return -100


class Arena:
    def __init__(self, rows, linked, strip):
        source = "".join(rows)
        assert len(rows) == 7 and all(len(row) == 7 for row in rows)
        self.linked = linked
        self.floor = {i for i, t in enumerate(source) if t not in '#%X '}
        self.walls = {i for i, t in enumerate(source) if t == "#"}
        self.cracked = {i for i, t in enumerate(source) if t == "%"}
        x, y, side, length = strip
        normal = MOVES[dict(north="U", south="D", east="R", west="L")[side]]
        self.guards = {(int(x)+7*int(y)+k*(7 if abs(normal)==1 else 1), normal)
                       for k in range(int(length))}
        self.gaps = {i for i, t in enumerate(source) if t == ' '}
        self.pads = {i for i, t in enumerate(source) if t in 'T*'}
        self.goal = source.index('E')
        self.start = (source.index('P'), frozenset(i for i, t in enumerate(source) if t in 'B*'), False, frozenset())
        assert len(self.start[1]) == len(self.pads)

    def advance(self, position, step):
        p, cubes, changed, rubble = position
        floor = self.floor | rubble
        q = shift(p, step)
        if q not in floor:
            return
        if q not in cubes:
            return (q, cubes, changed, rubble)
        if not self.linked and not changed and shift(p, -step) in self.walls - rubble:
            # Track one moving cube at a time. On contact it stays in
            # place, and the struck cube carries the remaining impulse.
            tile = q
            energy = 5
            resting = cubes - {q}
            while energy:
                to = shift(tile, step)
                if (tile, step) in self.guards or to in self.walls:
                    break
                if to < 0:
                    return
                if to in resting:
                    resting = (resting - {to}) | {tile}
                    tile = to
                    energy -= 1
                    continue
                if to in self.gaps:
                    to = shift(to, step)
                    if energy < 2 or to not in self.floor | rubble or to in resting:
                        return
                    energy -= 2
                else:
                    if to in self.cracked - rubble:
                        if energy < 2:
                            break
                        rubble = rubble | {to}
                        energy -= 1
                    energy -= 1
                tile = to
                if tile in self.pads:
                    break
            result = (p, resting | {tile}, changed, rubble)
            if result != position:
                return result
            return
        moving = cubes if changed and self.linked else {q}
        landings = {shift(c, step) for c in moving}
        others = cubes - moving
        if not (landings <= floor and landings.isdisjoint(others)):
            return
        if not self.linked and not changed:
            q = p if (p, -step) in self.guards else shift(p, -step)
            if q in self.gaps:
                q = shift(q, -step)
            if q not in floor or q in cubes:
                return
        if q not in landings:
            return (q, frozenset(others | landings), changed, rubble)

    def solve(self, switch=True, altered=False):
        start = self.start[:2] + (altered, frozenset())
        queue = deque([(start, '')])
        seen = {start}
        while queue:
            position, actions = queue.popleft()
            p, cubes, changed, rubble = position
            if p == self.goal and cubes == self.pads:
                return actions
            for key, step in MOVES.items():
                nxt = self.advance(position, step)
                if nxt and nxt not in seen:
                    seen.add(nxt)
                    queue.append((nxt, actions + key))
            if switch:
                nxt = (p, cubes, not changed, rubble)
                if nxt not in seen:
                    seen.add(nxt)
                    queue.append((nxt, actions + '!'))


def verify():
    path = Path(__file__).resolve().parent
    source = (path.parent / 'Sources' / 'Axiom' / 'Physics.swift').read_text()
    rows = re.findall(r'^        "([ .#%PBET*X]{7})",', source, re.MULTILINE)
    assert len(rows) == 56
    model = (path.parent / 'Sources' / 'Axiom' / 'Model.swift').read_text()
    strips = re.findall(r'[(]([0-6]),([0-6]),(north|south|east|west),([1-7])[)]', model)
    assert len(strips) == 36
    answers = (path / 'physics.txt').read_text().splitlines()
    assert len(answers) == 8
    for i, answer in enumerate(answers):
        arena = Arena(rows[7*i:7*i+7], i >= 4, strips[i if i < 4 else i+4])
        if i == 3:
            # One wall dissipates just enough energy to keep the cube
            # on the last floor tile. Removing it sends the cube over.
            _, cubes, _, _ = arena.start
            brace = (8, cubes, False, frozenset())
            stopped = arena.advance(brace, MOVES['R'])
            assert stopped and 13 in stopped[1] and stopped[3] == {10}
            cleared = (8, cubes, False, frozenset({10}))
            assert arena.advance(cleared, MOVES['R']) is None
        assert answer == arena.solve(), (i+1, answer, arena.solve())
        assert not arena.solve(switch=False), f'{i+1} can skip the law'
        if i != 4:
            assert not arena.solve(switch=False, altered=True), f'{i+1} can skip normal physics'
        print(f'{i+1}: {len(answer)} steps  {answer}')


if __name__ == '__main__':
    verify()
