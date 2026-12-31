from collections import deque
from pathlib import Path
import re
dirs={'R':1,'L':-1,'D':1j,'U':-1j}

def solve(rows, logic, switch=True):
    m={x+1j*y:c for y,row in enumerate(rows) for x,c in enumerate(row)}
    floor={p for p in m if m[p] not in ' #X'}
    def find(c):
        return frozenset(p for p in m if m[p]==c)
    goal,=find('E')
    start,=find('P')
    pads=find('T')
    red=find('N')
    def lit(p,b,on):
        if logic:
            return (p in b) != on
        return any(abs((p-x).real)<=1 and abs((p-x).imag)<=1 and (on or abs(p-x)<=1) for x in b)
    q=deque([(start,find('B'),False,'')])
    seen=set()
    while q:
        a,b,on,path=q.popleft()
        key=(a,b,on)
        if key in seen:continue
        seen.add(key)
        if a==goal and all(lit(p,b,on) for p in pads) and not any(lit(p,b,on) for p in red):return path
        for s,d in dirs.items():
            p=a+d
            if p not in floor:continue
            v=b
            if p in b:
                if p+d in b or p+d not in floor:continue
                v=b-{p}|{p+d}
            q.append((p,v,on,path+s))
        if switch:q.append((a,b,not on,path+'!'))
    return ''

if __name__=='__main__':
    root=Path(__file__).resolve().parents[1]
    source=(root/'Sources'/'Axiom'/'Logic.swift').read_text()
    rooms=[re.findall(r'"([^"]+)"',rows) for rows in re.findall(r'map:\s*\[([^\]]+)\]',source)]
    answers=(root/'Tests'/'logic.txt').read_text().splitlines()
    assert len(answers)==len(rooms)==8
    for i, rows in enumerate(rooms):
        assert len(rows)==7 and all(len(row)==7 for row in rows)
        assert solve(rows,i>=4)==answers[i]
        assert not solve(rows,i>=4,False)
        print(i+25,answers[i])
