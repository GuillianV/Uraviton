# The posts, and who may write what in the common base. Pure.
import re

ADMIN_POST = "administrateur"  # the user's own maintenance, from outside the containers
LEAD_POST = "chef"
POSTS = (LEAD_POST, "niveaux", "artiste", "developpeur", "developpeur2", "testeur", "juge", "textes", "ux")
WORKER_POSTS = POSTS[1:]

USER_ONLY_PATTERN = re.compile(r"^(REGLES\.md|CLAUDE\.md|OBJECTIF\.txt|\.gitignore)$|^(outils|test|roles|serveur|\.claude|docs/original)/|^jeu/journal/")
FOLDERS = {
    LEAD_POST: ("PLAN.md",),
    "niveaux": ("jeu/niveaux/",),
    "artiste": ("jeu/art/", "jeu/sons/", "jeu/interface/"),
    "developpeur": ("jeu/",),
    "developpeur2": ("jeu/", "docs/developpeur/"),
    "testeur": ("jeu/essais/",),
    "juge": (),
    "textes": ("jeu/textes/",),
    "ux": (),
}


def find_write_refusal(*, post: str, path: str) -> str | None:
    """Why this post may not write this file of the base, or None. path is relative to the base."""
    if post == ADMIN_POST:
        return None
    if ".." in path.split("/"):
        return f"{path} : chemin refusé"
    if USER_ONLY_PATTERN.search(path):
        return f"{path} : seul l'utilisateur le change"
    if path.startswith((f"espace/{post}/", f"docs/{post}/", *FOLDERS[post])):
        return None
    return f"{path} : hors des droits du poste {post} (voir roles/{post}.md). Demande-le au chef avec « missions demander »"
