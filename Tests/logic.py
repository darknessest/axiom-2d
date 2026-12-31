"""Independent shortest paths and exploration checks for Afterimage and Orbit."""
from collections import deque
from functools import lru_cache
from pathlib import Path
from random import Random
import re

MOVES = dict(U=-1j, D=1j, L=-1, R=1)


class Experiment:
    def __init__(self, rows, orbit):
        assert len(rows) == 7 and all(len(row) == 7 for row in rows)
        board = {x + y*1j: v for y,row in enumerate(rows) for x,v in enumerate(row)}
        self.floor = {p for p,v in board.items() if v in '.PE+'}
        self.start, = [p for p,v in board.items() if v=='P']
        self.exit, = [p for p,v in board.items() if v=='E']
        self.sample = next((p for p,v in board.items() if v=='+'), None)
        assert not orbit or board[3+3j]=='O'
        self.orbit = orbit

    def initial(self, active=False):
        return self.start, 0, active, self.sample is None

    def won(self, state):
        return state[0]==self.exit and state[3]

    def successors(self, state, variant=None):
        p, memory, on, sampled = state
        for key,d in MOVES.items():
            q = p+d
            if on:
                if self.orbit:
                    if variant=='solid' and q not in self.floor:
                        continue
                    q = 6-q.imag + q.real*1j
                else:
                    if variant=='straight' and memory and d!=memory:
                        continue
                    if variant=='bend' and memory and d==memory:
                        continue
                    q += memory
            if q!=p and q in self.floor:
                yield key, (q, 0 if self.orbit else d, on, sampled or q==self.sample)
        yield '!', (p, memory, not on, sampled)

    def solve(self, fixed=None, variant=None):
        start = self.initial(bool(fixed))
        queue = deque([(start,'')])
        seen = {start}
        while queue:
            state, path = queue.popleft()
            if self.won(state):
                return path
            for key, nxt in self.successors(state, variant):
                if nxt not in seen and (key!='!' or fixed is None):
                    seen.add(nxt)
                    queue.append((nxt, path+key))

    def min_switches(self):
        start = self.initial()
        queue = deque([(start,0)])
        seen = set()
        while queue:
            state, count = queue.popleft()
            if state in seen:
                continue
            seen.add(state)
            if self.won(state):
                return count
            for key, nxt in self.successors(state):
                if key=='!':
                    queue.append((nxt,count+1))
                else:
                    queue.appendleft((nxt,count))

    def random_rate(self, seed, trials=2000):
        """Uniform safe directions and toggle. Exclude instant undo if possible."""
        @lru_cache(None)
        def choices(state):
            return [nxt for _,nxt in self.successors(state)]
        rng = Random(seed)
        clears = 0
        for _ in range(trials):
            prev, state = None, self.initial()
            for _ in range(40):
                moves = choices(state)
                if len(moves)>1 and prev in moves:
                    moves = [n for n in moves if n!=prev]
                prev, state = state, rng.choice(moves)
                if self.won(state):
                    clears += 1
                    break
        return clears/trials

    def check_recovery(self):
        # A player who has made a safe move can always finish, even if they
        # arrive on the wrong island or remember the wrong direction.
        initial = self.initial()
        queue = deque([initial])
        reachable = {initial}
        parents = {}
        while queue:
            t = queue.popleft()
            if self.won(t):
                continue
            for _, nxt in self.successors(t):
                parents.setdefault(nxt,set()).add(t)
                if nxt not in reachable:
                    queue.append(nxt)
                    reachable.add(nxt)
        assert self.floor == {state[0] for state in reachable}
        recoverable = {t for t in reachable if self.won(t)}
        queue = deque(recoverable)
        while queue:
            t = queue.popleft()
            for parent in parents.get(t,()):
                if parent not in recoverable:
                    queue.append(parent)
                    recoverable.add(parent)
        assert reachable == recoverable


if __name__ == '__main__':
    root = Path(__file__).resolve().parents[1]
    src = (root/'Sources/Axiom/Logic.swift').read_text()
    boards = [re.findall(r'"([^"]+)"',rows) for rows in re.findall(r'map:\s*\[([^\]]+)\]',src)]
    answers = (root/'Tests/logic.txt').read_text().splitlines()
    assert len(boards)==len(answers)==8
    for i, rows in enumerate(boards):
        game = Experiment(rows,i>=4)
        number = i+29
        path = game.solve()
        assert path and path==answers[i], (number,path)
        assert game.solve(True) is None and game.solve(False) is None
        changes = game.min_switches()
        assert changes >= (7 if i in (3,7) else 2)
        game.check_recovery()
        # Verify the key lesson of each layout by withholding that action.
        if i in (0,2,3):
            assert game.solve(variant='bend') is None  # need a straight echo
        if i in (1,2,3):
            assert game.solve(variant='straight') is None  # need a diagonal echo
        if i==4:
            assert game.solve(variant='solid')  # can begin with visible aiming tiles
        if i>4:
            assert game.solve(variant='solid') is None  # must aim into the void
        rate = game.random_rate(92103+number)
        assert rate < 0.25
        print(f'{number}: {path}, minimum switches {changes}, random clears {rate:.1%}')
