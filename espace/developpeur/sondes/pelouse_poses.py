"""Places de la bille dans les parties de l'utilisateur, versions 4 et suivantes, pour pelouse_partie.gd : python espace/developpeur/sondes/pelouse_poses.py > poses.json"""
import json
games = {}
for line in open('/avis/traces.jsonl'):
    row = json.loads(line)
    if row.get('version', 0) >= 4 and 'poses' in row:
        poses = row['poses']
        games.setdefault(f"v{row['version']} {row['session']}", []).extend(poses[i:i + 4] for i in range(0, len(poses), 11))
print(json.dumps({title: sorted(rows) for title, rows in games.items()}))
