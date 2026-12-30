# Lets a Claude account open the clones of the posts without the first-launch question about the folder. Side effects: disk, the .claude.json of each folder.
# python3 confiance.py ACCOUNT_FOLDER [ACCOUNT_FOLDER ...]      with no conversation running on these accounts
import json
import sys
from pathlib import Path

POSTS = ("chef", "niveaux", "artiste", "developpeur", "developpeur2", "testeur", "juge", "textes", "ux")

for folder in map(Path, sys.argv[1:]):
    path = folder / ".claude.json"
    settings = json.loads(path.read_text())
    for post in POSTS:
        settings.setdefault("projects", {}).setdefault(f"/base/{post}", {})["hasTrustDialogAccepted"] = True
    path.write_text(json.dumps(settings, indent=2, ensure_ascii=False))
    print(f"{folder.name} : {len(POSTS)} dossiers acceptés")
