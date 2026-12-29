"""python espace/niveaux/banc/vue_dessus.py FOLDER OUT.png : the top view, from essai.json and the pilot's ways. North (-z) is up; two halves side by side."""
import json, sys, math
from PIL import Image, ImageDraw, ImageFont
d = json.load(open(sys.argv[1] + "/essai.json"))
ways = {n: json.load(open(f"{sys.argv[1]}/pilote_{n}.json")) for n in ("sur", "court")}
S = 9; W, H = 1760, 1330
COL = dict(herbe=(126, 190, 92), bois=(190, 140, 90), granit=(95, 100, 110), quartz=(250, 250, 250), plastique=(250, 200, 50))
f = lambda n, b="": ImageFont.truetype(f"/usr/share/fonts/truetype/dejavu/DejaVuSans{b}.ttf", n)
im = Image.new("RGB", (W, H), (222, 236, 245))
LABELS = [  # half, x, z, text (anchor on the left of the text, in metres)
    (0, 7, 2, "1 POUSSER"), (0, 7, -14.5, "2 TOURNER"), (0, 31, -47, "3 ÉLAN\nmontée 10°"), (0, 31, -72, "belvédère, h 2"),
    (0, 31, -83, "4 FREINER\ndescente 10°"), (0, 31, -97, "REBONDIR\ndans la poche"), (0, 5.3, -88, "5 VERS\nSOI"), (0, 6.5, -74, "SAUT"),
    (0, -9, -44, "6 AU BORD DU VIDE"), (0, -26, -78, "7 ÉTROIT\nplanche 3 m"), (0, -26, -103, "SAUTER\ntrou 2,5 m"),
    (1, 2, -108, "8 LE CHOIX"), (1, 2, -131, "raccourci :\ntrou 6 m"), (1, -24, -132, "voie sûre\n8 s de plus"), (1, 2, -160, "9 grande montée\n12°, h 0 à 5"),
    (1, 2, -178, "sommet, h 5 : souffler,\nvoir l'arrivée"), (1, 2, -190, "10 plongeon 12°"), (1, 2, -205, "grand tremplin"), (1, 2, -211, "trou 4,5 m, 3 m plus bas"), (1, 5, -229, "ARRIVÉE"),
]
for half, (z_top, z_bottom, x0, px) in enumerate(((-113, 18, -30, 30), (-248, -103, -36, 930))):
    s = min(S, (H - 100) / (z_bottom - z_top))
    dr = ImageDraw.Draw(im)
    P = lambda x, z: (px + (x - x0) * s, 70 + (z - z_top) * s)
    inside = lambda z: z_top <= z <= z_bottom
    def quad(p):
        (ax, _, az), (bx, _, bz), w = p["a"], p["b"], p["w"] / 2
        n = math.hypot(bx - ax, bz - az); ox, oz = -(bz - az) / n * w, (bx - ax) / n * w
        return [P(*q) for q in ((ax + ox, az + oz), (bx + ox, bz + oz), (bx - ox, bz - oz), (ax - ox, az - oz))]
    for kind in ("sol", "mur"):
        for p in sorted(d["pieces"], key=lambda p: max(p["a"][1], p["b"][1])):
            zs = [p["a"][2], p["b"][2]]
            if p["kind"] == kind and min(zs) >= z_top and max(zs) <= z_bottom + 1 and (half == 0 or p["a"][0] < 4):
                dr.polygon(quad(p), fill=COL[p["mat"]], outline=(70, 90, 70) if kind == "sol" else None)
    for name, colour in (("sur", (30, 80, 200)), ("court", (210, 60, 20))):
        for a, b in zip(ways[name], ways[name][1:]):
            if inside(a[1]) and inside(b[1]) and (name == "sur" or [a, b] not in [list(q) for q in zip(ways["sur"], ways["sur"][1:])]):
                p, q = P(*a[:2]), P(*b[:2]); dr.line([p, q], fill=colour, width=3)
                m = ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2); t = math.atan2(q[1] - p[1], q[0] - p[0])
                if math.dist(p, q) > 40:
                    dr.polygon([(m[0] + 9 * math.cos(t + k), m[1] + 9 * math.sin(t + k)) for k in (0, 2.5, -2.5)], fill=colour)
    for n, r in enumerate(d["relays"], 1):
        if inside(r[2]) and (r[2] < -105) == (half == 1):
            x, y = P(r[0], r[2]); dr.ellipse([x - 13, y - 13, x + 13, y + 13], fill="white", outline=(20, 20, 20), width=2); dr.text((x, y), "R%d" % n, font=f(13, "-Bold"), fill=(20, 20, 20), anchor="mm")
    for spot, colour, name in ((d["start"], (220, 40, 40), "D"), (d["finish"], (120, 40, 160), "A")):
        if inside(spot[2]):
            x, y = P(spot[0], spot[2]); dr.ellipse([x - 12, y - 12, x + 12, y + 12], fill=colour); dr.text((x, y), name, font=f(14, "-Bold"), fill="white", anchor="mm")
    for h, x, z, text in LABELS:
        if h == half:
            dr.multiline_text(P(x, z), text, font=f(17, "-Bold"), fill=(20, 30, 50), stroke_width=3, stroke_fill=(222, 236, 245))
    dr.text((px, 12), ("Première moitié (nord en haut)", "Deuxième moitié")[half], font=f(22, "-Bold"), fill=(20, 30, 50))
    x, y = P(x0, z_bottom - 1); dr.line([(x, H - 22), (x + 10 * s, H - 22)], fill=(20, 30, 50), width=4); dr.text((x + 10 * s + 8, H - 32), "10 m", font=f(16), fill=(20, 30, 50))
dr.text((px, 42), "bleu : voie sûre   rouge : raccourci   R : relais   gris : murs   blanc : quartz", font=f(15), fill=(20, 30, 50))
im.save(sys.argv[2])
