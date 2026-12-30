# His games: time between two points of a slide, which is the time of one frame. python espace/developpeur/sondes/images120/durees.py
import json,collections,statistics as st
P=[json.loads(l) for l in open('/avis/parties.jsonl')]
T=[json.loads(l) for l in open('/avis/traces.jsonl')]
size={p['session']:p['largeur'] for p in P if p['kind']=='pret' and 'largeur' in p}
G=collections.defaultdict(list);Po=collections.defaultdict(list);V={}
for t in T:
    V[t['session']]=t['version']
    g=t.get('gestes') or []
    for i in range(0,len(g)-6,7): G[t['session']].append((g[i],g[i+1],g[i+2],g[i+5],g[i+6]))
    p=t.get('poses') or []
    for i in range(0,len(p)-10,11): Po[t['session']].append(p[i])
games=collections.defaultdict(list)
for p in P:
    if p['kind'] in('debut','reussite','quitte','abandon'): games[p['session']].append((p['t'],p['kind']))
def ingame(s,t):
    k=None
    for a,b in games[s]:
        if a<=t:k=b
    return k=='debut'
H=collections.defaultdict(collections.Counter)
early=collections.defaultdict(collections.Counter)
runs=collections.defaultdict(list)
for s,ev in G.items():
    if V[s]<9 or s not in size: continue
    dev='pliant' if size[s]>800 else 'habituel'
    t0=None;last=None;n=0
    for t,k,f,dx,dy in ev:
        if k==1: t0=t;last=t;n=0
        elif k==0 and t0 is not None:
            if t>last:
                dt=round((t-last)*1000)
                if ingame(s,t):
                    H[dev,V[s]][dt]+=1
                    b=int((t-t0)*1000)//50
                    early[dev,min(b,8)][dt]+=1
                last=t
        elif k==2: t0=None
def cl(c):
    n=sum(c.values());f=lambda a,b:sum(v for k,v in c.items() if a<=k<=b)/n*100
    return n,'<=11ms %3.0f%% | 12-14 %3.0f%% | 15-19 %3.0f%% | 20-29 %3.0f%% | 30+ %3.0f%%'%(f(0,11),f(12,14),f(15,19),f(20,29),f(30,9999))
print('ecart entre deux points d un glisse, en jeu')
for k in sorted(H): print(k,*cl(H[k]))
print('selon le temps depuis la pose du doigt (tranches de 50 ms)')
for k in sorted(early): print(k,*cl(early[k]))
