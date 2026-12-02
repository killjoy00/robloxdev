# Star/Run: Roblox prototype

A Roblox-native interpretation of [Star/Run](https://github.com/killjoy00/StarRun), not a port of its Godot executable. The first slice is Debris Belt: an automatic space shooter with real enemy waves, telegraphed attacks, active skills, random upgrade drafts, a boss, Core payouts and permanent Hangar purchases.

## Play
The opening 24 seconds use scripted scout, fighter and gunship formations, short contextual ability tips, and distinct shield, hull and blocked-hit feedback. The remainder of combat uses seeded procedural waves.
Launch from the Hangar. Weapons target and fire automatically. Start with Aegis and Nova; draft new active abilities into two open slots, or improve equipped abilities to ranks 4, 7 and 10. Choose one of three upgrades at each level. Four active slots, 23 base abilities and the original cooldown schedule are implemented. Defeat the Harvester or return to the Hangar after destruction. Cores purchase permanent weapon, hull and shield upgrades. Touch controls and keyboard 1–4 are supported. There is no steering. Runs are solo instances of the combat simulation within a shared Roblox server; cooperative play is not implemented.

## Architecture
* Pure Luau simulation in src/shared/Run.luau; server owns time, RNG, health, cooldowns, choices and rewards.
* Server owns profile loading and transactional DataStore updates; client sends only validated action requests. Failed data loads permit a clearly labeled temporary practice session without persistent writes.
* Client renders a local 3D viewport with generated ship geometry and a responsive HUD. No external assets or runtime HTTP required.
* GitHub Actions compiles every Luau file, runs the deterministic simulation tests, and builds a Rojo place artifact. Main-branch pushes publish to the configured test place only after tests pass and the configured IDs/key are present. Pull requests and non-main branches are build-only. Manual runs default to build-only. It updates the existing place only; it does not change audience or make the game public.
* Roblox publishing defaults to the Assets API and verifies the operation actually published a revision. The legacy universe endpoint is available only via ROBLOX_PUBLISH_MODE=universe.
* Required GitHub secret ROBLOX_API_KEY, variables ROBLOX_UNIVERSE_ID and ROBLOX_PLACE_ID. Never put keys in source.

## First playable gates
- [ ] Verify Actions build and place publication.
- [ ] Open private experience on phone; verify HUD, drafts, active abilities, boss and retry.
- [ ] Finish a run, buy a Hangar upgrade, rejoin, verify persistence.
- [ ] Check two simultaneous players cannot affect each other's runs.
- [ ] Tune first-run difficulty and improve effects after real-device playtest.

This is an initial slice, not the full four-world campaign. No Robux purchases, paid boosts, analytics or public launch. Subsequent work: authored boss patterns and stages, ship unlocks, 12 fusions, status-specific late-world interactions, cosmetic rewards and opt-in co-op. No claims of engine testing or human playability until verified in Roblox. Publication is automatic after a successful main-branch build; no public audience settings are changed. Failed purchase retries preserve the same receipt ID to avoid charging twice. A server crash before settlement remains a limitation.

## Ability port and visual pass
All 23 base ability IDs and base cooldowns are sourced from the original StarRun content.json and activate() implementation. The short Roblox Debris Belt uses scaled damage, distances and timings, not exact Godot damage values. Active ranks use 1/4/7/10, with stronger effects and cooldown milestones. New abilities are obtainable while a slot is empty; at four slots the draft offers only owned active upgrades and systems. The 12 fusion abilities, passive links, other automatic weapons, status-specific effects in later worlds, and cross-world balance are not yet ported. Flak targets heavy ordnance; repair/shield abilities do not cleanse late-world statuses that have not been implemented. The generated visual upgrade adds differentiated detailed 3D hulls, animated thrusters, parallax stars, spinning debris, projectile and ability effects, boss arrival and beam cues, wing/guard drones, decoy and mines. FX are bounded and client-only. Automated Luau tests exercise the mechanics of each ability, but Roblox engine/device presentation requires private playtesting.
