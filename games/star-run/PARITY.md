# Star/Run Roblox primary parity program

Owner direction, 2026-12-03. Track via [issue #14](https://github.com/killjoy00/robloxdev/issues/14).

| Priority | Scope | Status |
| --- | --- | --- |
| 1 | Boss patterns, phases, regenerated parts, counters | Combat pass |
| 1 | All 60 formations, five shapes | Combat pass |
| 1 | Swarm packs, background battle, maintain action | Combat pass |
| 2 | Six original passive cards | Passive pass |
| 2 | Upgrade rank-5/10 milestones | Passive pass (systems) |
| 3 | Curated drafts, explicit active replacement | Draft pass |
| 4 | Rival captain tactics, portraits, history | Rival pass |
| 5 | Damage dealt/taken and results details | Results pass |
| 6 | Art, animation and environment polish | Combat readability pass; device QA open |
| 6 | Expanded original audio effects | All 27 original assets; device listening QA open |

## Explicit exclusions
- Hangar refunds and resets.
- Achievements.
- Start-world selection.

Other parity gaps (Daily, Endless, Archive, destinations, Codex, difficulty, tutorial, pause/speed, suspend/resume) are secondary, not excluded. Do not advance those ahead of the primary program without owner direction. No broad balance pass. Keep other Roblox games independent. Validate mechanics/reward integrity before publishing; identify actual on-device checks separately.

Native reference: [1.5 TestFlight source](https://github.com/killjoy00/StarRun/tree/80b033c4a84695888494d59818e583f68e88b78e).

## Player experience milestone (#25)

Owner approved six further packages. This first pass implements richer hulls, moving boss weapons, layered impact effects and distant fleet volleys; clearer charge/XP indicators, structured cards, ability countdowns, selectable next goals, recovery and unlock notices; scripted First Flight; and priority audio ducking plus rival/boss soundtrack/phase cues. Device visuals, usability and listening still need verification. Exclusions unchanged.

## Expedition and player-experience II

Owner approved destinations, graphics, combat feel, interface, pause/build inspection/speed, and progression. Eight seeded native destination cards; route effects are run-local and expire on the next warp, with no save-schema change. Workshop after W2 or earlier through eligible discovery/opportunity destinations; one mutation remains the cap. Server-side pause stops simulation time and accepts only 0.5/1/2/3x rates (tutorial unchanged). Build inspection shows actual ranks, engine recipes and damage. Route landmarks, warp banners, bounded background fleets, hull details, selected-tab styling, and save-confirmed upgrade feedback. Actual Roblox rendering, listening and device usability need separate human verification. No excluded features, modes, or broad balance pass.

## Flight continuation

Campaign completion now offers a protected finish, escalating Endless sectors (the existing four-world themes cycle, preserving the loadout; completed sectors bank increasing bonuses), or the Silent Archive after two seed-timed signals in worlds 2–4. The Archive has zero XP/Core rewards, relay patrols, a three-phase Last Custodian with cast-interrupt exposure, and the existing Custodian Core unlock (prior owners grandfathered). Numeric encounter timing/HP is adapted to the Roblox scale. Server-owned versioned graph checkpoints preserve shared pack state and RNG; explicit suspend, transition/30-second autosave, departure and shutdown flushes; resume offers the last confirmed checkpoint. Same-profile owner fencing and atomic reward+checkpoint removal protect stale/repeated settlement. DataStore unavailability retains the last acknowledged save; practice flights do not persist. No new achievement system, start-world selection or refunds/resets. Real-device presentation and live DataStore interruption QA remain separate.
