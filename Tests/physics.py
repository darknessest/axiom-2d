"""Find shortest solutions and verify mechanical dependencies of chapters 1–2."""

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
    def __init__(self, rows, linked):
        source = "".join(rows)
        assert len(rows) == 7 and all(len(row) == 7 for row in rows)
        self.linked = linked
        self.floor = {i for i, t in enumerate(source) if t not in '#X '}
        self.gaps = {i for i, t in enumerate(source) if t == ' '}
        self.pads = {i for i, t in enumerate(source) if t in 'T*'}
        self.goal = source.index('E')
        self.start = (source.index('P'), frozenset(i for i, t in enumerate(source) if t in 'B*'), False)
        assert len(self.start[1]) == len(self.pads)

    def advance(self, position, step):
        p, cubes, changed = position
        q = shift(p, step)
        if q not in self.floor:
            return
        if q not in cubes:
            return (q, cubes, changed)
        moving = cubes if changed and self.linked else {q}
        landings = {shift(c, step) for c in moving}
        others = cubes - moving
        if not (landings <= self.floor and landings.isdisjoint(others)):
            return
        if not self.linked and not changed:
            q = shift(p, -step)
            if q in self.gaps:
                q = shift(q, -step)
            if q not in self.floor or q in cubes:
                return
        if q not in landings:
            return (q, frozenset(others | landings), changed)

    def solve(self, switch=True, altered=False):
        start = self.start[:2] + (altered,)
        queue = deque([(start, '')])
        seen = {start}
        while queue:
            position, actions = queue.popleft()
            p, cubes, changed = position
            if p == self.goal and cubes == self.pads:
                return actions
            for key, step in MOVES.items():
                nxt = self.advance(position, step)
                if nxt and nxt not in seen:
                    seen.add(nxt)
                    queue.append((nxt, actions + key))
            if switch:
                nxt = (p, cubes, not changed)
                if nxt not in seen:
                    seen.add(nxt)
                    queue.append((nxt, actions + '!'))


def verify():
    path = Path(__file__).resolve().parent
    source = (path.parent / 'Sources' / 'Axiom' / 'Physics.swift').read_text()
    rows = re.findall(r'^        "([ .#PBET*X]{7})",', source, re.MULTILINE)
    assert len(rows) == 56
    answers = (path / 'physics.txt').read_text().splitlines()
    assert len(answers) == 8
    for i, answer in enumerate(answers):
        arena = Arena(rows[7*i:7*i+7], i >= 4)
        assert answer == arena.solve(), (i+1, answer, arena.solve())
        assert not arena.solve(switch=False), f'{i+1} can skip the law'
        if i not in (0, 4):
            assert not arena.solve(switch=False, altered=True), f'{i+1} can skip normal physics'
        print(f'{i+1}: {len(answer)} steps  {answer}')


if __name__ == '__main__':
    verify()
