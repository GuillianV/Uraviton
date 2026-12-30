# Tests of what is remembered about a game already checked, with a false godot.
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from outils import config, jeu


class CheckTest(unittest.TestCase):
    def setUp(self) -> None:
        folder = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.game, self.runs, self.broken = folder / "jeu", [], set()
        (self.game / "tests").mkdir(parents=True)
        (self.game / ".godot").mkdir()
        for name in ("a", "b"):
            (self.game / f"tests/{name}.tscn").write_text(name)
        self.enterContext(mock.patch.object(config, "STATE_DIR", folder / "etat"))
        self.enterContext(mock.patch.object(jeu, "run_godot", self.run_godot))

    def run_godot(self, *arguments: str, game_dir: Path, saves_dir: Path) -> tuple[int, str]:
        self.runs.append((arguments[-1], saves_dir))
        return (1, "SCRIPT ERROR: cassé") if arguments[-1] in self.broken else (0, "")

    def check(self) -> tuple[list[str], list[str]]:
        self.runs.clear()
        problems = jeu.find_game_problems(self.game)
        return problems, sorted(name for name, _ in self.runs)

    def test_a_game_which_passed_is_only_imported(self) -> None:
        everything = ["--import", "180", "res://tests/a.tscn", "res://tests/b.tscn"]
        self.assertEqual(self.check(), ([], everything))
        self.assertEqual(len({saves for _, saves in self.runs}), 4)
        (self.game / ".godot/cache").write_text("x")
        self.assertEqual(self.check(), ([], ["--import"]))
        (self.game / "tests/a.tscn").write_text("changé")
        self.assertEqual(self.check(), ([], everything))
        (self.game / "tests/a.tscn").rename(self.game / "c.tscn")
        self.assertEqual(self.check()[1], ["--import", "180", "res://tests/b.tscn"])

    def test_a_failure_is_never_remembered(self) -> None:
        self.broken = {"res://tests/b.tscn"}
        for _ in range(2):
            problems, runs = self.check()
            self.assertEqual((len(problems), len(runs)), (1, 4))
            self.assertIn("SCRIPT ERROR: cassé", problems[0])

    def test_nothing_is_tried_after_a_failed_import(self) -> None:
        self.broken = {"--import"}
        self.assertEqual(self.check()[1], ["--import"])


if __name__ == "__main__":
    unittest.main()
