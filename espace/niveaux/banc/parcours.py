"""The draft course, in metres: x to the right, z negative ahead of the start, h the top of the floor.
python espace/niveaux/banc/parcours.py FOLDER  writes essai.json (floors, walls, relays), sur.json and court.json (the ways of the robot), pilote_*.json (the same with speeds, for pilote.gd)."""
import json, math, sys

pieces, passages = [], []


def rise(h, deg):
    return round(h / math.tan(math.radians(deg)), 2)


def floor(name, a, b, w, mat="herbe", t=1.0):
    pieces.append(dict(kind="sol", name=name, mat=mat, a=a, b=b, w=w, t=t if a[1] == b[1] else 0.4))


def wall(ax, az, bx, bz, h=0.0, hb=None, mat="granit", high=0.8, thick=0.6):
    """Its foot is 0.6 under the floor, its top 0.8 over it. The line given is the edge of the floor."""
    hb = h if hb is None else hb
    pieces.append(dict(kind="mur", name="mur", mat=mat, a=[ax, h + high, az], b=[bx, hb + high, bz], w=thick, t=high + 0.6))


# 1 push, 2 turn: between walls
E = 0.3  # half a wall: walls stand outside the floor
floor("depart", [0, 0, 16], [0, 0, -20], 10)
floor("virages", [-5, 0, -25], [29, 0, -25], 10)
wall(-5 - E, 16.6, -5 - E, -30.6); wall(5 + E, 16.6, 5 + E, -20); wall(-5, 16 + E, 5, 16 + E)
wall(-5, -30 - E, 19, -30 - E); wall(5, -20 + E, 29, -20 + E)
# 3 run-up and slope
L1, L2, L3 = 24, 9.5, -5
Z = -57; R = rise(2, 10)
floor("elan", [L1, 0, -30], [L1, 0, Z], 10)
floor("montee", [L1, 0, Z], [L1, 2, Z - R], 10, "bois")
floor("belvedere", [L1, 2, Z - R], [L1, 2, Z - R - 10], 10)
D = round(Z - R - 10, 2)
# 4 brake, bounce, 5 come back
floor("descente", [L1, 2, D], [L1, 0, D - R], 10, "bois")
P = round(D - R, 2); N = P - 17
floor("poche", [(5 + 29) / 2, 0, P], [(5 + 29) / 2, 0, N], 24)
for x, end in ((19 - E, -30.6), (29 + E, -19.4)):
    wall(x, end, x, Z); wall(x, Z, x, Z - R, 0, 2); wall(x, Z - R, x, D, 2); wall(x, D, x, P, 2, 0)
wall(29 + E, P, 29 + E, N); wall(5 - E, P, 5 - E, N); wall(5 - 2 * E, N - 0.5, 29 + 2 * E, N - 0.5, high=1.6, thick=1.0)
wall(14, P + E, 19, P + E)
# 6 safe jump, 7 safe narrow place (heading back to the player)
J = P + 14; K1 = rise(1, 10); K = round(J + K1, 2)
floor("retour", [L2, 0, P], [L2, 0, K], 9)
floor("tremplin", [L2, 0, J], [L2, 1, K], 9, "bois")
U = -57
floor("reception", [L2, 0, K], [L2, 0, U], 9)
for x in (5 - E, 14 + E):
    wall(x, P, x, J); wall(x, J, x, K, 0, 1); wall(x, K, x, U)
for x in (5 + 2.75 / 2, 14 - 2.75 / 2):
    pieces.append(dict(kind="mur", name="porte", mat="quartz", a=[x, 0.8, U - 7], b=[x, 0.8, U], w=2.75, t=1.0))
# 8 brake and come back beside the void
floor("virage du vide", [2.5, 0, U], [2.5, 0, U + 12], 23)
# 9 plank, 10 gap
floor("quai", [L3, 0, U], [L3, 0, -68], 8)
floor("entree", [L3, 0, -68], [L3, 0, -72], 5.5)
floor("planche", [L3, 0, -72], [L3, 0, -84], 3, "bois")
floor("apres", [L3, 0, -84], [L3, 0, round(-97 - K1, 2)], 8)
floor("petit tremplin", [L3, 0, -97], [L3, 1, round(-97 - K1, 2)], 8, "bois")
G = round(-97 - K1 - 2.5, 2)
# 11 the crossing: the long way round, or straight over the void
C = -126
floor("carrefour", [L3, 0, G], [L3, 0, C + 9], 10)
floor("detour ouest", [0, 0, C + 4.5], [-34, 0, C + 4.5], 9)
KR = rise(1.5, 20); GAP = 6.0
floor("tremplin jaune", [L3, 0, C], [L3, 1.5, C - KR], 5, "plastique")
Q = round(C - KR - GAP, 2)
floor("detour nord", [-29.5, 0, C], [-29.5, 0, Q - 6], 9)
floor("detour est", [-34, 0, Q - 10.5], [0, 0, Q - 10.5], 9)
floor("retrouvailles", [L3, 0, Q], [L3, 0, Q - 6], 10)
wall(-34 - E, C + 9, -34 - E, Q - 15); wall(-34 - 2 * E, C + 9 + E, -10, C + 9 + E); wall(-34 - 2 * E, Q - 15 - E, -9, Q - 15 - E)
wall(-25, C - E, -7.5, C - E); wall(-2.5, C - E, 2 * E, C - E); wall(E, Q - 6, E, Q - 15)
wall(E, C + 14, E, C); wall(-25 + E, C - 2 * E, -25 + E, Q - 6); wall(-25, Q - 6 + E, -10, Q - 6 + E)
# 12 climb, 13 look, 14 dive and fly, 15 arrival
A = Q - 15; TOP = 5; H = rise(TOP, 12)
floor("grande montee", [L3, 0, A], [L3, TOP, A - H], 8, "bois")
T = round(A - H, 2)
floor("sommet", [L3, TOP, T], [L3, TOP, T - 9], 10)
V = round(T - 9, 2); W = round(V - rise(3, 12), 2); X = W - 6; KF = rise(1, 10); Y = round(X - KF, 2)
floor("plongeon", [L3, TOP, V], [L3, 2, W], 8, "bois")
floor("elan final", [L3, 2, W], [L3, 2, X], 8)
floor("grand tremplin", [L3, 2, X], [L3, 3, Y], 8, "bois")
F = round(Y - 4.5, 2)
floor("arrivee", [L3, 0, F], [L3, 0, F - 32], 16)
FINISH = round(F - 16, 2)
for x in (L3 - 8 - E, L3 + 8 + E):
    wall(x, F, x, F - 32)
wall(L3 - 8, F - 32 - E, L3 + 8, F - 32 - E, high=1.6)
for x in (L3 - 4 - E, L3 + 4 + E):
    wall(x, A, x, T, 0, TOP)
    wall(x, V, x, W, TOP, 2); wall(x, W, x, X, 2); wall(x, X, x, Y, 2, 3)

relays = [[24, 0, -40, 0, 6], [9.5, 0, -61, 180, 5], [-5, 0, -62, 0, 5], [-5, 0, -112, 0, 6], [-5, 0, A + 4, 0, 6], [-5, TOP, T - 4, 0, 6]]
start = [0, 0, 10, 0]
# x, z, and the speed wanted on the way there (m/s): the pilot brakes for it. FAST: as fast as the gestures give.
FAST = 16
before = [[0, 10, 0], [0, -18, FAST], [3, -25, 7], [18, -25, FAST], [24, -31, 7], [24, D, FAST], [24, P - 3, 9], [21, N + 7, 7], [12, N + 6, 7], [9.5, P, 7],
    [9.5, U - 2, FAST], [9.5, U + 3, 8], [5, U + 6, 6], [-2, U + 6, 6], [-5, U + 1, 6], [-5, -71, 7], [-5, -85, 8], [-5, G - 2, FAST]]
round_way = [[-5, C + 9, 8], [-9, C + 4.5, 7], [-25, C + 4.5, FAST], [-29.5, C, 7], [-29.5, Q - 6, 9], [-26, Q - 10.5, 7], [-9, Q - 10.5, FAST]]
short_way = [[-5, Q - 3, FAST]]
after = [[-5, A - 1, 8], [-5, V, FAST], [-5, F - 4, FAST], [-5, FINISH, FAST]]


def height(x, z):
    """Top of the highest floor there; between two floors, over a gap, the last one seen on the way."""
    found = []
    for p in pieces:
        (ax, ah, az), (bx, bh, bz), w = p["a"], p["b"], p["w"]
        long = math.hypot(bx - ax, bz - az)
        along = ((x - ax) * (bx - ax) + (z - az) * (bz - az)) / long
        if p["kind"] == "sol" and -0.01 <= along <= long + 0.01 and abs((x - ax) * (bz - az) - (z - az) * (bx - ax)) / long <= w / 2:
            found.append(ah + (bh - ah) * along / long)
    return max(found, default=0.0)


def with_height(way):
    """A point every 4 m, so that slopes are followed."""
    points = []
    for (ax, az, *_), (bx, bz, *_) in zip(way, way[1:]):
        n = max(1, round(math.hypot(bx - ax, bz - az) / 4))
        points += [[ax + (bx - ax) * i / n, az + (bz - az) * i / n] for i in range(n)]
    return [[round(x, 2), round(height(x, z) + 0.5, 2), round(z, 2)] for x, z in points + [way[-1][:2]]]


if __name__ == "__main__":
    out = sys.argv[1]
    json.dump(dict(start=start, relays=relays, finish=[L3, 0, FINISH], pieces=pieces), open(f"{out}/essai.json", "w"))
    for name, way in (("sur", before + round_way + after), ("court", before + short_way + after)):
        json.dump(with_height(way), open(f"{out}/{name}.json", "w"))
        json.dump(way, open(f"{out}/pilote_{name}.json", "w"))
        print(name, "%.0f m" % sum(math.dist(a[:2], b[:2]) for a, b in zip(way, way[1:])))
    # name : x : foot : height of the foot : landing : lip, for franchir.gd and pilote.gd
    jumps = [("petit", L3, -97, 0, G, round(-97 - K1, 2)), ("jaune", L3, C, 0, Q, round(C - KR, 2)), ("final", L3, X, 2, F, Y)]
    open(f"{out}/sauts.txt", "w").write(",".join(":".join(map(str, j)) for j in jumps))
    print(dict(D=D, P=P, N=N, J=J, K=K, G=G, C=C, Q=Q, A=A, T=T, V=V, W=W, X=X, Y=Y, F=F, FINISH=FINISH))
