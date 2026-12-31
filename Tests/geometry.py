"""Solve the twelve geometry rooms and audit guesses against safe moves."""
from collections import defaultdict, deque
from pathlib import Path
import re

MOVES = dict(U=(0, -1), D=(0, 1), L=(-1, 0), R=(1, 0))
LAWS = ("Double spacing", "Edge loop", "Twisted loop", "Side mirror", "Cross mirror")


def next_tile(cell, delta, law, active):
    """Use coordinates parallel and perpendicular to the attempted step."""
    horizontal = delta[0] != 0
    along, across = cell if horizontal else reversed(cell)
    distance = 2 if active and law == "Double spacing" else 1
    along += distance * sum(delta)
    if law in ("Edge loop", "Twisted loop"):
        if horizontal == active and along not in range(7):
            along %= 7
            if law == "Twisted loop":
                across = 6 - across
    elif active and (law == "Cross mirror" or (law == "Side mirror" and horizontal)):
        across = 6 - across
    return (along, across) if horizontal else (across, along)


def graph(rows, law):
    tiles = {(x, y) for y, row in enumerate(rows) for x, v in enumerate(row) if v in ".PE"}
    edges = {}
    for p in tiles:
        for active in (False, True):
            choices = {}
            for key, direction in MOVES.items():
                target = next_tile(p, direction, law, active)
                if target in tiles:
                    choices[key] = (target, active)
            choices["!"] = (p, not active)
            edges[p, active] = choices
    return edges


def solve(edges, start, exit_tile, fixed=None):
    state = (start, bool(fixed))
    seen = {state}
    queue = deque([(state, "")])
    while queue:
        state, path = queue.popleft()
        if state[0] == exit_tile:
            return path
        for key, target in edges[state].items():
            if fixed is not None and key == "!":
                continue
            if target not in seen:
                seen.add(target)
                queue.append((target, path + key))
    return None


def guess_rate(edges, start, exit_tile, turns=40):
    """Propagate probability mass, stopping each walk on its first win.

    Each action is chosen uniformly among safe steps and the switch.
    Ignore the immediate reversal of a move when another choice exists.
    """
    live = {(None, (start, False)): 1.0}
    for _ in range(turns):
        future = defaultdict(float)
        for (prev, here), weight in live.items():
            choices = list(edges[here].values())
            if prev in choices and len(choices) > 1:
                choices.remove(prev)
            for target in choices:
                if target[0] != exit_tile:
                    future[here, target] += weight / len(choices)
        live = future
    return 1.0 - sum(live.values())


def verify(rows, law, expected):
    assert len(rows) == 7 and all(len(row) == 7 for row in rows)
    assert set("".join(rows)) <= set(".X PE")
    def position(symbol):
        (p,) = [(x, y) for y, row in enumerate(rows) for x, c in enumerate(row) if c == symbol]
        return p
    start, goal = position("P"), position("E")
    edges = graph(rows, law)
    path = solve(edges, start, goal)
    assert path is not None and path == expected, (path, expected)
    for fixed in (True, False):
        assert solve(edges, start, goal, fixed) is None
    # Even delaying the first switch cannot make it a set-and-forget rule.
    for cell, active in edges:
        if not active and solve(edges, start, cell, False) is not None:
            assert solve(edges, cell, goal, True) is None
    if law in ("Twisted loop", "Cross mirror"):
        simpler = LAWS[LAWS.index(law) - 1]
        assert solve(graph(rows, simpler), start, goal) is None
    probability = guess_rate(edges, start, goal)
    assert probability < 0.15, probability
    return probability


if __name__ == "__main__":
    root = Path(__file__).resolve().parents[1]
    source = (root / "Sources/Axiom/Geometry.swift").read_text()
    rooms = [re.findall(r'"([^"]+)"', block) for block in re.findall(r'map:\s*\[([^\]]+)\]', source)]
    answers = (root / "Tests/geometry.txt").read_text().splitlines()
    laws = re.findall(r'law:\s*"([^"]+)"', source)
    assert len(answers) == len(rooms) == len(laws) == 12
    assert laws == [LAWS[0]] * 4 + [name for name in LAWS[1:] for _ in range(2)]
    for i, (rows, law, solution) in enumerate(zip(rooms, laws, answers), 17):
        rate = verify(rows, law, solution)
        print(f"Chamber {i}: {solution} ({len(solution)} actions, {rate:.1%} safe guesses)")
