"""A reproducible safe guessing test for all 36 rooms. No goal heuristic.
Each trial chooses uniformly between successful steps and changing the law,
avoiding an immediate return to the previous state where possible.
"""
import random
import re
from functools import lru_cache
from pathlib import Path
from statistics import median
import physics, field, geometry, logic

ROOT = Path(__file__).resolve().parents[1]
def source(name):
    return (ROOT / 'Sources/Axiom' / (name+'.swift')).read_text()

def game(i, rows):
    if i < 4:
        strips = re.findall(r'[(]([0-6]),([0-6]),(north|south|east|west),([1-7])[)]',source("Model"))
        arena = physics.Arena(rows, strips[i])
        def choices(state):
            p, cargo, on, rubble = state
            return dict({k:n for k,d in physics.MOVES.items() if (n:=arena.advance(state,d))},
                        **{'!':(p,cargo,not on,rubble)})
        return arena.start, choices, lambda s:s[0]==arena.goal and arena.pads<=s[1]
    if i < 8:
        board = {x+y*1j:c for y,row in enumerate(rows) for x,c in enumerate(row)}
        def tier(p):
            x,y = p.real,p.imag
            return [0 if y<4 else 1+int(x>=5),0 if y<3 else 1+int(x>=5),0 if y<4 else 1+int(x>=5),
                    int(x>=3) if y<3 else 2+int(x>=5)][i-4]
        def choices(state):
            p,on,chips = state
            moves = {'!':(p,not on,chips)}
            for key,d in field.MOVES.items():
                gap = board.get(p+d,' ')==' '
                if gap and any(tier(c)==tier(p) for c in chips):
                    continue
                q = p+d*((3 if on else 2) if gap else 1)
                if board.get(q,' ') not in ' #' and tier(q)==tier(p)+gap:
                    moves[key] = (q,on,chips-{q})
            return moves
        start, = (p for p,v in board.items() if v=='P')
        return (start,False,frozenset(p for p,v in board.items() if v=='+')), choices, lambda s:board[s[0]]=='E' and not s[2]
    if i < 16:
        start,goal,edges = field.graph(rows,i<12)
    elif i < 28:
        law = geometry.LAWS[max(0,(i-18)//2)]
        edges = geometry.graph(rows,law)
        locate = lambda c:next((x,y) for y,row in enumerate(rows) for x,v in enumerate(row) if v==c)
        start,goal = (locate('P'),False),locate('E')
    else:
        room = logic.Experiment(rows,i>=32)
        return room.initial(), lambda s:dict(room.successors(s)), room.won
    return start,edges.__getitem__,lambda s:s[0]==goal

def audit(i, rows, route, rng):
    start,choices,won = game(i,rows)
    t = start
    for k in route:
        t = choices(t)[k]
    assert won(t)
    @lru_cache(None)
    def options(prev, state):
        moves = choices(state)
        safe = [moves[k] for k in 'RLUD!' if k in moves]
        return [s for s in safe if s!=prev] or safe
    hits = 0
    for _ in range(2000):
        prev,state = None,start
        for turn in range(40):
            prev,state = state,rng.choice(options(prev,state))
            if won(state):
                hits += 1
                break
    return hits / 2000

if __name__=='__main__':
    rng = random.Random(92103)
    results = []
    for name in ('Physics','Cliffs','Field','Geometry','Logic'):
        rows = re.findall(r'"([ .#%PBET*X+ACDO]{7})"',source(name))
        routes = (ROOT / 'Tests' / (name.lower()+'.txt')).read_text().splitlines()
        assert len(rows)==7*len(routes)
        for j,route in enumerate(routes):
            rate = audit(len(results),rows[j*7:j*7+7],route,rng)
            results.append(rate)
            print(f'{len(results):2}   {rate:6.1%}   {len(route)} actions')
    assert len(results)==36
    print('At least 50%',sum(r>=0.5 for r in results),'median',median(results))
