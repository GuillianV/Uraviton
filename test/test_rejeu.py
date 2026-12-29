# Tests of the plays recorded on the phone.
import unittest

from outils.rejeu import build_recording, describe_session


class ReplayTest(unittest.TestCase):
    def test_traces_become_one_play_in_order(self) -> None:
        late, early = ({"poses": [t, *[0] * 10], "gestes": [t, *[0] * 6, t + 0.1, *[0] * 6]} for t in (2.0, 1.0))
        recording = build_recording([late, early], start_s=1.5)
        self.assertEqual(([row[0] for row in recording["poses"]], [row[0] for row in recording["gestes"]], recording["de"]), ([1.0, 2.0], [1.0, 1.1, 2.0, 2.1], 1.5))

    def test_a_session_in_words(self) -> None:
        events = [{"kind": "chute", "t": 12.2, "niveau": 1, "version": 2}, {"kind": "moment_penible", "t": 14, "version": 2}]
        text = describe_session("abc", events=events, traces=[{"t": 31}], opinions=[{"opinion": "frustrant", "reasons": ["la caméra"], "words": "ça tourne", "settings": {"push": 0.05}}])
        self.assertEqual(text.splitlines(), ["abc v002 : 31 s de jeu, 1 chute", "  à 12 s : chute (niveau 1)", "  à 14 s : PÉNIBLE", "  avis : FRUSTRANT la caméra « ça tourne »", '  RÉGLAGES CHOISIS : {"push": 0.05}'])
