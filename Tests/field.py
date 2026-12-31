from collections import deque
dirs={'R':1,'L':-1,'D':1j,'U':-1j}
def solve(m,fall,switch=True):
 floor=set(m)-{p for p in m if m[p] in ' #X'}
 a,= [p for p in m if m[p]=='P']
 b= frozenset(p for p in m if m[p]=='B')
 c= frozenset(p for p in m if m[p]=='+')
 t= {p for p in m if m[p]=='T'}
 e,= [p for p in m if m[p]=='E']
 q=deque([(a,b,c,False,'')]);seen=set()
 while q:
  a,b,c,on,path=q.popleft()
  key=(a,b,c,on)
  if key in seen:continue
  assert len(seen) <= 500000
  seen.add(key)
  if a==e and not c and t==b:return path
  for s,d in dirs.items():
   p=a+d*(2 if on and not fall else 1)
   if p not in floor:continue
   v=b
   if p in b:
    if p+d in b or p+d not in floor:continue
    v=b-{p}|{p+d}
   if on and fall:
    for x in sorted(v,key=lambda x:-x.real):
     if x+1 in floor and x+1!=p and x+1 not in v:v=v-{x}|{x+1}
   q.append((p,v,c-{p},on,path+s))
  if switch:q.append((a,b,c,not on,path+'!'))
 return ''

if __name__ == '__main__':
 import re
 from pathlib import Path
 root = Path(__file__).resolve().parents[1]
 source = (root / 'Sources' / 'Axiom' / 'Field.swift').read_text()
 rooms = [re.findall(r'"([^"]+)"',rows) for rows in re.findall(r'map:\s*\[([^\]]+)\]',source)]
 answers = (root / 'Tests' / 'field.txt').read_text().splitlines()
 assert len(answers)==len(rooms)==8
 for i, rows in enumerate(rooms):
  assert len(rows)==7 and all(len(row)==7 for row in rows)
  m={x+1j*y:c for y,row in enumerate(rows) for x,c in enumerate(row)}
  assert solve(m,i<4)==answers[i]
  assert not solve(m,i<4,False)
  print(i+9,answers[i])
