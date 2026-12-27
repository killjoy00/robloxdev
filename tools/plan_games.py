"""Validate registered games and select isolated build/publish targets."""
import argparse
import json
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
SLUG = re.compile(r"[a-z][a-z0-9]*(?:-[a-z0-9]+)*\Z")
TEST = re.compile(r"tests/[a-zA-Z0-9_-]+\.luau\Z")
ID = re.compile(r"[1-9][0-9]*\Z")
COMMON = ("tools/", ".github/workflows/", "packages/")

def not_in_a_place(path):
    """Repository files that never end up inside a published place."""
    return (path in ("tools/plan_games.py", "tools/test_plan_games.py", "README.md", "AGENTS.md")
            or path.startswith((".github/workflows/", "docs/")))

def validate(registry, root):
    if not isinstance(registry, dict) or registry.get("schema") != 1:
        raise ValueError("Unsupported games.json schema")
    games = registry.get("games")
    if not isinstance(games, list) or not games:
        raise ValueError("Register at least one game")
    seen, places, universes, stores, matrix = set(), set(), set(), set(), []
    for entry in games:
        if not isinstance(entry, dict):
            raise ValueError("Game must be an object")
        slug = entry.get("id")
        if not isinstance(slug, str) or not SLUG.fullmatch(slug) or slug == "all" or slug in seen:
            raise ValueError(f"Invalid or duplicate game ID: {slug!r}")
        seen.add(slug)
        directory = root / "games" / slug
        if not (directory / "default.project.json").is_file() or not (directory / "src").is_dir():
            raise ValueError(f"Missing project or source for {slug}")
        tests = entry.get("tests")
        if not isinstance(tests, list) or not tests or len(set(tests)) != len(tests):
            raise ValueError(f"Missing or duplicate tests for {slug}")
        if any(not isinstance(t, str) or not TEST.fullmatch(t) or not (directory / t).is_file() for t in tests):
            raise ValueError(f"Invalid or absent test for {slug}")
        namespace = entry.get("save_namespace")
        if not isinstance(namespace, str) or not re.fullmatch(r"[A-Za-z0-9_-]{1,50}", namespace) or namespace in stores:
            raise ValueError(f"Invalid or duplicate save namespace: {slug}")
        stores.add(namespace)
        place, universe = entry.get("place_id"), entry.get("universe_id")
        if (place is None) != (universe is None):
            raise ValueError(f"Place and universe IDs must be configured together: {slug}")
        if place is not None and (not isinstance(place, str) or not ID.fullmatch(place) or place in places):
            raise ValueError(f"Invalid or duplicate place ID: {slug}")
        if universe is not None and (not isinstance(universe, str) or not ID.fullmatch(universe) or universe in universes):
            raise ValueError(f"Invalid or duplicate universe ID: {slug}")
        if place is not None:
            places.add(place)
            universes.add(universe)
        mode = entry.get("publish_mode", "assets")
        if mode not in ("assets", "universe"):
            raise ValueError(f"Invalid publish mode: {slug}")
        auto = entry.get("auto_publish", False)
        if not isinstance(auto, bool) or (auto and place is None):
            raise ValueError(f"Auto publish requires a registered place and universe: {slug}")
        matrix.append({"game": slug, "directory": f"games/{slug}", "tests": tests,
                       "place_id": place or "", "universe_id": universe or "", "publish_mode": mode, "auto_publish": auto})
    folders = {p.name for p in (root / "games").iterdir() if p.is_dir() and (p / "default.project.json").is_file()}
    if folders != seen:
        raise ValueError(f"Every game project must be registered: {folders ^ seen}")
    return matrix

def isolated_registration(previous, current, changed):
    """A pure addition must not republish unrelated registered games."""
    if not changed or not isinstance(previous, dict) or previous.get("schema") != current.get("schema"):
        return None
    old = {g["id"]: g for g in previous["games"]}
    new = {g["id"]: g for g in current["games"]}
    added = set(new) - set(old)
    if not added or any(new.get(k) != v for k, v in old.items()):
        return None
    allowed = {"games.json", "tools/plan_games.py", "tools/test_plan_games.py"}
    for path in filter(None, changed):
        if path in allowed or any(path.startswith(f"games/{g}/") or path.startswith(f".github/workflows/{g}-") for g in added):
            continue
        return None
    return added

def tests_only_registry_edit(previous, current, changed):
    """Updating only game test lists in games.json must not publish unchanged places,
    whether alone or together with the source of the game that gained the test."""
    if not changed or not isinstance(previous, dict) or previous.get("schema") != current.get("schema"):
        return False
    old = {g["id"]: g for g in previous["games"]}
    new = {g["id"]: g for g in current["games"]}
    if set(old) != set(new):
        return False
    changed_tests = False
    for k, old_entry in old.items():
        new_entry = new[k]
        if old_entry == new_entry:
            continue
        if {f: v for f, v in old_entry.items() if f != "tests"} != {f: v for f, v in new_entry.items() if f != "tests"}:
            return False
        changed_tests = True
    if not changed_tests:
        return False
    folders = tuple(f"games/{g}/" for g in new)
    return all(p == "games.json" or not_in_a_place(p) or p.startswith(folders) for p in filter(None, changed))

def isolated_source_release(games, changed, tests_only_registry=False):
    """CI/routing maintenance (alone or accompanying game source changes) can require
    every build, but must not publish an unchanged game's place."""
    if not changed:
        return None
    touched = set()
    saw_maintenance = False
    for path in filter(None, changed):
        game = next((g["game"] for g in games if path.startswith(g["directory"] + "/")), None)
        if game:
            touched.add(game)
        elif not_in_a_place(path) or (tests_only_registry and path == "games.json"):
            saw_maintenance = True
            continue
        else:
            return None
    if touched or saw_maintenance:
        return touched
    return None

def select(games, event, changed=None, game="all", publish=False, registration_only=None, tests_only_registry=False):
    if event not in ("push", "pull_request", "workflow_dispatch"):
        raise ValueError("Unexpected event")
    if game != "all" and game not in {g["game"] for g in games}:
        raise ValueError(f"Unknown game: {game}")
    if publish and (event != "workflow_dispatch" or game == "all"):
        raise ValueError("Manual publication requires exactly one game")
    common = changed is None or any(p in ("games.json", "rokit.toml") or p.startswith(COMMON) for p in changed)
    release_scope = isolated_source_release(games, changed, tests_only_registry=tests_only_registry) if event == "push" else None
    def should_publish(g):
        if event == "workflow_dispatch":
            return publish
        # A missing diff may justify building all, not publishing all.
        return (event == "push" and changed is not None and g["auto_publish"]
                and (release_scope is None or g["game"] in release_scope))
    build = []
    for g in games:
        if event == "push" and registration_only is not None and g["game"] not in registration_only:
            continue
        if event == "workflow_dispatch" and game not in ("all", g["game"]):
            continue
        if event == "push" and not common and not any(p.startswith(g["directory"] + "/") for p in changed):
            continue
        do_publish = should_publish(g)
        if do_publish and not g["place_id"]:
            raise ValueError(f"No publish place configured for {g['game']}")
        build.append(g)
    deploy = [g for g in build if should_publish(g)]
    return build, deploy

def diff(base, head):
    if not base or not re.fullmatch(r"[0-9a-f]{40}", base) or set(base) == {"0"}:
        return None
    if not re.fullmatch(r"[0-9a-f]{40}", head or ""):
        raise ValueError("Invalid head commit")
    try:
        return subprocess.check_output(["git", "diff", "--no-renames", "--name-only", "-z", base, head], cwd=ROOT).decode().split("\0")
    except subprocess.CalledProcessError:
        return None  # Build all, but fail closed for automatic publication.

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--event", required=True)
    parser.add_argument("--base", default="")
    parser.add_argument("--head", default="")
    parser.add_argument("--game", default="all")
    parser.add_argument("--publish", choices=("true", "false"), default="false")
    args = parser.parse_args()
    registry = json.loads((ROOT / "games.json").read_text())
    games = validate(registry, ROOT)
    changed = diff(args.base, args.head) if args.event == "push" else None
    isolated = None
    tests_only = False
    if changed and "games.json" in changed:
        try:
            previous = json.loads(subprocess.check_output(["git", "show", f"{args.base}:games.json"], cwd=ROOT))
            isolated = isolated_registration(previous, registry, changed)
            tests_only = tests_only_registry_edit(previous, registry, changed)
        except (subprocess.CalledProcessError, ValueError, KeyError, TypeError):
            pass
    builds, publishes = select(games, args.event, changed, args.game or "all", args.publish == "true", isolated, tests_only)
    print("builds=" + json.dumps({"include": builds}, separators=(",", ":")))
    print("publishes=" + json.dumps({"include": publishes}, separators=(",", ":")))
    print("has_builds=" + str(bool(builds)).lower())
    print("has_publishes=" + str(bool(publishes)).lower())

if __name__ == "__main__":
    main()
