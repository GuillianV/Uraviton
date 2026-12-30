# How full each Claude account is, and which one opens the next conversation. Pure.
from collections import Counter
from collections.abc import Iterable
from dataclasses import dataclass

from outils import config

HOUR_S = 3600
WEEK_HOURS = 7 * 24
SHORTEST_WAIT_HOURS = 1.0  # near its reset an account wins anyway: no need for a score without limit


@dataclass(frozen=True, slots=True)
class AccountUse:
    account: str
    five_hour_percent: float
    week_percent: float
    hours_to_week_reset: float
    hours_to_five_hour_reset: float
    five_hour_limit: float = 100.0  # what the user lends of it

    @property
    def highest_percent(self) -> float:
        """100 once the lent part is used."""
        return 100.0 if self.five_hour_percent >= self.five_hour_limit else max(self.five_hour_percent, self.week_percent)


def parse_window(usage: dict[str, object], *, name: str, now_s: float, length_hours: float) -> tuple[float, float]:
    """Percent used and hours left. Once reset, or never read, the window starts again with nothing used."""
    window = usage.get(name)
    if not isinstance(window, dict) or float(window.get("resets_at", 0)) <= now_s:
        return 0.0, length_hours
    return float(window.get("used_percentage") or 0), (float(window["resets_at"]) - now_s) / HOUR_S


def compute_account_use(*, account: str, usage: dict[str, object], now_s: float) -> AccountUse:
    five_hour_percent, five_hour_left = parse_window(usage, name="five_hour", now_s=now_s, length_hours=5)
    week_percent, week_left = parse_window(usage, name="seven_day", now_s=now_s, length_hours=WEEK_HOURS)
    return AccountUse(account, five_hour_percent, week_percent, week_left, five_hour_left, config.FIVE_HOUR_LIMITS.get(account, 100.0))


def compute_loss_rate(use: AccountUse) -> float:
    """Percent of the week lost per hour if nobody uses this account before its reset."""
    return (100 - use.week_percent) / max(use.hours_to_week_reset, SHORTEST_WAIT_HOURS)


def choose_account(uses: Iterable[AccountUse], *, open_accounts: Iterable[str], five_hour_stop_percent: float, week_stop_percent: float) -> str | None:
    """The account with the most to lose, shared between the conversations already open. None: all of them are full."""
    open_counts = Counter(open_accounts)
    free = [use for use in uses if use.five_hour_percent < min(five_hour_stop_percent, use.five_hour_limit - config.OPEN_MARGIN_PERCENT) and use.week_percent < week_stop_percent]
    return max(free, key=lambda use: (compute_loss_rate(use) / (1 + open_counts[use.account]), use.account)).account if free else None
