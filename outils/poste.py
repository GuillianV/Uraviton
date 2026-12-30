# The watchman: takes the missions of the posts, opens a fresh conversation for each on the account with the most quota to lose,
# hands it over to another account when it is full, closes it once the mission is handed in. No AI, no quota.
# Side effects: processes (tmux, git), disk, clock. Command line: python -m outils.poste POST [POST ...]
import json
import shlex
import subprocess
import sys
import time
from pathlib import Path

from outils import config
from outils.journal import Journal, Mission, build_log, find_current_mission, find_waiting_missions
from outils.missions import format_own_mission, load_account_uses, load_entries, save_entries
from outils.poste_rules import Action, PostState, decide_action, is_lead_reminder_due, is_relay_due
from outils.quotas import choose_account
from outils.roles import LEAD_POST, POSTS

# A conversation resends everything it starts with at each call: half of it was tools and connectors nobody here needs, some able to publish outside.
TOOL_NAMES = "Bash,Read,Write,Edit,WebSearch,WebFetch,TaskStop"
CALCULATION_NAMES = frozenset({"python", "python3", "python3.13", "godot"})
WAIT_COMMAND = "outils.missions attendre"
SERVICE_COMMANDS = (WAIT_COMMAND, "outils.status_line", "outils.guard", "outils.session_start")  # python too, but no work is lost with them
REMINDER = ("Rappel automatique : ta mission est ouverte, rien ne bouge et aucun calcul ne tourne. Continue, ou rends-la avec « python -m outils.missions rendre », "
            "ou dis ce qui te bloque avec « python -m outils.missions demander ».")
LEAD_REMINDER = ("Rappel automatique : rien ne bouge, aucun calcul ne tourne et ton compte a du quota. Regarde « python -m outils.missions voir », décide de ce qui est rendu, "
                 "donne la suite ou publie, puis lance « python -m outils.missions attendre » en arrière-plan.")
RESTART = ("\n\nCette mission avait déjà commencé dans une autre conversation, qui s'est arrêtée. Sa seule mémoire : espace/{post}/notes.md, ton dossier et « git status ». "
           "Lis-les, ne refais pas ce qui est fait, vérifie quels calculs tournent, puis continue.")
LEAD_RESTART = "\nUn chef a peut-être déjà travaillé avant toi : espace/chef/notes.md et « python -m outils.missions voir » disent où il en est."


def log_event(event: str, **fields: object) -> None:
    print(json.dumps({"event": event, "at_s": round(time.time())} | fields, ensure_ascii=False), flush=True)


def run(*arguments: str, cwd: Path | None = None) -> subprocess.CompletedProcess[str]:
    return subprocess.run(arguments, capture_output=True, text=True, check=False, cwd=cwd)


def load_open_accounts() -> dict[str, str]:
    """The account of each open conversation, by post."""
    posts = [name for name in run("tmux", "list-sessions", "-F", "#{session_name}").stdout.split() if name in POSTS]
    return {post: run("tmux", "show-environment", "-t", f"={post}", "EQUIPE_COMPTE").stdout.strip().partition("=")[2] for post in posts}


def find_transcripts(post: str) -> list[Path]:
    return [path for account in config.ACCOUNTS for path in (config.ACCOUNTS_DIR / account / "projects").glob(f"-base-{post}/**/*.jsonl")]


def compute_idle_s(post: str, *, now_s: float) -> float:
    opened_at_s = float(run("tmux", "display-message", "-p", "-t", f"={post}:", "#{session_created}").stdout.strip() or now_s)
    return now_s - max([opened_at_s, *(path.stat().st_mtime for path in find_transcripts(post))])


def list_programs(post: str) -> list[str]:
    """Command lines of the calculation programs started by the conversation and still running."""
    children: dict[str, list[tuple[str, str, str]]] = {}
    for line in run("ps", "-eo", "pid=,ppid=,comm=,args=").stdout.splitlines():
        pid, parent, name, arguments = (line.split(None, 3) + [""])[:4]
        children.setdefault(parent, []).append((pid, name, arguments))
    waiting, found = run("tmux", "list-panes", "-t", f"={post}", "-F", "#{pane_pid}").stdout.split(), []
    while waiting:
        for pid, name, arguments in children.get(waiting.pop(), []):
            if name in CALCULATION_NAMES:
                found.append(arguments)
            waiting.append(pid)
    return found


def choose_free_account(*, now_s: float) -> str | None:
    return choose_account(load_account_uses(now_s), open_accounts=load_open_accounts().values(),
                          five_hour_stop_percent=config.FIVE_HOUR_OPEN_STOP_PERCENT, week_stop_percent=config.WEEK_OPEN_STOP_PERCENT)


def load_post_state(post: str, *, now_s: float, reminded_at_s: float | None = None) -> PostState:
    account = load_open_accounts().get(post)
    if account is None:
        return PostState(False, 0.0, False, False, False, None)
    programs = list_programs(post)
    percents = {use.account: use.highest_percent for use in load_account_uses(now_s)}
    return PostState(
        True, compute_idle_s(post, now_s=now_s),
        has_calculation=any(not any(service in program for service in SERVICE_COMMANDS) for program in programs),
        is_waiting=any(WAIT_COMMAND in program for program in programs),
        is_account_full=percents.get(account, 100.0) >= config.WORK_STOP_PERCENT,
        reminded_ago_s=now_s - reminded_at_s if reminded_at_s else None)


def open_conversation(post: str, *, account: str, prompt: str) -> None:
    workspace = config.WORKSPACES_DIR / post
    arguments = [
        "claude", "--model", "opus", "--effort", "high", "--permission-mode", "auto",
        "--autocompact", "150000", "--settings", "/outillage/settings.json", "--name", post,
        *([] if account in config.NO_REMOTE_CONTROL_ACCOUNTS else ["--remote-control", post]),
        "--tools", TOOL_NAMES, "--strict-mcp-config", "--disable-slash-commands",
        "--append-system-prompt", (workspace / "roles" / f"{post}.md").read_text(), prompt,
    ]
    script = Path(f"/tmp/ouvrir_{post}.sh")  # tmux refuses long commands
    script.write_text(f"exec {shlex.join(arguments)}\n")
    environment = {"EQUIPE_POSTE": post, "EQUIPE_COMPTE": account, "CLAUDE_CONFIG_DIR": str(config.ACCOUNTS_DIR / account)}
    done = run("tmux", "new-session", "-d", "-s", post, "-x", "200", "-y", "50", "-c", str(workspace),
               *(part for name, value in environment.items() for part in ("-e", f"{name}={value}")), f"sh {script}")
    if done.returncode:
        raise RuntimeError(f"tmux could not open {post}: {done.stderr.strip()}")
    log_event("conversation_opened", post=post, account=account)


def close_conversation(post: str) -> None:
    run("tmux", "kill-session", "-t", f"={post}")
    log_event("conversation_closed", post=post)


def refresh_workspace(post: str, *, mission_id: str) -> None:
    """A new mission starts from the shared base. Work left by the previous one is kept on a side branch."""
    workspace = config.WORKSPACES_DIR / post
    run("git", "fetch", "--quiet", "origin", cwd=workspace)
    if run("git", "status", "--porcelain", cwd=workspace).stdout or run("git", "log", "--oneline", "origin/main..HEAD", cwd=workspace).stdout:
        run("git", "add", "--all", cwd=workspace)
        run("git", "commit", "--quiet", "-m", f"{post} : travail laissé avant {mission_id}", cwd=workspace)
        run("git", "branch", "--force", f"reste-avant-{mission_id}", cwd=workspace)
        log_event("left_work_kept", post=post, branch=f"reste-avant-{mission_id}")
    done = run("git", "reset", "--hard", "--quiet", "origin/main", cwd=workspace)
    if done.returncode:
        raise RuntimeError(f"{post}: {done.stderr.strip()}")


def build_mission_prompt(post: str, mission: Mission, *, is_restarted: bool) -> str:
    restart = RESTART.format(post=post) if is_restarted else ""
    return f"{format_own_mission(post, mission)}{restart}\n\nLis d'abord ce que ta fiche met dans « À lire »."


def start_mission(post: str, mission: Mission) -> None:
    account = choose_free_account(now_s=time.time())
    if account is None:
        return  # every account is full: the mission waits

    def build(log: Journal) -> list[dict[str, object]]:
        current = log.missions[mission.id]
        return [{"kind": "prise", "id": mission.id, "account": account}] if current.ended_at_s is None else []

    if not save_entries(build):
        return  # cancelled meanwhile
    if mission.start_count == 0:
        refresh_workspace(post, mission_id=mission.id)
    open_conversation(post, account=account, prompt=build_mission_prompt(post, mission, is_restarted=mission.start_count > 0))


def relay(post: str, *, prompt: str, mission: Mission | None) -> None:
    """Goes on from the notes on another account. The work not shared yet stays in the copy of the post."""
    account = choose_free_account(now_s=time.time())
    if account is None:
        return  # every account is full: the conversation stays open and idle
    close_conversation(post)
    save_entries(lambda _: [{"kind": "relais", "post": post, "account": account} | ({"id": mission.id} if mission else {})])
    open_conversation(post, account=account, prompt=prompt)


def send_text(post: str, text: str) -> None:
    run("tmux", "send-keys", "-t", f"={post}:", "-l", text)
    time.sleep(1)
    run("tmux", "send-keys", "-t", f"={post}:", "Enter")


def watch_lead(post: str, *, reminders_s: dict[str, float]) -> None:
    prompt = (config.WORKSPACES_DIR / post / "OBJECTIF.txt").read_text() + LEAD_RESTART
    now_s = time.time()
    state = load_post_state(post, now_s=now_s, reminded_at_s=reminders_s.get(post))
    if is_relay_due(state):
        relay(post, prompt=prompt, mission=None)
    elif is_lead_reminder_due(state):
        reminders_s[post] = now_s
        log_event("reminder_sent", post=post)
        send_text(post, LEAD_REMINDER)
    elif not state.has_conversation and (account := choose_free_account(now_s=time.time())):
        open_conversation(post, account=account, prompt=prompt)


def watch_worker(post: str, *, reminders_s: dict[str, float]) -> None:
    now_s, log = time.time(), build_log(load_entries())
    running = find_current_mission(log, post=post)
    ended_s = [m.ended_at_s for m in log.missions.values() if m.post == post and m.ended_at_s]
    state = load_post_state(post, now_s=now_s, reminded_at_s=reminders_s.get(running.id) if running else None)
    match decide_action(running=running, last_ended_ago_s=now_s - max(ended_s) if ended_s else None, state=state):
        case Action.START:
            start_mission(post, running)
        case Action.RELAY:
            relay(post, prompt=build_mission_prompt(post, running, is_restarted=True), mission=running)
            reminders_s.pop(running.id, None)
        case Action.REMIND:
            reminders_s[running.id] = now_s
            log_event("reminder_sent", post=post, mission=running.id)
            send_text(post, REMINDER)
        case Action.BLOCK:
            save_entries(lambda _: [{"kind": "bloquee", "id": running.id, "post": post, "text": "conversation arrêtée sans résultat ; son travail reste dans le dossier du poste"}])
            log_event("mission_blocked", post=post, mission=running.id)
        case Action.CLOSE:
            close_conversation(post)
        case Action.NONE:
            if running is None and not state.has_conversation and (waiting := find_waiting_missions(log, post=post)):
                start_mission(post, waiting[0])


def take_new_opinions() -> None:
    """What the user pressed on the web page becomes a line of the journal, which wakes the lead up."""
    path = config.REVIEWS_DIR / "avis.jsonl"
    lines = [json.loads(line) for line in path.read_text().splitlines()] if path.exists() else []
    if len(lines) > len(build_log(load_entries()).opinions):
        added = save_entries(lambda log: [{"kind": "avis"} | {name: line[name] for name in ("version", "opinion", "reasons")} for line in lines[len(log.opinions):]])
        log_event("opinions_taken", count=len(added))


def main() -> None:
    posts, reminders_s = sys.argv[1:], {}
    if unknown := [post for post in posts if post not in POSTS]:
        raise SystemExit(f"postes inconnus : {unknown}")
    log_event("watch_started", posts=posts)
    while True:
        try:
            take_new_opinions()
        except Exception as error:
            log_event("opinions_failed", error=f"{type(error).__name__}: {error}")
        for post in posts:
            if (config.STATE_DIR / "pause").exists() or (config.STATE_DIR / f"pause_{post}").exists():
                continue
            try:
                watch_lead(post, reminders_s=reminders_s) if post == LEAD_POST else watch_worker(post, reminders_s=reminders_s)
            except Exception as error:  # one post in trouble must not stop the others
                log_event("post_failed", post=post, error=f"{type(error).__name__}: {error}")
        time.sleep(config.POLL_S)


if __name__ == "__main__":
    main()
