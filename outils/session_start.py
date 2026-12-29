# SessionStart hook: at the start, after a resume and after each compaction, gives back the role, the reading list and the mission. Side effects: reads the base and the journal.
import json
import re
import sys

from outils import config
from outils.journal import build_log, find_current_mission
from outils.missions import format_own_mission, load_entries

READING_PATTERN = re.compile(r"^## À lire\n(.*?)(?=^## |\Z)", re.M | re.S)
OPENINGS = {
    "compact": "Ta conversation vient d'être remplacée par un résumé : des détails sont perdus, les fichiers restent.",
    "resume": "Ta conversation reprend après un arrêt : des calculs ont pu être coupés. Vérifie ce qui tourne encore.",
}


def find_reading_list(sheet: str) -> str:
    found = READING_PATTERN.search(sheet)
    if found is None:
        raise ValueError("no « À lire » part in this role sheet")
    return found[1].strip()


def build_reminder(*, source: str, own_mission: str, sheet: str) -> str:
    opening = OPENINGS.get(source, "Tu commences.")
    return f"{opening}\n\n{own_mission}\n\nRelis maintenant ces fichiers, avant toute autre action :\n{find_reading_list(sheet)}"


def main() -> None:
    source, post = str(json.load(sys.stdin).get("source", "startup")), config.get_post()
    sheet = (config.WORKSPACES_DIR / post / "roles" / f"{post}.md").read_text()
    mission = find_current_mission(build_log(load_entries()), post=post)
    text = build_reminder(source=source, own_mission=format_own_mission(post, mission), sheet=sheet)
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "SessionStart", "additionalContext": text}}, ensure_ascii=False))


if __name__ == "__main__":
    main()
