"""Films his moments on his own places, old camera on top, new one under, red: the finger.
python espace/developpeur/sondes/film_camera.py OLD_JEU OUT_DIR free|led moment,seconds_before,seconds_after ...    OLD_JEU: a folder « jeu » or a git version. led: the same path for both"""
import sys, json, subprocess, tempfile, shutil
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0,'/base/developpeur/jeu/essais'); sys.path.insert(0,'/base/developpeur')
import virages as v
from outils.jeu import run_godot
from PIL import Image, ImageDraw
out=Path(sys.argv[2]); out.mkdir(exist_ok=True); free=sys.argv[3]=='free'
moments=[tuple(map(float,a.split(','))) for a in sys.argv[4:]]
poses,gestures,games=v.read(); parts=v.cut(poses,games)
plays=[]
for m,b,a in moments:
    q=next(q for q in parts if q[0][0]<=m<=q[-1][0]); s=max(m-b-3,q[0][0])
    plays.append((v.ask(q,gestures,s,m-b if free else 1e9,m+a+.05),m,b,a))
def film(src):
    with tempfile.TemporaryDirectory() as d:
        copy=v.prepare(src,Path(d)/'0'); p=copy/'essais/virages.gd'; t=p.read_text()
        t=t.replace('var _mask := 0\n','var _mask := 0\nvar _line := Line2D.new()\nvar _still := 0\n')
        t=t.replace('	await get_tree().physics_frame\n	game.set','	var layer := CanvasLayer.new()\n	layer.layer = 50\n	add_child(layer)\n	layer.add_child(_line)\n	_line.width = 9\n	_line.default_color = Color.RED\n	await get_tree().physics_frame\n	game.set',1)
        t=t.replace('	for play: Dictionary in plays:\n','	for play: Dictionary in plays:\n		print("DEBUT ", Engine.get_frames_drawn())\n')
        t=t.replace('		if pushed:\n','		_still = 0 if pushed else _still + 1\n		if _still > 18:\n			_line.clear_points()\n		if pushed:\n			_line.add_point((_line.points[-1] if _line.points.size() else Vector2(195, 640)) + pushed)\n',1)
        p.write_text(t)
        ask=Path(d)/'a.json'; ask.write_text(json.dumps([x[0] for x in plays])); fr=Path(d)/'f'; fr.mkdir()
        code,o=run_godot('--rendering-method','gl_compatibility','--resolution','390x844','--fixed-fps','30','--write-movie',f'{fr}/i.png','res://essais/virages.tscn','--',str(ask),str(Path(d)/'o.json'),game_dir=copy,has_screen=True)
        begins=[int(l.split()[1]) for l in o.splitlines() if l.startswith('DEBUT')]
        if len(begins)!=len(plays): sys.exit(o[-1500:])
        files=sorted(fr.glob('i*.png')); return [[Image.open(files[min(begins[i]+round((m-b+k*STEP-ask_['debut'])*30),len(files)-1)]).convert('RGB').resize((195,422)) for k in range(N)] for i,(ask_,m,b,a) in enumerate(plays)]
N=8; STEP=(moments[0][1]+moments[0][2])/(N-1)
with ThreadPoolExecutor(2) as pool: rows=list(pool.map(film,[sys.argv[1],'/base/developpeur/jeu']))
for i,(_,m,b,a) in enumerate(plays):
    sheet=Image.new('RGB',(N*199,2*426),'white'); draw=ImageDraw.Draw(sheet)
    for r in range(2):
        for k in range(N):
            sheet.paste(rows[r][i][k],(k*199,r*426)); draw.text((k*199+6,r*426+30),f"{'AVANT' if r==0 else 'APRES'} {-b+k*STEP:+.2f} s",fill='black')
    sheet.save(out/f'{m:.1f}.png'); print(out/f'{m:.1f}.png')
