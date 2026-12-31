"""Find shortest safe routes, allowing only landings on the next ledge."""
from pathlib import Path
from collections import deque
import re
root=Path(__file__).resolve().parents[1]
src=(root/'Sources/Axiom/Cliffs.swift').read_text()
lines=re.findall(r'"([ #+.PE]{7})"',src)
assert len(lines)==28
def solve(i,allow=True,on=False):
    board={(x,y):v for y,row in enumerate(lines[i*7:i*7+7]) for x,v in enumerate(row)}
    def z(x,y):
        return [0 if y<4 else 1+int(x>=5),0 if y<3 else 1+int(x>=5),0 if y<4 else 1+int(x>=5),
                int(x>=3) if y<3 else 2+int(x>=5)][i]
    find=lambda s:frozenset(p for p,v in board.items() if v==s)
    q=deque([(next(iter(find('P'))),find('+'),on,'')])
    seen=set()
    while q:
        p,chips,on,seq=q.popleft()
        if not chips and board[p]=='E':return seq
        if (p,chips,on) in seen:continue
        seen.add((p,chips,on))
        if allow:q.append((p,chips,not on,seq+'!'))
        for step,(dx,dy) in zip('LRUD',[(-1,0),(1,0),(0,-1),(0,1)]):
            dst=lambda n:(p[0]+dx*n,p[1]+dy*n)
            gap=board.get(dst(1),' ')==' '
            if gap and any(z(*chip)==z(*p) for chip in chips):continue
            out=dst((3 if on else 2) if gap else 1)
            if board.get(out,' ') not in ' #' and z(*out)==z(*p)+gap:
                q.append((out,chips-{out},on,seq+step))
solutions=[solve(i) for i in range(4)]
assert all(solutions) and not any(solve(i,False) for i in range(4))
assert not any(solve(i,False,True) for i in range(4))
print(solutions)
assert solutions==(root/'Tests/cliffs.txt').read_text().splitlines()
