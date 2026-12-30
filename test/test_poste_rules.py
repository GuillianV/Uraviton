# Tests of the watchman's decisions.
import unittest

from outils.journal import Mission
from outils.poste_rules import Action, CalculationAction, PostState, decide_action, decide_calculation, is_lead_reminder_due

RUNNING = Mission("M001", "testeur", "robot", "", 0.0, 1.0, 1)


def decide(*, running: Mission | None = RUNNING, ended: float | None = None, is_open: bool = True, idle: float = 0, calculation: bool = False, waiting: bool = False,
           full: bool = False, reminded: float | None = None) -> Action:
    return decide_action(running=running, last_ended_ago_s=ended, state=PostState(is_open, idle, calculation, waiting, full, reminded))


class PosteRulesTest(unittest.TestCase):
    def test_opens_a_missing_conversation_then_gives_up(self) -> None:
        self.assertEqual(decide(is_open=False), Action.START)
        self.assertEqual(decide(is_open=False, running=Mission("M001", "testeur", "", "", 0.0, start_count=4)), Action.BLOCK)

    def test_leaves_work_and_calculations_alone(self) -> None:
        self.assertEqual(decide(idle=1199), Action.NONE)
        self.assertEqual(decide(idle=9999, calculation=True), Action.NONE)
        self.assertEqual(decide(idle=9999, waiting=True), Action.NONE)

    def test_reminds_once_then_blocks(self) -> None:
        self.assertEqual(decide(idle=1200), Action.REMIND)
        self.assertEqual(decide(idle=1300, reminded=100), Action.NONE)
        self.assertEqual(decide(idle=2400, reminded=1200), Action.BLOCK)

    def test_reminds_the_lead_only_when_he_can_work(self) -> None:
        def is_due(*, is_open: bool = True, idle: float = 1200, calculation: bool = False, waiting: bool = False, full: bool = False, reminded: float | None = None) -> bool:
            return is_lead_reminder_due(PostState(is_open, idle, calculation, waiting, full, reminded))

        self.assertTrue(is_due())
        self.assertTrue(is_due(idle=9999, reminded=1200))
        for blocked in (is_due(is_open=False), is_due(idle=1199), is_due(calculation=True), is_due(waiting=True), is_due(full=True), is_due(reminded=1199)):
            self.assertFalse(blocked)

    def test_a_long_calculation_is_warned_then_stopped(self) -> None:
        self.assertEqual(decide_calculation(age_s=1199, is_warned=False), CalculationAction.NONE)
        self.assertEqual(decide_calculation(age_s=1200, is_warned=False), CalculationAction.WARN)
        self.assertEqual(decide_calculation(age_s=2699, is_warned=True), CalculationAction.NONE)
        self.assertEqual(decide_calculation(age_s=2700, is_warned=True), CalculationAction.STOP)
        self.assertEqual(decide_calculation(age_s=9999, is_warned=False), CalculationAction.WARN)

    def test_closes_after_a_grace(self) -> None:
        self.assertEqual(decide(running=None, ended=10), Action.NONE)
        self.assertEqual(decide(running=None, ended=60), Action.CLOSE)
        self.assertEqual(decide(running=None, ended=60, is_open=False), Action.NONE)

    def test_a_full_account_hands_over_once_quiet(self) -> None:
        self.assertEqual(decide(full=True, idle=119), Action.NONE)
        self.assertEqual(decide(full=True, idle=9999, calculation=True), Action.NONE)
        self.assertEqual(decide(full=True, idle=120), Action.RELAY)
        self.assertEqual(decide(full=True, idle=120, waiting=True), Action.RELAY)
        self.assertEqual(decide(full=True, idle=9999, reminded=9999), Action.RELAY)
        self.assertEqual(decide(full=True, idle=120, running=None, ended=10), Action.NONE)


if __name__ == "__main__":
    unittest.main()
