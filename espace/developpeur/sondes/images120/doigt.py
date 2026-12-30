# His games: frames per second in the last second of each « images » line, against the share of that second with a finger down. python espace/developpeur/sondes/images120/doigt.py
import json,collections,sys
P=[json.loads(l) for l in open('/avis/parties.jsonl')]
T=[json.loads(l) for l in open('/avis/traces.jsonl')]
big={p['session'] for p in P if p['kind']=='pret' and p.get('largeur',0)>800}
# events: t,phase(1 down,0 move,2 up),finger,x,y,dx,dy
G=collections.defaultdict(list)
for t in T:
    g=t.get('gestes') or []
    for i in range(0,len(g)-6,7): G[t['session']].append((g[i],g[i+1],g[i+2]))
rows=[]
for s in big:
    ev=sorted(G[s]); 
    spans=[];down={}
    for t,k,f in ev:
        if k==1: down[f]=t
        elif k==2 and f in down: spans.append((down.pop(f),t))
    for p in P:
        if p['session']!=s or p['kind']!='images' or 'x' in p: continue
        for W in (1,):
            a,b=p['t']-W,p['t']
        def frac(a,b,tail=0):
            pts=[];
            for x,y in spans:
                x,y=max(x,a),min(y+tail,b)
                if y>x: pts.append((x,y))
            pts.sort();tot=0;e=a
            for x,y in pts:
                x=max(x,e)
                if y>x: tot+=y-x;e=y
            return tot/(b-a)
        rows.append((p['version'],s[:5],p['t'],p['par_seconde'],frac(p['t']-10,p['t']),frac(p['t']-1,p['t']),frac(p['t']-10,p['t'],.0)))
print('pliant, v14 et après : part du doigt posé, relevés, images par seconde en moyenne, la plus haute')
for a, b in ((-1, 0), (0, .2), (.2, .4), (.4, .5), (.5, .6), (.6, 2)):
    v = [r[3] for r in rows if r[0] >= 14 and a < r[5] <= b]
    print(f'{max(a, 0):.0%} à {min(b, 1):.0%}', len(v), round(sum(v) / len(v), 1), max(v))
