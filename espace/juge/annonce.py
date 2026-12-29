# Time between the place where a hole is first seen and its edge, from the traces of the robot. Run by annonce.sh
import json,sys,statistics as st
S=sys.argv[1]+"/"
def med(v): return f"{min(v):.1f}/{st.median(v):.1f}/{max(v):.1f} (n={len(v)})" if v else "-"
for j in ("debutant","habitue"):
  for p in ("principal","raccourci"):
    ev=[json.loads(l) for l in open(S+f"{j}_{p}.jsonl")]
    roads={r["nom"]:r["points"] for r in next(e for e in ev if e.get("quoi_arrive")=="niveau")["chemins"]}
    def at(road,m):
        P=roads[road]
        for a,b in zip(P,P[1:]):
            if a["metre"]<=m<=b["metre"]:
                k=(m-a["metre"])/max(1e-6,b["metre"]-a["metre"]); 
                return (a["x"]+k*(b["x"]-a["x"]),a["z"]+k*(b["z"]-a["z"]))
    def crossings(pos,road,m):
        c=at(road,m); d0=at(road,m-0.5); d=(c[0]-d0[0],c[1]-d0[1]); n=(d[0]**2+d[1]**2)**.5; d=(d[0]/n,d[1]/n)
        out=[]
        for a,b in zip(pos,pos[1:]):
            if b[0]-a[0]>0.25: continue
            f=lambda q:((q[1]-c[0])*d[0]+(q[3]-c[1])*d[1], abs((q[1]-c[0])*-d[1]+(q[3]-c[1])*d[0]))
            (sa,la),(sb,lb)=f(a),f(b)
            if sa<0<=sb and la<6 and sb-sa<3: out.append((a[0]+(b[0]-a[0])*(-sa)/(sb-sa),(sb-sa)/(b[0]-a[0])))
        return out
    runs=[]
    for e in ev:
        if e.get("kind")=="trace":
            q=e["poses"]; runs.append([q[i:i+11] for i in range(0,len(q),11)])
    print("==",j,p,len(runs))
    def span(road,m1,m2,lim):
        r=[];v=[]
        for pos in runs:
            A=crossings(pos,road,m1)
            for t,s in crossings(pos,road,m2):
                c=[t-x[0] for x in A if 0<t-x[0]<lim]
                if c: r.append(min(c)); v.append(s)
        return med(r),"vitesse au 2e point",med(v)
    print("petit trou, 252 -> 253,6",span("principal",252,253.6,5))
    print("grand trou, 396 -> 415,4",span("principal",396,415.4,15))
    print("grand trou, 406 -> 415,4",span("principal",406,415.4,15))
    print("planche 223 -> 231",span("principal",223,231,15))
    print("detour choix 263 -> relais montee 353",span("principal",263,353,60))
    if p=="raccourci":
        print("jaune, mer sur les cotes 8 -> 25,1",span("raccourci",8,25.1,8)); print("jaune, bande de vide 16 -> 25,1",span("raccourci",16,25.1,8)); print("jaune 0 -> fin",span("raccourci",1,56,60))
    print("demi-tour 124 -> 152",span("principal",124,152,30))
    print("0 -> 182",span("principal",7,182,90))
    if p=="principal":
        print("temps depuis le depart",{m:span("principal",7,m,170)[0] for m in (60,112,152,182,205,235,253,263,353,381,415,433)})
        for a,b,name in ((117,152,"demi-tour"),(182,205,"bord du vide")):  # a shock: more than 3 m/s of change between two poses (0.1 s)
            hits=0; n=0
            for pos in runs:
                A=[t for t,_ in crossings(pos,"principal",a)]; B=[t for t,_ in crossings(pos,"principal",b)]
                if not A or not B: continue
                seg=[q for q in pos if A[-1]<=q[0]<=B[-1]]; n+=1
                v=[((y[1]-x[1])/(y[0]-x[0]),(y[3]-x[3])/(y[0]-x[0])) for x,y in zip(seg,seg[1:]) if y[0]>x[0]]
                hits+=max((((d[0]-c[0])**2+(d[1]-c[1])**2)**.5 for c,d in zip(v,v[1:])),default=0)>3
            print(name,"chocs forts contre un mur",hits,"/",n)
