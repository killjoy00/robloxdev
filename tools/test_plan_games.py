import json
import pathlib
import tempfile
import unittest
from plan_games import validate, select, ROOT

class WorkspaceTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = pathlib.Path(self.temp.name)
        self.registry = {"schema": 1, "games": []}
        for slug, place, auto in [("star-run", "100", True), ("new-game", None, False)]:
            p = self.root / "games" / slug
            (p / "src").mkdir(parents=True)
            (p / "tests").mkdir()
            (p / "default.project.json").write_text("{}")
            (p / "tests/run.luau").write_text("print('ok')")
            self.registry["games"].append({"id": slug, "place_id": place, "auto_publish": auto,
                                           "save_namespace": slug, "tests": ["tests/run.luau"]})
    def test_live_registry(self):
        g = validate(json.loads((ROOT / "games.json").read_text()), ROOT)
        self.assertIn("star-run", [x["game"] for x in g])
    def test_isolation(self):
        g = validate(self.registry, self.root)
        b, p = select(g, "push", ["games/new-game/src/main.luau"])
        self.assertEqual([x["game"] for x in b], ["new-game"])
        self.assertEqual(p, [])
        b, p = select(g, "push", ["games/star-run/src/main.luau"])
        self.assertEqual([x["game"] for x in p], ["star-run"])
        b, p = select(g, "pull_request")
        self.assertEqual(len(b), 2); self.assertEqual(p, [])
        b, p = select(g, "push", ["tools/plan_games.py"])
        self.assertEqual(len(b), 2); self.assertEqual(len(p), 1)
        self.assertEqual(select(g, "push", ["README.md"]), ([], []))
    def test_manual(self):
        g = validate(self.registry, self.root)
        with self.assertRaises(ValueError): select(g, "workflow_dispatch", game="all", publish=True)
        with self.assertRaises(ValueError): select(g, "workflow_dispatch", game="new-game", publish=True)
        with self.assertRaises(ValueError): select(g, "workflow_dispatch", game="wrong")
        b, p = select(g, "workflow_dispatch", game="star-run", publish=True)
        self.assertEqual(b, p); self.assertEqual(len(p), 1)
    def test_duplicate_place(self):
        self.registry["games"][1]["place_id"] = "100"
        with self.assertRaises(ValueError): validate(self.registry, self.root)
    def test_unconfigured_auto(self):
        self.registry["games"][1]["auto_publish"] = True
        with self.assertRaises(ValueError): validate(self.registry, self.root)
    def test_duplicate_namespace(self):
        self.registry["games"][1]["save_namespace"] = "star-run"
        with self.assertRaises(ValueError): validate(self.registry, self.root)
    def test_path_escape(self):
        self.registry["games"][1]["tests"] = ["../star-run/tests/run.luau"]
        with self.assertRaises(ValueError): validate(self.registry, self.root)

if __name__ == "__main__":
    unittest.main()
