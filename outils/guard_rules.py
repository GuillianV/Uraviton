# Decides whether a tool call may run: quota, accounts, rights on the files of the base. Pure.
import json
import re

from outils import config
from outils.roles import find_write_refusal

WRITE_TOOLS = frozenset({"Write", "Edit", "NotebookEdit"})
PRIVATE_PATTERN = re.compile(r"/comptes\b|\.credentials|CLAUDE_CONFIG_DIR")


def find_denial(*, tool_name: str, tool_input: dict[str, object], post: str, used_percent: float, base_path: str | None, is_foreign: bool) -> str | None:
    """base_path: the written file, relative to the base; None when outside it, such as /tmp. is_foreign: in the copy of another post."""
    if PRIVATE_PATTERN.search(json.dumps(tool_input, ensure_ascii=False)):
        return "Les dossiers des comptes sont privés."
    if used_percent >= config.WORK_STOP_PERCENT:
        is_notes_step = tool_name in WRITE_TOOLS | {"Read"} and f"/espace/{post}/" in str(tool_input.get("file_path", ""))
        return None if is_notes_step else (
            f"Compte plein à {used_percent:.0f} %. Une nouvelle conversation va reprendre ton travail sur un autre compte et ne saura que ce que tu écris : note dans "
            f"/base/{post}/espace/{post}/notes.md, avec Write ou Edit, ce qui est fait, ce qui reste et la prochaine commande. Puis termine ton tour.")
    if tool_name in WRITE_TOOLS and is_foreign:
        return f"Copie d'un autre poste. Travaille dans /base/{post}/."
    if tool_name in WRITE_TOOLS and base_path is not None:
        return find_write_refusal(post=post, path=base_path)
    return None
