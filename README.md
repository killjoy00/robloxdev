# Roblox game studio

One repository for multiple independently developed Roblox experiences. Each game has its own Rojo project, Luau source, tests, documentation, artifact and publication target.

## Games

| Game | Project | Experience |
|---|---|---|
| Star/Run | [games/star-run](games/star-run) | [Private playtest](https://www.roblox.com/games/94083437446941) |
| Orb Rush | [games/orb-rush](games/orb-rush) | [Roblox playtest](https://www.roblox.com/games/130425295935465) |
| EZ Trivia: Showdown | [games/ez-trivia](games/ez-trivia) | [Roblox playtest](https://www.roblox.com/games/104059448588974) |
| Under Pressure (Deep Trouble) | [games/under-pressure](games/under-pressure) | [Roblox playtest](https://www.roblox.com/games/111700655370661) |
| Princess Power TD | [games/princess-power-td](games/princess-power-td) | Prototype (unregistered place) |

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
2. Add a unique lower-case hyphenated game ID, unique save namespace, and explicit test paths in `games.json`. Start with `place_id: null`, `universe_id: null`, `publish_mode: "assets"`, and `auto_publish: false`. No placeholder experience or credential is needed to compile.
3. Create a separate private Roblox test experience. Copy the Universe ID and start Place ID into that game's entry in `games.json`. These IDs are public resource identifiers, not secrets. The pipeline requires both IDs, rejects duplicate places/universes, and verifies the selected game's artifact and destination before upload.
4. Test with a PR or manual build (Actions → Build and publish Roblox games). To publish manually select exactly one game and check publish. Enable auto_publish only when ready.

### One-time Roblox credential setup

Use one repository secret, `ROBLOX_API_KEY`, for all games. In Roblox Creator Dashboard → API Keys, configure the publishing key with Assets Read and Write and disable Restrict by Experience where available so it covers your future experiences. Update the existing GitHub secret only if the key value changes. If using the optional legacy `universe` publish mode, grant its place-publishing permission too. No per-game GitHub secrets or variables are needed. Old publishing variables are no longer read; they can be removed after verification. Never commit the key itself. Shared credentials rely on main-branch publication checks and the checked-out registry for isolation. No key belongs in source. Shared changes rebuild all games; game-only pushes build/publish only the affected registered games, with opt-in automatic publication on main. A failed selected build blocks publication. PRs never publish. Audience/visibility settings are not changed.

Star/Run's original DataStore `StarRunProfiles_v1`, experience, universe and place IDs are unchanged. Moving files is not a save migration. See [its README](games/star-run/README.md) for gameplay and status.
