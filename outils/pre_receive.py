# Last check before a change enters the common base, run by git on its side. Side effects: git reads.
# Standard input: one line « old new ref » per branch. Refuses the whole send when a post goes beyond its rights.
import os
import sys

from outils import config
from outils.base import find_refusals, run_git
from outils.roles import ADMIN_POST, POSTS

EMPTY_COMMIT = "0" * 40


def main() -> None:
    post = os.environ.get("EQUIPE_POSTE", "")
    if post == ADMIN_POST:
        return
    if post not in POSTS:
        sys.exit(f"poste inconnu : « {post} »")
    for line in sys.stdin:
        old, new, ref = line.split()
        if ref != "refs/heads/main" or EMPTY_COMMIT in (old, new):
            sys.exit(f"seule la branche main se partage, pas {ref}")
        paths = run_git("diff", "--name-only", "-z", "--no-renames", old, new).split("\0")[:-1]
        refusals = find_refusals(post=post, paths=paths)
        for path in paths:
            size = run_git("cat-file", "-s", f"{new}:{path}", is_checked=False).strip()
            if size and int(size) > config.MAX_SHARED_FILE_BYTES:
                refusals.append(f"{path} : trop gros")
        if refusals:
            sys.exit("\n".join(refusals))


if __name__ == "__main__":
    main()
