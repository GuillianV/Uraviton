"""The whole check of version 13 against version 12, in one command. Page: docs/testeur/v13.md
python jeu/essais/v13.py                       # judges jeu/ as it is here
python jeu/essais/v13.py jeu=/dossier/jeu      # another folder
python jeu/essais/v13.py seul=murs,gestes      # some parts: murs, gestes, parties, vues
python jeu/essais/v13.py panne=1               # faults on purpose: every part must say NON
garder=1                                       # keeps every throw, way and picture, in travail/
sortie=/dossier                                # where the report and the pictures go, /tmp/v13_controle if not given
"""
import json
import os
import re
import shutil
import subprocess
import sys
import time
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import lissage  # noqa: E402

ROOT = lissage.ROOT
ESSAIS = Path(__file__).resolve().parent
PROGRAMS = 6
SESSIONS = {"fdb364f1ffd8ae3e": "v7", "8ec68dcbe5ebbe95": "v6", "2b0cbd8e7975c99f": "v6"}  # they begin in the level: the later ones begin on the island
SAME_M = 0.0001  # two runs of the same version may differ by a thousandth of this
JUMP_M = 3.0  # in one step: put back at a relay
LEAVES = "arrivee,arrivee,arrivee,recommencer,vol,chute,en_vol,en_chute,recommencer"  # ten games
SCREEN = lissage.SCREENS["habituel"]
SHADOWS = [{"nom": "depart", "t": 9.4}, {"nom": "roule", "t": 20.0}, {"nom": "en_lair", "t": 20.0, "plus_haut": 2.0}, {"nom": "chemin", "t": 30.0}, {"nom": "mat_a_cote", "t": 38.9, "mat": "a_cote"}, {"nom": "mat_sur", "t": 38.9, "mat": "sur"}]
EDGES = [12.0, 16.0, 20.0, 24.0, 28.0, 34.0]
FILM = {"t": 27.75, "images": 45, "morceau": [0, 160, 720, 720]}  # where the FXAA flickered the most (lissage.py)
CLEAR = lissage.CLEAR
DARKER = 0.9
NOISE = 50  # points of the whole picture that differ for nothing
WINDOW = 90  # points of the screen, 30 of the page: a thing that the eye catches

_given = dict(word.split("=", 1) for word in sys.argv[1:])
_broken = _given.get("panne") == "1"
_lines: list[str] = []


def say(text: str) -> None:
    print(text, flush=True)
    _lines.append(text)


def verdict(is_good: bool, text: str) -> bool:
    say(f"{'OK ' if is_good else 'NON'} {text}")
    return is_good


def make_copy(folder: Path, name: str, source: Path | None) -> Path:
    """One physics thread: the same games, twice as fast. These tests in it, whatever the version."""
    game = folder / name
    if source:
        shutil.copytree(source, game, ignore=shutil.ignore_patterns("__pycache__"))
    else:
        archive = subprocess.run(["git", "archive", lissage.find_commit(12), "jeu"], cwd=ROOT, capture_output=True, check=True).stdout
        subprocess.run(["tar", "-x", "-C", str(folder)], input=archive, check=True)
        (folder / "jeu").rename(game)
    shutil.copytree(ESSAIS, game / "essais", dirs_exist_ok=True, ignore=shutil.ignore_patterns("__pycache__"))
    for file in lissage.CANDIDATE:
        shutil.copy(file, game / "essais")
    (game / "override.cfg").write_text("[threading]\nworker_pool/max_threads=1\n")
    lissage.run_godot("--import", game_dir=game)
    return game


def play(folder: Path, game: Path, scene: str, *options: str, screen: bool = False, limit_s: int = 900) -> str:
    """One program, with its own user folder. Its output."""
    command = ["godot", "--path", str(game), "--fixed-fps", "60"]
    if screen:
        width, height = SCREEN["taille"]
        command = ["xvfb-run", "-a", "-s", f"-screen 0 {width + 50}x{height + 50}x24", *command, "--rendering-method", "gl_compatibility", "--resolution", f"{width}x{height}", "--audio-driver", "Dummy"]
    else:
        command.insert(1, "--headless")
    data = folder / "donnees" / re.sub(r"\W+", "_", f"{game.name}{scene}{''.join(options)[-60:]}")
    data.mkdir(parents=True, exist_ok=True)
    done = subprocess.run([*command, f"res://essais/{scene}.tscn", "--", *options], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, check=False, timeout=limit_s, env=os.environ | {"XDG_DATA_HOME": str(data)})
    if "SCRIPT ERROR" in done.stdout or "Parse Error" in done.stdout:
        at = max(done.stdout.find("SCRIPT ERROR"), done.stdout.find("Parse Error"))
        raise SystemExit(f"{scene} {options} a échoué dans {game.name} :\n" + done.stdout[at:at + 1500])
    return done.stdout


# ---- 1. Walls

def list_wall_jobs(folder: Path, games: dict[str, Path]) -> list:
    play(folder, games["avant"], "raccords", f"ecrire={folder}/tirs.json")
    jobs = []
    for name, game in games.items():
        for k in range(1, PROGRAMS + 1):
            broken = ["panne=fantome" if k == 1 else "panne=cale"] if _broken and name == "apres" else []  # walls and ground that let the ball through, or a wedge on the wall
            jobs.append(lambda name=name, game=game, k=k, broken=broken: play(folder, game, "raccords", f"tirs={folder}/tirs.json", f"sortie={folder}/murs_{name}_{k}.json", f"part={k}/{PROGRAMS}", *broken))
    return jobs


def judge_walls(folder: Path) -> None:
    throws = json.loads((folder / "tirs.json").read_text())
    ends = {name: {row[0]: row for k in range(1, PROGRAMS + 1) for row in json.loads((folder / f"murs_{name}_{k}.json").read_text())} for name in ("avant", "apres")}
    counts = {name: Counter(row[1] for row in rows.values()) for name, rows in ends.items()}
    for name, count in counts.items():
        say(f"    {'v12  ' if name == 'avant' else 'jugée'} : {len(ends[name])} tirs le long des murs, {dict(count.most_common())}")
    now = counts["apres"]
    verdict(now["traverse"] + now["sous le sol"] == 0, f"1. murs traversés : {now['traverse']} (v12 {counts['avant']['traverse']}), sous le sol : {now['sous le sol']} (v12 {counts['avant']['sous le sol']})")
    verdict(now["accroche"] == 0, f"1. billes accrochées par un raccord : {now['accroche']} (v12 {counts['avant']['accroche']})")
    stopped = [i for i, row in ends["apres"].items() if row[1] == "arrete" and ends["avant"][i][1] != "arrete"]
    verdict(not stopped, f"1. billes arrêtées qui ne l'étaient pas en v12 : {len(stopped)}")
    for name in ends:
        spots = defaultdict(list)
        for i, row in ends[name].items():
            if row[1] in ("accroche", "traverse", "sous le sol"):
                spots[row[1], *(round(value / 3) * 3 for value in row[3])].append((row[2], i))
        for spot, rows in sorted(spots.items(), key=lambda item: -len(item[1]))[:8]:
            least, i = min(rows)
            throw = throws[i]
            say(f"      {'v12  ' if name == 'avant' else 'jugée'} {spot[0]} vers ({spot[1]} ; {spot[3]}) : {len(rows)} tirs. Le pire, n° {i} : {throw['ou']}, {throw['degres']:.0f}°, {throw['vitesse']:.0f} m/s, doigt {throw['doigt']:.0f}, garde {least * 100:.0f} % de sa vitesse")


def judge_old_throws(texts: list[str]) -> None:
    """murs.gd: every wall, faster and face on, and the tips of the walls."""
    found = [int(number) for text in texts for number in re.findall(r"TOTAL traversees : (\d+)", text)]
    thrown = sum(int(number) for text in texts for number in re.findall(r": (\d+) tirs", text))
    verdict(len(found) == len(texts) and not sum(found), f"1. tirs de face et sur les pointes, à 35 m/s avec le doigt : {thrown} tirs, {sum(found)} traversent")


# ---- 2. The same fingers

def list_gesture_jobs(folder: Path, games: dict[str, Path]) -> list:
    jobs = [lambda name=name, game=game: play(folder, game, "triangles", f"{folder}/triangles_{name}.txt") for name, game in games.items()]
    for session in SESSIONS:
        for name, game, aside in (("avant", games["avant"], "0"), ("apres", games["apres"], "0.01" if _broken else "0"), ("temoin", games["avant"], "0.000001")):
            jobs.append(lambda session=session, name=name, game=game, aside=aside: (folder / f"{session}_{name}.txt").write_text(play(folder, game, "memes_gestes", f"session={session}", "par=partie", f"sortie={folder}/{session}_{name}.bin", "duree=400", f"decale={aside}")))
    return jobs


def read_way(folder: Path, session: str, name: str) -> tuple[np.ndarray, dict]:
    end = re.search(r"^FIN (.*)$", (folder / f"{session}_{name}.txt").read_text(), re.M)
    return np.fromfile(folder / f"{session}_{name}.bin", dtype=np.float32).reshape(-1, 3), json.loads(end[1])


def list_falls(way: np.ndarray) -> list[float]:
    return [round((int(step) + 1) / 120, 2) for step in np.nonzero(np.linalg.norm(np.diff(way, axis=0), axis=1) > JUMP_M)[0]]


def judge_gestures(folder: Path, flights: dict[str, str]) -> None:
    same = [set((folder / f"triangles_{name}.txt").read_text().splitlines()) for name in ("avant", "apres")]
    gone, new = len(same[0] - same[1]), len(same[1] - same[0])
    say(f"    triangles touchés par la bille : {len(same[0])} en v12, {gone} partis, {new} nouveaux. À 0, tout trajet doit être le même ; sinon il peut s'écarter après un mur refait")
    for session, version in SESSIONS.items():
        (before, end_before), (after, end_after), (witness, _) = (read_way(folder, session, name) for name in ("avant", "apres", "temoin"))
        many = min(len(before), len(after))
        gap = np.linalg.norm(before[:many] - after[:many], axis=1)
        apart = np.nonzero(gap > SAME_M)[0]
        many = min(len(before), len(witness))
        drift = np.nonzero(np.linalg.norm(before[:many] - witness[:many], axis=1) > 1.0)[0]
        falls = list_falls(before), list_falls(after)
        first = f"écart de 0,1 mm à {apart[0] / 120:.2f} s" if len(apart) else "même trajet"
        verdict(not len(apart) and falls[0] == falls[1] and end_before["chrono"] == end_after["chrono"] and end_before["pas"] == end_after["pas"],
                f"2. partie {session[:4]} ({version}, {len(before) / 120:.0f} s) : {first}, au plus {gap.max() * 1000:.1f} mm ; chutes {len(falls[1])} (v12 {len(falls[0])}) ; chrono {end_after['chrono']} (v12 {end_before['chrono']}) ; témoin poussé d'un micron : 1 m d'écart à {f'{drift[0] / 120:.1f} s' if len(drift) else 'jamais'}")
        if len(apart):
            say(f"      place du premier écart : {np.round(after[apart[0]], 2).tolist()} ; chutes v12 {falls[0]}, jugée {falls[1]}")
    lines = [[line for line in flights[name].splitlines() if "|" in line] for name in ("avant", "apres")]
    verdict(lines[0] == lines[1] and len(lines[0]) >= 4, "2. trois grands vols, 25 reprises chacun : " + ("mêmes chiffres qu'en v12" if lines[0] == lines[1] else "chiffres différents"))
    for name, some in zip(("v12  ", "jugée"), lines):
        for line in some[1:]:
            say(f"      {name} {line}")


# ---- 3, 4, 6. What the player sees

def make_plan(folder: Path, poses: list) -> dict:
    count = int((38.9 - 9.4) * 60)
    return {"densite": SCREEN["densite"], "combien": 6, "moments": [lissage.place_at(poses, 9.4 + i / 60) for i in range(count)], "bords": [lissage.place_at(poses, at_s) for at_s in EDGES],
            "ombres": [{**place, "moment": lissage.place_at(poses, place["t"])} for place in SHADOWS],
            "film": [lissage.place_at(poses, FILM["t"] + i / 60) for i in range(FILM["images"])], "morceau": FILM["morceau"]}


def list_view_jobs(folder: Path, games: dict[str, Path]) -> list:
    plan = make_plan(folder, lissage.make_poses())
    jobs = []
    for part in ("apparitions", "film", "ombre"):
        for name, game in games.items():
            out = folder / f"vues_{name}"
            out.mkdir(exist_ok=True)
            (folder / f"plan_{name}.json").write_text(json.dumps(plan | {"sortie": str(out)}))
            broken = {"apparitions": ["panne=coupe"], "ombre": ["panne=sans_ombre"], "film": []}[part] if _broken and name == "apres" else []
            jobs.append(lambda part=part, name=name, game=game, out=out, broken=broken: (out / f"{part}.txt").write_text(play(folder, game, "vues", f"plan={folder}/plan_{name}.json", f"faire={part}", *broken, screen=True)))
    return jobs


def look(path: Path) -> np.ndarray:
    return np.asarray(Image.open(path))


def find_worst_window(changed: np.ndarray) -> tuple[int, int, int]:
    """The most changed points in a square of WINDOW, and its corner."""
    total = np.pad(changed.astype(np.int32).cumsum(0).cumsum(1), ((1, 0), (1, 0)))
    sums = total[WINDOW:, WINDOW:] - total[WINDOW:, :-WINDOW] - total[:-WINDOW, WINDOW:] + total[:-WINDOW, :-WINDOW]
    y, x = np.unravel_index(sums.argmax(), sums.shape)
    return int(sums[y, x]), int(x), int(y)


def judge_changes(folder: Path, out: Path) -> None:
    worst = {}
    for name in ("avant", "apres"):
        views = folder / f"vues_{name}"
        told = json.loads((views / "apparitions.json").read_text())
        by_step = {step["k"]: step for step in told["pas"]}
        rows = []
        for k in told["dessines"]:
            before, after = look(views / f"avant{k:04d}.ppm"), look(views / f"apres{k:04d}.ppm")
            many, x, y = find_worst_window(lissage.change(before, after) > CLEAR)
            things = Counter()
            for thing in by_step[k]["quoi"]:
                if k in told["decor"] and thing["nom"] == "Herbe":
                    continue
                things[f"{thing['nom']} {'vient' if thing['vient'] else 'part'}"] += 1
            is_scenery = k in told["decor"]  # drawn without what the grass does
            rows.append((many, k, x, y, by_step[k], dict(things.most_common(4)), is_scenery))
        rows.sort(key=lambda row: -row[0])
        worst[name] = rows
        kinds = Counter(thing["nom"] for step in told["pas"] for thing in step["quoi"])
        tallest = {}
        for step in told["pas"]:
            for thing in step["quoi"]:
                tallest[thing["nom"]] = max(tallest.get(thing["nom"], (0, 0)), (thing["haut_px"], thing["loin"]))
        label = "v12  " if name == "avant" else "jugée"
        say(f"    {label} : {told['suivis']} morceaux de décor suivis sur 29,5 s, changements à l'écran par sorte {dict(kinds.most_common())}")
        say(f"      {label} le plus grand objet qui change, en points de haut et à combien de mètres : " + ", ".join(f"{kind} {size:.0f} à {far:.0f} m" for kind, (size, far) in tallest.items()))
        for many, k, x, y, step, things, _ in rows[:2] + [row for row in rows if row[-1]][:3]:
            say(f"      {label} t={step['t']:.2f} s : {many} points changent dans un carré de {WINDOW} ({many / WINDOW ** 2 * 100:.0f} %), en ({x} ; {y}), {things}")
        pieces = []
        for many, k, x, y, step, *_ in rows[:2] + [row for row in rows if row[-1]][:3]:
            box = [min(max(x - 135, 0), SCREEN["taille"][0] - 360), min(max(y - 135, 0), SCREEN["taille"][1] - 360)]
            pair = [Image.open(views / f"{when}{k:04d}.ppm").crop((*box, box[0] + 360, box[1] + 360)) for when in ("avant", "apres")]
            for image, when in zip(pair, ("avant", "après")):
                lissage.write_label(image, f"{label} {step['t']:.2f} s {when}")
            pieces.append(np.hstack([np.asarray(image) for image in pair]))
        if pieces:
            Image.fromarray(np.vstack(pieces)).save(out / f"apparitions_{name}.png")
    for title, is_scenery in (("décor (cases)", True), ("herbe, à 12 m", False)):
        top = {name: max([row[0] for row in rows if row[-1] == is_scenery], default=0) for name, rows in worst.items()}
        verdict(top["apres"] <= max(top["avant"] * 1.1, WINDOW ** 2 * 0.05), f"3. plus grand changement d'un coup, {title} : {top['apres']} points sur {WINDOW ** 2} (v12 {top['avant']})")
    edges = {name: [int((look(folder / f"vues_{name}" / f"bord{i}.ppm") != look(folder / f"vues_{name}" / f"large{i}.ppm")).any(axis=2).sum()) for i in range(len(EDGES))] for name in ("avant", "apres")}
    verdict(max(edges["apres"]) <= NOISE, f"3. décor qui manque au bord de l'écran, sur {len(EDGES)} vues : {edges['apres']} points (v12 {edges['avant']})")


def judge_shadows(folder: Path, out: Path) -> None:
    found = {}
    for name in ("avant", "apres"):
        views = folder / f"vues_{name}"
        for row in json.loads((views / "ombres.json").read_text()):
            here, away = (look(views / f"ombre_{row['nom']}_{word}.ppm").astype(np.float32).mean(axis=2) for word in ("avec", "sans"))
            ys, xs = np.mgrid[:here.shape[0], :here.shape[1]]
            outside = np.hypot(xs - row["bille"][0], ys - row["bille"][1]) > row["rayon"] * 1.12
            near = np.hypot(xs - row["tombe_a"][0], ys - row["tombe_a"][1]) < row.get("large", 0) * 1.6
            part = here / np.maximum(away, 1.0)
            dark = outside & near & (part < DARKER)
            found[name, row["nom"]] = (int(dark.sum()), float(np.median(part[dark])) if dark.any() else 1.0, row)
    pieces = []
    for place in SHADOWS:
        before, after = found["avant", place["nom"]], found["apres", place["nom"]]
        is_there = after[0] > 0.5 * before[0] and after[0] > 200 and after[1] < before[1] + 0.12
        verdict(is_there, f"4. ombre de la bille, {place['nom']} : {after[0]} points, il y reste {after[1] * 100:.0f} % de la lumière (v12 {before[0]} points, {before[1] * 100:.0f} %), sur {after[2]['sur']}")
        pair = []
        for name, (_, _, row) in (("v12", before), ("jugée", after)):
            x, y = (int(min(max(value - 200, 0), limit - 400)) for value, limit in zip(row["tombe_a"], SCREEN["taille"]))
            image = Image.open(folder / f"vues_{'avant' if name == 'v12' else 'apres'}" / f"ombre_{place['nom']}_avec.ppm").crop((x, y, x + 400, y + 400))
            lissage.write_label(image, f"{name} {place['nom']}")
            pair.append(np.asarray(image))
        pieces.append(np.vstack(pair))
    Image.fromarray(np.hstack(pieces)).save(out / "ombres.png")


def judge_grass(folder: Path, out: Path) -> None:
    """A point flickers when it changes clearly from a picture to the next, then clearly back."""
    share = {}
    for name in ("avant", "apres"):
        views = folder / f"vues_{name}"
        images = [look(views / f"film{i:04d}.ppm").astype(np.int16) for i in range(FILM["images"])]
        steps = [images[i + 1] - images[i] for i in range(len(images) - 1)]
        moved = float(np.mean([(np.abs(step).max(axis=2) > CLEAR).mean() for step in steps]) * 100)
        back = float(np.mean([(((np.abs(a) > CLEAR) & (np.abs(b) > CLEAR) & (a * b < 0)).any(axis=2)).mean() for a, b in zip(steps, steps[1:])]) * 100)
        share[name] = moved, back
        say(f"    {'v12  ' if name == 'avant' else 'jugée'} : " + re.search(r"^LISSAGE.*$", (views / "film.txt").read_text(), re.M)[0])
    verdict(share["apres"][1] <= share["avant"][1] * 1.5 + 0.05, f"6. herbe en mouvement, {FILM['images']} images : {share['apres'][1]:.2f} % des points scintillent (v12 {share['avant'][1]:.2f} %), {share['apres'][0]:.2f} % changent (v12 {share['avant'][0]:.2f} %)")

    def join() -> object:
        for i in range(FILM["images"]):
            pair = [Image.open(folder / f"vues_{name}" / f"film{i:04d}.ppm") for name in ("avant", "apres")]
            for image, label in zip(pair, ("v12", "jugée")):
                lissage.write_label(image, label)
            yield lissage.put_side_by_side(pair)
    lissage.make_film(out / "herbe.mp4", join())


# ---- All of it

def run_all(jobs: list, programs: int = PROGRAMS) -> list:
    with ThreadPoolExecutor(programs) as pool:
        return [future.result() for future in [pool.submit(job) for job in jobs]]


def main() -> None:
    began = time.monotonic()
    folder = Path(_given.get("sortie", "/tmp/v13_controle")).resolve()
    shutil.rmtree(folder / "travail", ignore_errors=True)
    work = folder / "travail"
    work.mkdir(parents=True)
    parts = _given.get("seul", "gestes,parties,murs,vues").split(",")
    source = Path(_given.get("jeu", ROOT / "jeu")).resolve()

    def since() -> str:
        return f"[{(time.monotonic() - began) / 60:.1f} min]"

    games = dict(zip(("avant", "apres"), run_all([lambda: make_copy(work, "avant", None), lambda: make_copy(work, "apres", source)])))
    say(f"v12 contre {source}{', pannes exprès' if _broken else ''}")
    if "gestes" in parts or "parties" in parts:
        jobs = list_gesture_jobs(work, games) if "gestes" in parts else []
        many = len(jobs)
        if "parties" in parts:
            jobs.insert(0, lambda: play(work, games["apres"], "garde", f"quitte={LEAVES}", "duree=60", *(["panne=relais"] if _broken else [])))
        results = run_all(jobs)
        if "gestes" in parts:
            def fly(name: str) -> str:
                done = subprocess.run([sys.executable, str(games[name] / "essais/grand_vol.py"), *(["0.0139", "0.05"] if _broken and name == "apres" else []), "seuls=0,1,2"], capture_output=True, text=True, check=False)
                return done.stdout + done.stderr
            judge_gestures(work, dict(zip(games, run_all([lambda: fly("avant"), lambda: fly("apres")]))))
        if "parties" in parts:
            text = results[0]
            end = re.search(r"FIN (\d+) problème", text)
            verdict(bool(end) and end[1] == "0", f"5. dix parties d'affilée, île comprise : {end[1] if end else 'pas finies,'} problème(s)")
            for line in [line for line in text.splitlines() if line.startswith("NON")][:6]:
                say("      " + line)
        say(f"{since()} gestes et parties, {many} trajets")
    if "murs" in parts:
        jobs = list_wall_jobs(work, games)
        olds = [lambda: play(work, games["apres"], "murs", "pas=3", "phases=2", "vitesse=35", "doigt=26"), lambda: play(work, games["apres"], "murs", "pointe=1", "vitesse=35", "doigt=26")]
        results = run_all(olds + jobs)
        judge_walls(work)
        judge_old_throws(results[:2])
        say(f"{since()} murs")
    if "vues" in parts:
        run_all(list_view_jobs(work, games))
        judge_changes(work, folder)
        judge_shadows(work, folder)
        judge_grass(work, folder)
        say(f"{since()} vues")
    bad = [line for line in _lines if line.startswith("NON")]
    say(f"{len(bad)} NON sur {len([line for line in _lines if line[:3] in ('NON', 'OK ')])}. Images et rapport : {folder}")
    (folder / "rapport.txt").write_text("\n".join(_lines) + "\n")
    if _given.get("garder") != "1":
        shutil.rmtree(work)
    sys.exit(bool(bad))


main()
