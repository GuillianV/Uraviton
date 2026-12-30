# Owns every setting of the team tools. Only reader of env vars. Pure apart from reading env at call time.
import os
from pathlib import Path

ACCOUNTS_DIR = Path("/comptes")  # one Claude folder per account
ACCOUNTS = ("compte-1", "compte-2", "compte-3", "compte-4")  # the fourth one is the user's work account: lent again on 30 December 2026, up to 80 % of its five hours, closed at the first word
NO_REMOTE_CONTROL_ACCOUNTS = frozenset({"compte-3", "compte-4"})  # as the user asked
WORKSPACES_DIR = Path("/base")  # one clone of the common base per post
SHARED_DIR = Path(os.environ.get("EQUIPE_PARTAGE", "/partage"))
STATE_DIR = SHARED_DIR / "etat"
JOURNAL_PATH = SHARED_DIR / "journal.jsonl"
QUOTA_DIR = SHARED_DIR / "quotas"
RELEASES_DIR = Path("/publie")  # read by the web site
REVIEWS_DIR = Path("/avis")  # written by the web site, read only here

# Quota thresholds, in percent as reported by Claude Code.
FIVE_HOUR_OPEN_STOP_PERCENT = 80  # no new conversation above
WEEK_OPEN_STOP_PERCENT = 90
WORK_STOP_PERCENT = 92  # only the notes above, then another account takes over
RELAY_IDLE_S = 120
FIVE_HOUR_LIMITS = {"compte-4": 78.0}  # the user said 80: a turn already started still uses a little
OPEN_MARGIN_PERCENT = 10  # no new conversation this close to such a limit: it would stop at once

# Between two opinions of the user, so that the team never goes round in circles alone.
MISSION_LIMIT_PER_REVIEW = 30

MAX_SHARED_FILE_BYTES = 5_000_000
POLL_S = 20
CLOSE_GRACE_S = 60  # lets a conversation finish its last sentence
IDLE_REMINDER_S = 20 * 60
CALCULATION_WARN_S = 20 * 60  # the longest useful one, « vivant.py refaire », takes 16 minutes
CALCULATION_STOP_S = 45 * 60
MAX_START_COUNT = 4


def get_account() -> str:
    """The Claude account of this conversation, chosen when it was opened."""
    return os.environ["EQUIPE_COMPTE"]


def get_post() -> str:
    """The post of this conversation, such as « developpeur »."""
    return os.environ["EQUIPE_POSTE"]
