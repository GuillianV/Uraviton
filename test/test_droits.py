# Tests of the rights on files and of the guard in front of each tool call.
import unittest

from outils.guard_rules import find_denial
from outils.jeu import find_error_lines
from outils.roles import find_write_refusal


def deny(*, tool: str = "Write", used: float = 10, path: str | None = "jeu/bille/bille.gd", post: str = "developpeur", foreign: bool = False, **tool_input: object) -> str | None:
    return find_denial(tool_name=tool, tool_input=tool_input, post=post, used_percent=used, base_path=path, is_foreign=foreign)


class RightsTest(unittest.TestCase):
    def test_each_post_has_its_folders(self) -> None:
        allowed = [("chef", "PLAN.md"), ("niveaux", "jeu/niveaux/n1.json"), ("artiste", "jeu/sons/choc.wav"), ("developpeur", "jeu/bille/bille.gd"), ("testeur", "jeu/essais/robot.gd"),
                   ("testeur", "docs/testeur/v1.md"), ("juge", "docs/juge/n1.md"), ("artiste", "espace/artiste/a.py"), ("textes", "jeu/textes/textes.json"), ("ux", "docs/ux/fin.md"), ("developpeur2", "jeu/bille/bille.gd"), ("developpeur2", "docs/developpeur/a.md"),
                   ("developpeur2", "espace/developpeur2/notes.md"), ("administrateur", "REGLES.md")]
        refused = [("ux", "jeu/interface/fin.gd"), ("developpeur2", "jeu/journal/journal.gd"), ("developpeur2", "espace/developpeur/notes.md"), ("textes", "jeu/interface/fin.gd"), ("juge", "jeu/niveaux/n1.json"), ("chef", "jeu/bille/bille.gd"), ("niveaux", "jeu/principal.tscn"), ("artiste", "docs/niveaux/a.md"), ("developpeur", "jeu/journal/journal.gd"), ("developpeur", "outils/roles.py"),
                   ("developpeur", "PLAN.md"), ("testeur", "jeu/essais/../bille/bille.gd"), ("chef", "REGLES.md"), ("developpeur", "test/test_droits.py")]
        self.assertEqual([find_write_refusal(post=post, path=path) for post, path in allowed], [None] * len(allowed))
        self.assertTrue(all(find_write_refusal(post=post, path=path) for post, path in refused))

    def test_guard(self) -> None:
        self.assertIsNone(deny())
        self.assertIsNone(deny(path=None))
        self.assertIsNone(deny(tool="Bash", path=None, command="godot --version"))
        self.assertIn("privés", deny(tool="Bash", path=None, command="cat /comptes/compte-1/x"))
        self.assertIn("autre poste", deny(path=None, foreign=True))

    def test_a_full_account_only_writes_its_notes(self) -> None:
        self.assertIn("Compte plein", deny(used=92, file_path="/base/developpeur/jeu/bille/bille.gd"))
        self.assertIsNone(deny(used=92, path="espace/developpeur/notes.md", file_path="/base/developpeur/espace/developpeur/notes.md"))

    def test_errors_of_godot(self) -> None:
        output = "Godot\nSCRIPT ERROR: Parse Error: x\n   at: y\nERROR: 2 resources still in use at exit\nERROR: Failed to load\nno ERROR here"
        self.assertEqual(find_error_lines(output), ["SCRIPT ERROR: Parse Error: x", "ERROR: Failed to load"])
