import json
import pathlib
import tempfile
import unittest
import os
import subprocess
import shutil
from plan_games import validate, select, isolated_registration, tests_only_registry_edit, ROOT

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
            self.registry["games"].append({"id": slug, "place_id": place, "universe_id": "10" if place else None,
                                           "publish_mode": "assets", "auto_publish": auto,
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
        # Maintenance-only routing/workflow edits build every game but publish none.
        b, p = select(g, "push", ["tools/plan_games.py"])
        self.assertEqual(len(b), 2); self.assertEqual(p, [])
        b, p = select(g, "push", [".github/workflows/build.yml", "README.md"])
        self.assertEqual(len(b), 2); self.assertEqual(p, [])
        # Shared runtime/package edits still publish opt-in games.
        b, p = select(g, "push", ["packages/runtime/module.luau"])
        self.assertEqual(len(b), 2); self.assertEqual(len(p), 1)
        self.assertEqual(select(g, "push", ["README.md"]), ([], []))
    def test_source_release_with_workflow_changes(self):
        self.registry["games"][1].update(place_id="200", universe_id="20", auto_publish=True)
        g = validate(self.registry, self.root)
        paths = ["games/new-game/src/main.luau", ".github/workflows/build.yml",
                 ".github/workflows/new-game-art.yml", "tools/plan_games.py",
                 "tools/test_plan_games.py", ""]
        b, p = select(g, "push", paths)
        self.assertEqual(len(b), 2)
        self.assertEqual([x["game"] for x in p], ["new-game"])
        b, p = select(g, "push", paths + ["games/star-run/src/main.luau"])
        self.assertEqual(len(p), 2)
        # Runtime shared package changes still affect all auto-publish games.
        b, p = select(g, "push", paths + ["packages/runtime/module.luau"])
        self.assertEqual(len(p), 2)
        # Unknown diff never publishes an unrelated place.
        b, p = select(g, "push", None)
        self.assertEqual(len(b), 2)
        self.assertEqual(p, [])
    def test_actual_orb_release_routing(self):
        games = validate(json.loads((ROOT / "games.json").read_text()), ROOT)
        paths = ["games/orb-rush/src/client/Main.client.luau", ".github/workflows/build.yml",
                 ".github/workflows/orb-rush-environment-art.yml",
                 "tools/plan_games.py", "tools/test_plan_games.py", ""]
        builds, publishes = select(games, "push", paths)
        self.assertEqual(len(builds), len(games))
        self.assertEqual([(x["game"], x["place_id"], x["universe_id"]) for x in publishes],
                         [("orb-rush", "130425295935465", "10780662936")])
    def test_isolated_registration(self):
        previous = {"schema": 1, "games": self.registry["games"][:1]}
        paths = ["games.json", "games/new-game/src/main.luau", ".github/workflows/new-game-publish.yml", "tools/plan_games.py", "tools/test_plan_games.py", ""]
        isolated = isolated_registration(previous, self.registry, paths)
        self.assertEqual(isolated, {"new-game"})
        b, p = select(validate(self.registry, self.root), "push", paths, registration_only=isolated)
        self.assertEqual([x["game"] for x in b], ["new-game"])
        self.assertEqual(p, [])
        self.assertIsNone(isolated_registration(previous, self.registry, paths + ["games/star-run/src/main.luau"]))
        self.assertIsNone(isolated_registration(previous, self.registry, paths + [".github/workflows/build.yml"]))
        changed = json.loads(json.dumps(self.registry))
        changed["games"][0]["auto_publish"] = False
        self.assertIsNone(isolated_registration(previous, changed, paths))
    def test_tests_only_registry_edit(self):
        (self.root / "games/star-run/tests/extra.luau").write_text("print('extra')")
        updated = json.loads(json.dumps(self.registry))
        updated["games"][0]["tests"].append("tests/extra.luau")
        paths = ["games.json", "README.md", "tools/plan_games.py", "tools/test_plan_games.py", ""]
        self.assertTrue(tests_only_registry_edit(self.registry, updated, paths))
        b, p = select(validate(updated, self.root), "push", paths, tests_only_registry=True)
        self.assertEqual(len(b), 2)
        self.assertEqual(p, [])
        updated_place = json.loads(json.dumps(updated))
        updated_place["games"][0]["place_id"] = "999"
        self.assertFalse(tests_only_registry_edit(self.registry, updated_place, paths))
    def test_new_test_with_game_source_publishes_only_that_game(self):
        """A game's own new test must not send every other game out to be published."""
        self.registry["games"][1].update(place_id="200", universe_id="20", auto_publish=True)
        (self.root / "games/new-game/tests/extra.luau").write_text("print('extra')")
        updated = json.loads(json.dumps(self.registry))
        updated["games"][1]["tests"].append("tests/extra.luau")
        paths = ["games.json", "games/new-game/src/main.luau", "games/new-game/tests/extra.luau",
                 "docs/new-game/notes.md", "AGENTS.md", ""]
        def published(registry, changed):
            tests_only = tests_only_registry_edit(self.registry, registry, changed)
            b, p = select(validate(registry, self.root), "push", changed, tests_only_registry=tests_only)
            self.assertEqual(len(b), 2)
            return [x["game"] for x in p]
        self.assertEqual(published(updated, paths), ["new-game"])
        # The same change to a game that is published by hand publishes nothing.
        self.registry["games"][1]["auto_publish"] = updated["games"][1]["auto_publish"] = False
        self.assertEqual(published(updated, paths), [])
        # Shared code, or any other registry change, still reaches every opt-in game.
        self.assertEqual(published(updated, paths + ["packages/runtime/module.luau"]), ["star-run"])
        updated["games"][1]["save_namespace"] = "renamed"
        self.assertEqual(published(updated, paths), ["star-run"])
    def test_manual(self):
        g = validate(self.registry, self.root)
        with self.assertRaises(ValueError): select(g, "workflow_dispatch", game="all", publish=True)
        with self.assertRaises(ValueError): select(g, "workflow_dispatch", game="new-game", publish=True)
        with self.assertRaises(ValueError): select(g, "workflow_dispatch", game="wrong")
        b, p = select(g, "workflow_dispatch", game="star-run", publish=True)
        self.assertEqual(b, p); self.assertEqual(len(p), 1)
    def test_duplicate_place(self):
        self.registry["games"][1].update(place_id="100", universe_id="20")
        with self.assertRaises(ValueError): validate(self.registry, self.root)
    def test_duplicate_universe(self):
        self.registry["games"][1].update(place_id="200", universe_id="10")
        with self.assertRaises(ValueError): validate(self.registry, self.root)
    def test_incomplete_destination(self):
        self.registry["games"][1]["place_id"] = "200"
        with self.assertRaises(ValueError): validate(self.registry, self.root)
    def test_invalid_publish_mode(self):
        self.registry["games"][0]["publish_mode"] = "invalid"
        with self.assertRaises(ValueError): validate(self.registry, self.root)
    def test_registry_supplies_all_destination_values(self):
        self.registry["games"][1].update(place_id="200", universe_id="20", auto_publish=True)
        g = validate(self.registry, self.root)
        b, p = select(g, "push", ["games/new-game/src/main.luau"])
        self.assertEqual(len(b), 1)
        self.assertEqual(b, p)
        self.assertEqual((p[0]["place_id"], p[0]["universe_id"], p[0]["publish_mode"]), ("200", "20", "assets"))
        self.assertNotIn("prefix", p[0])
    def test_unconfigured_auto(self):
        self.registry["games"][1]["auto_publish"] = True
        with self.assertRaises(ValueError): validate(self.registry, self.root)
    def test_duplicate_namespace(self):
        self.registry["games"][1]["save_namespace"] = "star-run"
        with self.assertRaises(ValueError): validate(self.registry, self.root)
    def test_publish_script_guards(self):
        (self.root / "tools").mkdir()
        (self.root / "build").mkdir()
        (self.root / "build/star-run.rbxl").write_bytes(b"test")
        (self.root / "games.json").write_text(json.dumps(self.registry))
        script = self.root / "tools/publish_place.sh"
        shutil.copyfile(ROOT / "tools/publish_place.sh", script)
        subprocess.run(["bash", "-n", str(script)], check=True)
        env = {**os.environ, "GAME_ID": "star-run", "PLACE_FILE": "build/star-run.rbxl",
               "EXPECTED_PLACE_ID": "100", "EXPECTED_UNIVERSE_ID": "10",
               "EXPECTED_PUBLISH_MODE": "assets", "ROBLOX_API_KEY": ""}
        for change, expected in [
            ({"EXPECTED_PLACE_ID": "101"}, "does not match"),
            ({"EXPECTED_UNIVERSE_ID": "11"}, "does not match"),
            ({"EXPECTED_PUBLISH_MODE": "universe"}, "does not match"),
            ({"PLACE_FILE": "build/new-game.rbxl"}, "Artifact path does not match"),
            ({}, "shared ROBLOX_API_KEY"),
        ]:
            result = subprocess.run(["bash", str(script)], cwd=self.root, env={**env, **change}, capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0, result.stderr)
            self.assertIn(expected, result.stdout)
            self.assertNotIn("Publishing through", result.stdout)
    def test_workflow_uses_one_secret(self):
        workflow = (ROOT / ".github/workflows/build.yml").read_text()
        self.assertIn("secrets.ROBLOX_API_KEY", workflow)
        self.assertNotIn("secrets[", workflow)
        self.assertNotIn("vars.", workflow)
        self.assertNotIn("vars[", workflow)
    def test_reserved_slug(self):
        self.registry["games"][1]["id"] = "all"
        with self.assertRaises(ValueError): validate(self.registry, self.root)
    def test_path_escape(self):
        self.registry["games"][1]["tests"] = ["../star-run/tests/run.luau"]
        with self.assertRaises(ValueError): validate(self.registry, self.root)

if __name__ == "__main__":
    unittest.main()
