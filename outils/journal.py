# The missions, questions, releases and opinions, rebuilt from the lines of the shared journal. Pure.
from dataclasses import dataclass, replace

from outils import config
from outils.roles import LEAD_POST

VERDICTS = ("fait", "impossible")
QUICK_PREFIX = "Retouche"  # title of a small mission: one post does it and publishes it alone
STOP_OPINION = "nul"  # the user decides what comes next


@dataclass(frozen=True, slots=True)
class Mission:
    id: str
    post: str
    title: str
    text: str
    given_at_s: float
    taken_at_s: float | None = None
    start_count: int = 0
    account: str | None = None
    relay_count: int = 0  # taken over by another account, which is not a failure
    ended_at_s: float | None = None
    verdict: str | None = None  # None while running; « bloquee » or « annulee » when nobody finished it
    summary: str = ""


@dataclass(frozen=True, slots=True)
class Question:
    id: str
    post: str
    text: str
    asked_at_s: float
    answer: str | None = None


@dataclass(frozen=True, slots=True)
class Release:
    version: int
    note: str
    at_s: float


@dataclass(frozen=True, slots=True)
class Opinion:
    version: int
    opinion: str  # fun, frustrant, nul
    reasons: tuple[str, ...]
    at_s: float


@dataclass(frozen=True, slots=True)
class Journal:
    missions: dict[str, Mission]
    questions: dict[str, Question]
    releases: list[Release]
    opinions: list[Opinion]
    mission_count_since_go: int  # given since the last « go on » of the user: an opinion, or a word through the administrator
    is_stopped: bool


def build_log(entries: list[dict[str, object]]) -> Journal:
    missions: dict[str, Mission] = {}
    questions: dict[str, Question] = {}
    releases: list[Release] = []
    opinions: list[Opinion] = []
    count, is_stopped = 0, False
    for entry in entries:
        at_s = float(entry["at_s"])
        match entry["kind"]:
            case "donnee":
                missions[entry["id"]] = Mission(entry["id"], entry["post"], entry["title"], entry["text"], at_s)
                count += 1
            case "complement":
                known = missions[entry["id"]]
                missions[entry["id"]] = replace(known, text=f"{known.text}\n\nCOMPLÉMENT DU CHEF : {entry['text']}")
            case "prise":
                known = missions[entry["id"]]
                missions[entry["id"]] = replace(known, taken_at_s=known.taken_at_s or at_s, start_count=known.start_count + 1, account=entry["account"])
            case "relais":
                if "id" in entry:  # the lead has no mission
                    known = missions[entry["id"]]
                    missions[entry["id"]] = replace(known, account=entry["account"], relay_count=known.relay_count + 1)
            case "rendue" | "bloquee" | "annulee" as kind:
                verdict = entry["verdict"] if kind == "rendue" else kind
                missions[entry["id"]] = replace(missions[entry["id"]], ended_at_s=at_s, verdict=verdict, summary=entry.get("text", ""))
            case "demande":
                questions[entry["id"]] = Question(entry["id"], entry["post"], entry["text"], at_s)
            case "reponse":
                questions[entry["id"]] = replace(questions[entry["id"]], answer=entry["text"])
            case "publication":
                releases.append(Release(entry["version"], entry["text"], at_s))
            case "avis":
                opinions.append(Opinion(entry["version"], entry["opinion"], tuple(entry["reasons"]), at_s))
                count, is_stopped = 0, entry["opinion"] == STOP_OPINION
            case "accord":  # a word of the user, written by the administrator
                count, is_stopped = 0, False
            case unknown:
                raise ValueError(f"unknown kind of line: {unknown}")
    return Journal(missions, questions, releases, opinions, count, is_stopped)


def find_current_mission(log: Journal, *, post: str) -> Mission | None:
    return next((m for m in log.missions.values() if m.post == post and m.taken_at_s and not m.ended_at_s), None)


def may_publish(log: Journal, *, post: str) -> bool:
    mission = find_current_mission(log, post=post)
    return post == LEAD_POST or (mission is not None and mission.title.startswith(QUICK_PREFIX))


def find_waiting_missions(log: Journal, *, post: str) -> list[Mission]:
    return [m for m in log.missions.values() if m.post == post and not m.taken_at_s and not m.ended_at_s]


def find_give_block(log: Journal) -> str | None:
    """Why no mission may be given now, or None."""
    if log.is_stopped:
        return "l'utilisateur a jugé la dernière version « nul » : c'est lui qui décide de la suite. Écris ton analyse dans PLAN.md, puis « missions attendre »"
    if log.mission_count_since_go >= config.MISSION_LIMIT_PER_REVIEW:
        return f"{config.MISSION_LIMIT_PER_REVIEW} missions données depuis le dernier avis de l'utilisateur : publie ce qui marche, puis « missions attendre »"
    return None


def build_next_id(log: Journal, *, prefix: str) -> str:
    known = log.missions if prefix == "M" else log.questions
    return f"{prefix}{len(known) + 1:03d}"


def is_news_for(entry: dict[str, object], *, post: str, log: Journal) -> bool:
    """Does this line deserve waking the post up?"""
    if post != LEAD_POST:
        return entry["kind"] == "reponse" and log.questions[entry["id"]].post == post
    return entry["kind"] in ("demande", "bloquee", "rendue", "avis", "accord")
