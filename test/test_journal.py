# Tests of the missions, releases and opinions rebuilt from the shared journal.
import unittest

from outils import config
from outils.journal import build_log, build_next_id, find_current_mission, find_give_block, find_waiting_missions, is_news_for, may_publish

GIVEN = {"kind": "donnee", "id": "M001", "post": "testeur", "title": "robot", "text": "jouer", "at_s": 10}
TAKEN = {"kind": "prise", "id": "M001", "account": "compte-1", "at_s": 20}
ENDED = {"kind": "rendue", "id": "M001", "post": "testeur", "verdict": "fait", "text": "3 défauts", "at_s": 30}
OPINION = {"kind": "avis", "version": 1, "opinion": "fun", "reasons": ["la bille"], "at_s": 40}


class JournalTest(unittest.TestCase):
    def test_life_of_a_mission(self) -> None:
        self.assertEqual([m.id for m in find_waiting_missions(build_log([GIVEN]), post="testeur")], ["M001"])
        self.assertIsNone(find_current_mission(build_log([GIVEN]), post="testeur"))
        log = build_log([GIVEN, TAKEN, TAKEN | {"at_s": 25}])
        self.assertEqual((find_current_mission(log, post="testeur").start_count, find_waiting_missions(log, post="testeur")), (2, []))
        self.assertIsNone(find_current_mission(log, post="artiste"))
        self.assertIsNone(find_current_mission(build_log([GIVEN, TAKEN, ENDED]), post="testeur"))

    def test_a_relay_is_not_a_new_start(self) -> None:
        relay = {"kind": "relais", "id": "M001", "account": "compte-2", "at_s": 25}
        mission = build_log([GIVEN, TAKEN, relay, {"kind": "relais", "post": "chef", "account": "compte-1", "at_s": 26}]).missions["M001"]
        self.assertEqual((mission.start_count, mission.relay_count, mission.account), (1, 1, "compte-2"))

    def test_the_team_stops_without_a_new_opinion(self) -> None:
        many = [GIVEN | {"id": f"M{n:03d}"} for n in range(config.MISSION_LIMIT_PER_REVIEW)]
        self.assertIsNone(find_give_block(build_log(many[:-1])))
        self.assertIn("publie", find_give_block(build_log(many)))
        self.assertIsNone(find_give_block(build_log([*many, OPINION])))

    def test_after_a_bad_opinion_only_the_user_starts_again(self) -> None:
        bad = OPINION | {"opinion": "nul"}
        self.assertIn("utilisateur", find_give_block(build_log([GIVEN, bad])))
        self.assertIsNone(find_give_block(build_log([bad, {"kind": "accord", "text": "on continue", "at_s": 50}])))

    def test_news(self) -> None:
        question = {"kind": "demande", "id": "D001", "post": "testeur", "text": "?", "at_s": 21}
        answer = {"kind": "reponse", "id": "D001", "text": "oui", "at_s": 22}
        log = build_log([GIVEN, TAKEN, question, answer, ENDED, OPINION])
        self.assertEqual([is_news_for(e, post="chef", log=log) for e in (GIVEN, TAKEN, question, answer, ENDED, OPINION)], [False, False, True, False, True, True])
        self.assertEqual([is_news_for(answer, post=post, log=log) for post in ("testeur", "artiste")], [True, False])
        self.assertEqual((build_next_id(log, prefix="M"), build_next_id(log, prefix="D")), ("M002", "D002"))

    def test_a_small_mission_is_published_by_its_own_post(self) -> None:
        quick = GIVEN | {"title": "Retouche : un bonk"}
        self.assertEqual([may_publish(build_log(entries), post="testeur") for entries in ([], [GIVEN, TAKEN], [quick], [quick, TAKEN], [quick, TAKEN, ENDED])], [False, False, False, True, False])
        self.assertEqual([may_publish(build_log([quick, TAKEN]), post=post) for post in ("chef", "artiste")], [True, False])

    def test_unknown_line_stops(self) -> None:
        with self.assertRaises(ValueError):
            build_log([{"kind": "autre", "at_s": 1}])
