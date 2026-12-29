# Missions and questions between the posts. Side effects: disk, under the shared folder; clock.
# Command line: python -m outils.missions voir | moi | donner | completer | rendre | annuler | demander | repondre | attendre | accord
import argparse
import fcntl
import json
import time
from collections.abc import Callable
from datetime import UTC, datetime

from outils import config
from outils.base import find_unshared_work
from outils.journal import VERDICTS, Journal, Mission, build_log, build_next_id, find_current_mission, find_give_block, find_waiting_missions, is_news_for
from outils.quotas import AccountUse, compute_account_use
from outils.roles import ADMIN_POST, LEAD_POST, POSTS, WORKER_POSTS

WAIT_POLL_S = 30
SHOWN_COUNT = 12


def load_entries() -> list[dict[str, object]]:
    return [json.loads(line) for line in config.JOURNAL_PATH.read_text().splitlines()] if config.JOURNAL_PATH.exists() else []


def save_entries(build: Callable[[Journal], list[dict[str, object]]]) -> list[dict[str, object]]:
    """Reads the journal and adds lines under one lock, so that two posts never take the same mission or number."""
    config.JOURNAL_PATH.parent.mkdir(parents=True, exist_ok=True)
    with open(config.JOURNAL_PATH, "a+") as journal:
        fcntl.flock(journal, fcntl.LOCK_EX)
        journal.seek(0)
        entries = [json.loads(line) for line in journal.read().splitlines()]
        added: list[dict[str, object]] = []
        for draft in build(build_log(entries)):
            if draft["kind"] in ("donnee", "demande"):
                draft = {"id": build_next_id(build_log(entries + added), prefix="M" if draft["kind"] == "donnee" else "D")} | draft
            now_s = time.time()
            added.append({"at_s": now_s, "at": datetime.fromtimestamp(now_s, UTC).strftime("%Y-%m-%d %H:%M UTC")} | draft)
        build_log(entries + added)  # a line nobody can read back must not enter
        journal.write("".join(json.dumps(entry, ensure_ascii=False) + "\n" for entry in added))
    return added


def is_account_open(account: str) -> bool:
    """False when it is signed out, or set aside by the user."""
    return (config.ACCOUNTS_DIR / account / ".credentials.json").exists() and not (config.STATE_DIR / f"ferme_{account}").exists()


def load_account_uses(now_s: float) -> list[AccountUse]:
    """Only the accounts that may be used."""
    paths = {account: config.QUOTA_DIR / f"{account}.json" for account in config.ACCOUNTS if is_account_open(account)}
    return [compute_account_use(account=account, usage=json.loads(path.read_text()) if path.exists() else {}, now_s=now_s) for account, path in paths.items()]


def format_quota(use: AccountUse) -> str:
    return (f"{use.account} : semaine {use.week_percent:.0f} % (remise à zéro dans {use.hours_to_week_reset:.0f} h), "
            f"5 heures {use.five_hour_percent:.0f} % (dans {use.hours_to_five_hour_reset:.1f} h)")


def format_age(age_s: float) -> str:
    return f"{age_s / 3600:.1f} h" if age_s >= 3600 else f"{age_s / 60:.0f} min"


def format_mission(mission: Mission, *, now_s: float) -> str:
    if mission.ended_at_s:
        return f"{mission.id} {mission.post} {mission.title} -> {str(mission.verdict).upper()} il y a {format_age(now_s - mission.ended_at_s)} : {mission.summary}"
    if mission.taken_at_s:
        return f"{mission.id} {mission.post} ({mission.account}) {mission.title}, depuis {format_age(now_s - mission.taken_at_s)}"
    return f"{mission.id} {mission.post} {mission.title}, attend depuis {format_age(now_s - mission.given_at_s)}"


def show(log: Journal) -> None:
    now_s = time.time()
    missions = list(log.missions.values())
    ended = sorted((m for m in missions if m.ended_at_s), key=lambda m: m.ended_at_s or 0)
    sections = {
        "DEMANDES SANS RÉPONSE": [f"{q.id} de {q.post}, depuis {format_age(now_s - q.asked_at_s)} : {q.text}" for q in log.questions.values() if q.answer is None],
        "MISSIONS EN COURS": [format_mission(m, now_s=now_s) for m in missions if m.taken_at_s and not m.ended_at_s],
        "MISSIONS EN ATTENTE": [format_mission(m, now_s=now_s) for post in WORKER_POSTS for m in find_waiting_missions(log, post=post)],
        "DERNIÈRES MISSIONS FINIES": [format_mission(m, now_s=now_s) for m in ended[-SHOWN_COUNT:]],
        "VERSIONS PUBLIÉES": [f"v{r.version:03d} il y a {format_age(now_s - r.at_s)} : {r.note}" for r in log.releases],
        "AVIS DE L'UTILISATEUR": [f"v{o.version:03d} il y a {format_age(now_s - o.at_s)} : {o.opinion.upper()} {', '.join(o.reasons)}" for o in log.opinions],
        "QUOTAS": [format_quota(use) for use in load_account_uses(now_s)],
    }
    for title, lines in sections.items():
        print(f"{title}\n" + ("\n".join(lines) or "aucune") + "\n")
    print(f"Missions données depuis le dernier avis : {log.mission_count_since_go} sur {config.MISSION_LIMIT_PER_REVIEW}")


def format_own_mission(post: str, mission: Mission | None) -> str:
    who = f"Tu es au poste {post}. Ta fiche : roles/{post}.md"
    return f"{who}\nMission {mission.id} : {mission.title}\n{mission.text}" if mission else who


def check_lead(right: str) -> None:
    if config.get_post() != LEAD_POST:
        raise SystemExit(f"seul le chef {right}")


def give(args: argparse.Namespace) -> None:
    check_lead("donne des missions : utilise « demander »")

    def build(log: Journal) -> list[dict[str, object]]:
        if refusal := find_give_block(log):
            raise SystemExit(refusal)
        return [{"kind": "donnee", "post": args.poste, "title": args.titre, "text": args.texte}]

    print(f"{save_entries(build)[0]['id']} donnée")


def complete(args: argparse.Namespace) -> None:
    check_lead("complète une mission")

    def build(log: Journal) -> list[dict[str, object]]:
        mission = log.missions.get(args.id)
        if mission is None or mission.taken_at_s or mission.ended_at_s:
            raise SystemExit(f"{args.id} n'est pas une mission en attente")
        return [{"kind": "complement", "id": args.id, "text": args.texte}]

    save_entries(build)
    print(f"{args.id} complétée")


def hand_in(args: argparse.Namespace) -> None:
    mission = find_current_mission(build_log(load_entries()), post=config.get_post())
    if mission is None:
        raise SystemExit("ce poste n'a pas de mission en cours")
    if unshared := find_unshared_work():
        raise SystemExit(f"travail pas encore partagé, lance d'abord « python -m outils.base envoyer \"...\" » :\n{unshared}")
    save_entries(lambda _: [{"kind": "rendue", "id": mission.id, "post": mission.post, "verdict": args.verdict, "text": args.resume}])
    print(f"{mission.id} rendue. Finis ton tour : cette conversation va se fermer.")


def cancel(args: argparse.Namespace) -> None:
    if config.get_post() != ADMIN_POST:
        check_lead("annule une mission")

    def build(log: Journal) -> list[dict[str, object]]:
        if args.id not in log.missions or log.missions[args.id].ended_at_s:
            raise SystemExit(f"{args.id} n'est pas une mission ouverte")
        return [{"kind": "annulee", "id": args.id, "text": args.texte}]

    save_entries(build)
    print(f"{args.id} annulée")


def answer(args: argparse.Namespace) -> None:
    check_lead("répond aux demandes")

    def build(log: Journal) -> list[dict[str, object]]:
        if args.id not in log.questions:
            raise SystemExit(f"{args.id} : demande inconnue")
        return [{"kind": "reponse", "id": args.id, "text": args.texte}]

    save_entries(build)
    print(f"réponse donnée à {args.id}")


def pass_on_user_word(args: argparse.Namespace) -> None:
    if config.get_post() != ADMIN_POST:
        raise SystemExit("seul l'utilisateur donne son accord")
    save_entries(lambda _: [{"kind": "accord", "text": args.texte}])
    print("mot de l'utilisateur transmis au chef")


def wait_for_news() -> None:
    """Sleeps without using quota until a line concerns this post. The position read is kept between two calls."""
    post = config.get_post()
    position_path = config.STATE_DIR / f"lu_{post}.json"
    read_count = int(json.loads(position_path.read_text())) if position_path.exists() else 0
    print("en attente d'une nouvelle", flush=True)
    while True:
        entries = load_entries()
        log = build_log(entries)
        if news := [entry for entry in entries[read_count:] if is_news_for(entry, post=post, log=log)]:
            break
        time.sleep(WAIT_POLL_S)
    config.STATE_DIR.mkdir(parents=True, exist_ok=True)
    position_path.write_text(json.dumps(len(entries)))
    for entry in news:
        print(json.dumps({name: value for name, value in entry.items() if name != "at_s"}, ensure_ascii=False))
    print("« python -m outils.missions voir » donne l'ensemble.")


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="python -m outils.missions")
    commands = parser.add_subparsers(dest="command", required=True)
    for name in ("voir", "moi", "attendre"):
        commands.add_parser(name)
    command = commands.add_parser("donner")
    command.add_argument("poste", choices=WORKER_POSTS)
    command.add_argument("titre")
    command.add_argument("--texte", required=True)
    command = commands.add_parser("rendre")
    command.add_argument("resume")
    command.add_argument("--verdict", required=True, choices=VERDICTS)
    for name in ("demander", "accord"):
        commands.add_parser(name).add_argument("texte")
    for name in ("repondre", "completer", "annuler"):
        command = commands.add_parser(name)
        command.add_argument("id")
        command.add_argument("texte")
    return parser


def main() -> None:
    args = build_parser().parse_args()
    if config.get_post() not in (*POSTS, ADMIN_POST):
        raise SystemExit(f"poste inconnu : {config.get_post()}")
    match args.command:
        case "voir":
            show(build_log(load_entries()))
        case "moi":
            print(format_own_mission(config.get_post(), find_current_mission(build_log(load_entries()), post=config.get_post())))
        case "attendre":
            wait_for_news()
        case "donner":
            give(args)
        case "completer":
            complete(args)
        case "rendre":
            hand_in(args)
        case "annuler":
            cancel(args)
        case "demander":
            print(f"demande {save_entries(lambda log: [{'kind': 'demande', 'post': config.get_post(), 'text': args.texte}])[0]['id']} envoyée au chef")
        case "repondre":
            answer(args)
        case "accord":
            pass_on_user_word(args)


if __name__ == "__main__":
    main()
