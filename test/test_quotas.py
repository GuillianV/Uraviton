# Tests of the choice of the Claude account.
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from outils import config
from outils.missions import load_account_uses
from outils.quotas import AccountUse, choose_account, compute_account_use

NOW_S = 1_000_000


def build_usage(*, week: float, hours_left: float, five_hour: float = 0.0) -> dict[str, object]:
    return {"seven_day": {"used_percentage": week, "resets_at": NOW_S + hours_left * 3600}, "five_hour": {"used_percentage": five_hour, "resets_at": NOW_S + 3600}}


def build_use(account: str, *, week: float, hours_left: float, five_hour: float = 0.0) -> AccountUse:
    return compute_account_use(account=account, usage=build_usage(week=week, hours_left=hours_left, five_hour=five_hour), now_s=NOW_S)


def choose(*uses: AccountUse, open_accounts: tuple[str, ...] = ()) -> str | None:
    return choose_account(uses, open_accounts=open_accounts, five_hour_stop_percent=80, week_stop_percent=90)


class QuotasTest(unittest.TestCase):
    def setUp(self) -> None:  # as read on 26 December 2026 at 20:25
        self.uses = [build_use("compte-1", week=80, hours_left=62, five_hour=16), build_use("compte-2", week=24, hours_left=108, five_hour=23),
                     build_use("compte-3", week=4, hours_left=63, five_hour=21)]

    def test_reads_the_windows(self) -> None:
        self.assertEqual((self.uses[0].week_percent, self.uses[0].five_hour_percent, self.uses[0].hours_to_week_reset), (80, 16, 62))
        self.assertEqual(build_use("a", week=20, hours_left=10, five_hour=85).highest_percent, 85)

    def test_most_to_lose_first_then_shared(self) -> None:
        opened: list[str] = []
        for _ in range(7):
            opened.append(choose(*self.uses, open_accounts=tuple(opened)))
        self.assertEqual(opened[:3], ["compte-3", "compte-3", "compte-2"])
        self.assertEqual(sorted(opened), ["compte-1"] + ["compte-2"] * 2 + ["compte-3"] * 4)

    def test_full_accounts_are_left_out(self) -> None:
        full_window, full_week = build_use("a", week=1, hours_left=9, five_hour=80), build_use("b", week=90, hours_left=2)
        self.assertEqual(choose(full_window, full_week, self.uses[0]), "compte-1")
        self.assertIsNone(choose(full_window, full_week))

    def test_the_lent_account_stops_at_its_own_limit(self) -> None:
        limit = config.FIVE_HOUR_LIMITS["compte-4"]
        for five_hour, is_full, is_chosen in ((limit - 11, False, True), (limit - 5, False, False), (limit, True, False)):
            use = compute_account_use(account="compte-4", usage={"five_hour": {"used_percentage": five_hour, "resets_at": 7200}, "seven_day": {"used_percentage": 20, "resets_at": 90000}}, now_s=0)
            self.assertEqual((use.highest_percent >= config.WORK_STOP_PERCENT, choose(use) == "compte-4"), (is_full, is_chosen), five_hour)

    def test_reset_or_unknown_account_is_free(self) -> None:
        for usage in ({}, build_usage(week=95, hours_left=-1)):
            use = compute_account_use(account="a", usage=usage, now_s=NOW_S)
            self.assertEqual((use.week_percent, use.hours_to_week_reset), (0, 168))
            self.assertEqual(choose(use), "a")


class AccountsTest(unittest.TestCase):
    def test_only_signed_in_accounts_of_the_team_are_used(self) -> None:
        folder = Path(self.enterContext(tempfile.TemporaryDirectory()))
        for number in (1, 2, 4):  # the third one is signed out
            (folder / f"compte-{number}").mkdir()
            (folder / f"compte-{number}/.credentials.json").touch()
        (folder / "ferme_compte-2").touch()
        (folder / "compte-1.json").write_text(json.dumps(build_usage(week=40, hours_left=5)))
        with patch.multiple(config, ACCOUNTS_DIR=folder, STATE_DIR=folder, QUOTA_DIR=folder):
            self.assertEqual([(use.account, use.week_percent) for use in load_account_uses(NOW_S)], [("compte-1", 40), ("compte-4", 0)])
