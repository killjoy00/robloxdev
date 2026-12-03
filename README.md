# Roblox game studio

One repository for multiple independently developed Roblox experiences. Each game has its own Rojo project, Luau source, tests, documentation, artifact and publication target.

## Games

| Game | Project | Experience |
|---|---|---|
| Star/Run | [games/star-run](games/star-run) | [Private playtest](https://www.roblox.com/games/94083437446941) |
| Orb Rush | [games/orb-rush](games/orb-rush) | Build-only; separate experience not yet registered |

## Layout

```
games/
  star-run/
    default.project.json
    src/{client,server,shared}/
    tests/
    README.md
  orb-rush/
    default.project.json
    src/{client,server,shared}/
    tests/
    README.md
packages/                 # optional reusable code, never coupled by default
tools/                    # registry, CI routing, publication
games.json                # explicit game registrations
rokit.toml                # shared pinned build tools
.github/workflows/build.yml
```

## Add a game

1. Create `games/<game-id>/` with its own `default.project.json`, `src/`, `tests/` and README. Use a unique DataStore namespace; the registry records it, and the game's server must use it.
2. Add a unique lower-case hyphenated game ID, unique save namespace, and explicit test paths in `games.json`. Start with `place_id: null` and `auto_publish: false`. No placeholder experience or credential is needed to compile.
3. Create a separate Roblox test experience and scoped Open Cloud key. For `my-game`, configure GitHub secret `MY_GAME_ROBLOX_API_KEY` and variables `MY_GAME_ROBLOX_UNIVERSE_ID`, `MY_GAME_ROBLOX_PLACE_ID` (optional `MY_GAME_ROBLOX_PUBLISH_MODE`). Record the exact place ID in the registry. The pipeline refuses mismatched place IDs, duplicate registered places, and unknown games.
4. Test with a PR or manual build (Actions → Build and publish Roblox games). To publish manually select exactly one game and check publish. Enable auto_publish only when ready.

Star/Run alone retains compatibility with the existing unprefixed Roblox credentials; all other games require their own prefixed credentials. No key belongs in source. Shared changes rebuild all games; game-only pushes build/publish only the affected registered games, with opt-in automatic publication on main. A failed selected build blocks publication. PRs never publish. Audience/visibility settings are not changed.

Star/Run's original DataStore `StarRunProfiles_v1`, experience, universe and place IDs are unchanged. Moving files is not a save migration. See [its README](games/star-run/README.md) for gameplay and status.
