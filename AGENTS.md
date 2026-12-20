# Roblox development agent instructions

Applies to every game under this repository. Read the assigned game's README, QA/LIVE-QA documents (where present), active issue/PR and latest CI before changing it. Preserve existing ownership, branches, completed work and game-specific constraints.

## Source of truth and scope

- GitHub is the authoritative source of Luau, Rojo projects, tests and release configuration. Keep each game independent; `games.json` is the canonical mapping of game IDs, place/universe IDs, save namespaces and publishing policy.
- Work only on the assigned game unless the owner explicitly assigns shared infrastructure. Do not overwrite other agents' changes or restart completed work. Use reviewable PRs and the existing game-aware CI/build and publishing process.
- Read the current registry and release controls before publication. PRs are build-only; main may automatically publish registered opt-in games. Do not treat merging a game PR as harmless when it can trigger publication. Preserve the existing manual-only gates and verify the actual destination, revision and release receipt. Do not save/publish from Studio to bypass those controls.

## Roblox Studio MCP: required when available

The owner has configured a Roblox Studio MCP connection in ChatGPT through a secure tunnel to their Windows Studio installation. One tunnel can serve multiple Studio windows. **Standing owner direction (2026-12-11): develop and test the changes directly in the assigned, already-open Studio place.** GitHub remains the authoritative source of truth and CI remains required. Do not make the owner download/open a Rojo artifact merely to test changes that can be synchronized directly through MCP. Tool availability and connection state vary by session.

1. Discover the Roblox Studio plugin/tools and call `list_roblox_studios` to verify live connectivity. Select the assigned place by its registered identity, not the first result, a remembered Studio ID or a similar display name. Check `get_studio_state` before actions. Discover and load applicable Roblox-provided guidance with `list_roblox_skills` and `get_roblox_skill` (e.g. device simulator, debugging, scene analysis, profiling, or permissions).
2. Confirm whether the selected instance is cloud-backed or a local build, its play/edit state, and the exact source revision where known. A place ID alone does not establish a Git SHA or published revision. Do not claim revision-specific acceptance without provenance.
3. Synchronize the current assigned Studio place to the exact reviewed Git source before testing, or implement directly in Studio and immediately mirror the changes into the assigned branch. Inspect the Rojo mapping, inventory scripts/instances, compare current source with known baseline and intended candidate, preserve unrelated/unknown edits, create missing mapped modules, and verify changed source by readback (prefer exact full-source comparison). Record the source SHA, Studio place ID/version and verification scope. For generated assets or structural changes that cannot safely be synchronized, use an isolated artifact only when necessary. Verify that practice/no-save mode excludes production profile writes, purchases, analytics and cross-server effects before starting play. Never enable production API access to make a test pass or request credentials, API keys, cookies or tunnel secrets.
4. Inability to open a downloaded local artifact is not a blocker when the assigned place is already open and its scripts/instances can be safely synchronized. Use direct Studio MCP edits and readback first. Request owner action only for an actual unresolved permission, safety, connection, source conflict or unsupported asset/structural operation. Do not assume a remote artifact is on the owner's computer or repeat tunnel installation.
5. Use actual Studio playtests for relevant substantive changes: launch and stop play; inspect real client/server state and logs; use normal keyboard/mouse/character input; capture rendered screens at meaningful steps. Check the changed mechanic, expected result, and relevant regression cases. Fix verified defects in source, rebuild, and repeat on the new revision. Do not substitute direct state mutation, forced outcomes, or synthetic screenshots for normal-player acceptance; label isolated harness/fixture tests explicitly.
6. For presentation work, inspect actual scenes, camera, animations, HUD, text, native Roblox overlays, menus, feedback and transitions. For UI/input changes, exercise desktop and relevant simulated mobile form factors/orientations, touch/gamepad where applicable, and edge cases. Use profiling/scene analysis/network simulation when relevant. Consider native asset generation only where useful and compatible with reproducible source, rights, moderation, asset permissions and budget.
7. If a capture shows a blank/white 3D viewport, missing world geometry or stale UI, compare runtime state, logs and repeated captures; distinguish an engine/camera problem from a capture limitation. Do not claim visual success from an unreadable capture. Do not infer that a defect in an unpinned Studio copy affects current production. A compile pass is not evidence of rendered presentation or working gameplay.

## Safety and coordination

- One agent owns an assigned game and its Studio session at a time. Before playtesting or modifying, verify the selected instance and coordinate with any existing owner through the active issue/PR or agreed handoff. Record active test ownership and release it when done. Do not stop someone else's playtest or use another project's window.
- Serialize tests that need the shared physical desktop, focus, keyboard/mouse, or recorder unless isolation has actually been verified. Coordinate lengthy tests and do not leave a window in play mode after completing a session you started; restore temporary test/device settings where applicable.
- Cloud-backed places may autosave unpublished edits in Team Create. The owner explicitly authorizes scoped direct edits to the assigned open Studio place for implementation and testing, with verified isolation from production data and careful conflict checks. Never use this as permission to publish, alter unrelated places, or enable production API access. Inspect persistence behavior before starting play, including join and leave hooks. If practice/no-save safeguards are missing or uncertain, repair and verify them before playing, or use a safe isolated build. Disclose possible unpublished cloud draft/autosave effects; do not silently create a saved place revision or bypass existing release gates.
- Keep the open Studio working copy and the assigned Git branch aligned. Integrate reproducible approved changes into the relevant Rojo/source files, including asset references and required metadata, verify CI and Studio readback, and retest the actual updated place. Do not leave untracked Studio changes as the implementation. Never silently save or publish a cloud-backed experiment.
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
| Princess Power TD (private test, `auto_publish` off) | `games/princess-power-td` | 121951768917956 |

Update these examples if registry identities change; the registry always controls. Start with the assigned game's existing acceptance checklist, then exercise the specific feature under development.
