# Shares the work of a post: takes the others' changes, checks its rights, tries the game, sends. Side effects: disk, git, processes.
# Command line: python -m outils.base envoyer "message" | recevoir      from the post's own clone
import subprocess
import sys
from pathlib import Path

from outils import config
from outils.jeu import find_game_problems
from outils.roles import ADMIN_POST, POSTS, find_write_refusal

SHARED_BRANCH = "origin/main"
MAX_SEND_COUNT = 5


def run_git(*arguments: str, is_checked: bool = True) -> str:
    done = subprocess.run(["git", *arguments], capture_output=True, text=True, check=False)
    if is_checked and done.returncode:
        raise SystemExit(f"git {' '.join(arguments[:2])} : {(done.stderr or done.stdout).strip()}")
    return done.stdout


def find_refusals(*, post: str, paths: list[str]) -> list[str]:
    return [refusal for path in paths if (refusal := find_write_refusal(post=post, path=path))]


def find_unshared_work() -> str:
    waiting = run_git("status", "--porcelain")
    run_git("fetch", "--quiet", "origin")
    return waiting + run_git("log", "--oneline", f"{SHARED_BRANCH}..HEAD")


def rebase() -> None:
    done = subprocess.run(["git", "rebase", "--quiet", SHARED_BRANCH], capture_output=True, text=True, check=False)
    if done.returncode:
        conflicts = run_git("diff", "--name-only", "--diff-filter=U")
        run_git("rebase", "--abort")
        raise SystemExit(f"un autre poste a changé les mêmes lignes, rien n'est envoyé :\n{conflicts}Regarde sa version avec « git diff HEAD...{SHARED_BRANCH} », adapte la tienne, recommence.")


def receive() -> None:
    if run_git("status", "--porcelain"):
        raise SystemExit("tu as des changements pas encore envoyés : « envoyer » reçoit aussi le travail des autres")
    run_git("fetch", "--quiet", "origin")
    rebase()
    print("à jour")


def send(message: str) -> None:
    post = config.get_post()
    run_git("fetch", "--quiet", "origin")
    run_git("add", "--all")
    start = run_git("merge-base", "HEAD", SHARED_BRANCH).strip()
    paths = run_git("diff", "--cached", "--name-only", "-z", "--no-renames", start).split("\0")[:-1]
    if not paths:
        raise SystemExit("rien à envoyer")
    refusals = find_refusals(post=post, paths=paths)
    refusals += [f"{path} : plus de {config.MAX_SHARED_FILE_BYTES // 10**6} Mo" for path in paths if Path(path).is_file() and Path(path).stat().st_size > config.MAX_SHARED_FILE_BYTES]
    if refusals:
        run_git("reset", "--quiet")
        raise SystemExit("rien n'est envoyé :\n" + "\n".join(refusals))
    if run_git("diff", "--cached", "--name-only"):
        run_git("commit", "--quiet", "-m", f"{post} : {message.removeprefix(f'{post} : ')}")
    has_game_change = any(path.startswith("jeu/") for path in paths)
    for _ in range(MAX_SEND_COUNT):
        rebase()
        if has_game_change and (problems := find_game_problems(Path("jeu"))):
            raise SystemExit("le jeu ne marche plus avec ce changement, rien n'est envoyé :\n" + "\n".join(problems))
        done = subprocess.run(["git", "push", "--quiet", "origin", "HEAD:main"], capture_output=True, text=True, check=False)
        if done.returncode == 0:
            print(f"envoyé : {len(paths)} fichiers" + (", jeu vérifié" if has_game_change else ""))
            return
        if not any(sign in done.stderr for sign in ("fetch first", "non-fast-forward", "cannot lock ref")):
            raise SystemExit(f"envoi refusé :\n{done.stderr.strip()}")
        run_git("fetch", "--quiet", "origin")
    raise SystemExit("la base change sans arrêt : recommence dans une minute")


def main() -> None:
    if config.get_post() not in (*POSTS, ADMIN_POST):
        raise SystemExit(f"poste inconnu : {config.get_post()}")
    match sys.argv[1:]:
        case ["envoyer", message] if message.strip() and not message.startswith("-"):
            send(message)
        case ["recevoir"]:
            receive()
        case _:
            raise SystemExit('usage : python -m outils.base envoyer "message" | recevoir')


if __name__ == "__main__":
    main()
