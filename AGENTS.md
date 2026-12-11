# Roblox development agent instructions

Applies to every game under this repository. Read the assigned game's README, QA/LIVE-QA documents (where present), active issue/PR and latest CI before changing it. Preserve existing ownership, branches, completed work and game-specific constraints.

## Source of truth and scope

- GitHub is the authoritative source of Luau, Rojo projects, tests and release configuration. Keep each game independent; `games.json` is the canonical mapping of game IDs, place/universe IDs, save namespaces and publishing policy.
- Work only on the assigned game unless the owner explicitly assigns shared infrastructure. Do not overwrite other agents' changes or restart completed work. Use reviewable PRs and the existing game-aware CI/build and publishing process.
- Read the current registry and release controls before publication. PRs are build-only; main may automatically publish registered opt-in games. Do not treat merging a game PR as harmless when it can trigger publication. Preserve the existing manual-only gates and verify the actual destination, revision and release receipt. Do not save/publish from Studio to bypass those controls.

## Roblox Studio MCP: required when available

The owner has configured a Roblox Studio MCP connection in ChatGPT through a secure tunnel to their Windows Studio installation. One tunnel can serve multiple Studio windows. This is an additional development/QA surface, not a replacement for GitHub or CI. Tool availability and connection state vary by session.

1. Discover the Roblox Studio plugin/tools and call `list_roblox_studios` to verify live connectivity. Select the assigned place by its registered identity, not the first result, a remembered Studio ID or a similar display name. Check `get_studio_state` before actions. Discover and load applicable Roblox-provided guidance with `list_roblox_skills` and `get_roblox_skill` (e.g. device simulator, debugging, scene analysis, profiling, or permissions).
2. Confirm whether the selected instance is cloud-backed or a local build, its play/edit state, and the exact source revision where known. A place ID alone does not establish a Git SHA or published revision. Do not claim revision-specific acceptance without provenance.
3. Prefer the exact successful PR/main Rojo artifact, extracted as a local-only .rbxl/.rbxlx with the source SHA, build/run ID and file hash recorded. Follow the game's local QA preparation instructions and verify that profile writes, monetization, telemetry and cross-server operations cannot touch production. A local filename or Studio mode alone is not proof of isolation. Never enable production API access to make a test pass. Do not ask the owner for credentials, API keys, tunnel secrets or session cookies.
4. If the available MCP tools cannot open local files, switch places, retrieve artifacts or export captures, say so accurately and request only the necessary owner action (e.g. open an identified build). Do not assume a remote GitHub artifact is already on the owner's computer. Continue independent work rather than waiting for the owner or repeating tunnel installation.
5. Use actual Studio playtests for relevant substantive changes: launch and stop play; inspect real client/server state and logs; use normal keyboard/mouse/character input; capture rendered screens at meaningful steps. Check the changed mechanic, expected result, and relevant regression cases. Fix verified defects in source, rebuild, and repeat on the new revision. Do not substitute direct state mutation, forced outcomes, or synthetic screenshots for normal-player acceptance; label isolated harness/fixture tests explicitly.
6. For presentation work, inspect actual scenes, camera, animations, HUD, text, native Roblox overlays, menus, feedback and transitions. For UI/input changes, exercise desktop and relevant simulated mobile form factors/orientations, touch/gamepad where applicable, and edge cases. Use profiling/scene analysis/network simulation when relevant. Consider native asset generation only where useful and compatible with reproducible source, rights, moderation, asset permissions and budget.
7. If a capture shows a blank/white 3D viewport, missing world geometry or stale UI, compare runtime state, logs and repeated captures; distinguish an engine/camera problem from a capture limitation. Do not claim visual success from an unreadable capture. Do not infer that a defect in an unpinned Studio copy affects current production. A compile pass is not evidence of rendered presentation or working gameplay.

## Safety and coordination

- One agent owns an assigned game and its Studio session at a time. Before playtesting or modifying, verify the selected instance and coordinate with any existing owner through the active issue/PR or agreed handoff. Record active test ownership and release it when done. Do not stop someone else's playtest or use another project's window.
- Serialize tests that need the shared physical desktop, focus, keyboard/mouse, or recorder unless isolation has actually been verified. Coordinate lengthy tests and do not leave a window in play mode after completing a session you started; restore temporary test/device settings where applicable.
- Cloud-backed places may autosave in Team Create. Prefer read-only inspection of them; no direct editing, save, asset insertion, or playtest with possible production data writes without explicit safe authorization and verified safeguards. Inspect persistence behavior before starting play, including join and leave hooks. Some games already have Studio-only practice/no-save paths; others do not. Use a proven isolated build when uncertain.
- Studio experiments may be useful for design and diagnosis, but integrate reproducible approved changes into the relevant Rojo/source files, including asset references and required metadata, and verify the rebuilt artifact. Do not leave untracked Studio changes as the implementation. Never silently save or publish a cloud-backed experiment.
- Do not alter live data, permissions, secrets, monetization, audience, moderation or production services; spend Robux; or upload/publish assets/places outside existing explicit authorization. Use least privilege. Keep production publishing under the established repo release workflow. Respect Roblox MCP capability and permission gates; never bypass them through a playtest or another API.
- If Studio or the tunnel is unavailable, report the exact failed discovery/call, affected acceptance scope and smallest recovery action. Continue useful repository work. Do not assert an inaccessible connection worked or claim the owner must reinstall it.

## Acceptance and closeout

For substantive changes, complete the relevant automated tests, Luau compilation and Rojo build through existing CI, plus in-engine acceptance when the connection and isolated build permit it. Record in the PR or tracking issue:

- exact tested source SHA/build artifact and target Studio instance/place or local filename, with provenance and isolation status;
- what was exercised through actual player input, captured evidence (screenshots/logs or recordings where available), runtime results, and defects found/fixed/retested;
- desktop/mobile/device/controller coverage where relevant; distinguish simulator from physical-device testing and Studio from published-client/multiplayer testing;
- CI results, remaining limitations, unresolved bugs and any owner action required.

Actual game-engine acceptance is expected whenever it is feasible, not routinely deferred to the owner. If visual/gameplay testing cannot be completed, explicitly mark it unverified/blocked and explain why; do not describe the change as fully accepted. Do not claim multiplayer, production storage, live publication, media authenticity, or performance success from offline simulations or compilation. Preserve all existing game-specific acceptance and release gates.

## Studio smoke-test targets

Use the registered IDs in `games.json` rather than hard-coded session IDs. Current targets:

| Game | Directory | Start place |
| --- | --- | --- |
| Deep Trouble | `games/under-pressure` | 111700655370661 |
| EZ Trivia: Showdown | `games/ez-trivia` | 104059448588974 |
| Star/Run | `games/star-run` | 94083437446941 |
| Orb Rush | `games/orb-rush` | 130425295935465 |

Update these examples if registry identities change; the registry always controls. Start with the assigned game's existing acceptance checklist, then exercise the specific feature under development.
