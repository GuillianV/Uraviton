# Tests of the end of the PC link that runs in a post: what travels, what is refused, and the way back to this machine.
import io
import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from outils import pc


class PcTest(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = Path(self.enterContext(tempfile.TemporaryDirectory()))

    def test_a_frame_comes_back_whole(self) -> None:
        self.assertEqual(pc.read_frame(io.BytesIO(pc.pack({"t": "bloc"}, b"\0abc"))), ({"t": "bloc"}, b"\0abc"))

    def test_a_cut_frame_is_an_end(self) -> None:
        with self.assertRaises(EOFError):
            pc.read_frame(io.BytesIO(pc.pack({"t": "bloc"}, b"abc")[:-1]))

    def test_only_the_folders_of_the_team_are_written(self) -> None:
        for path, expected in {"/base/ux/a.png": True, "/tmp/a": True, "/partage/etat/verifies/ab": True, "/partage/journal.jsonl": False, "/tmp/../outillage/x": False, "/avis/avis.jsonl": False}.items():
            self.assertEqual(pc.is_allowed(path), expected, path)

    def test_paths_are_found_in_a_shell_command(self) -> None:
        self.assertEqual(pc.find_named_paths(["S=/tmp/x/s; python a.py sortie=$S jeu=/base/ux/jeu"]), {"/tmp/x/s", "/base/ux/jeu"})

    def test_without_the_pc_the_command_runs_here_and_asks_only_once(self) -> None:
        with mock.patch.object(pc, "SOCKET_PATH", str(self.folder / "absent")), mock.patch.dict(os.environ), mock.patch.object(os, "execvp", side_effect=SystemExit) as run, mock.patch.object(pc.signal, "signal"):
            os.environ.pop(pc.IN_BOX, None)
            with self.assertRaises(SystemExit):
                pc.run_command(["true"])
            run.assert_called_once_with("true", ["true"])
            self.assertTrue(os.environ[pc.IN_BOX])


if __name__ == "__main__":
    unittest.main()
