# Orb Rush — arcade overhaul

A server-authoritative arcade competition: collect cyan (+1), gold (+3) and purple (+5) orbs, carry 12 points and bank them at the central gold circle. A 3-second arena countdown precedes a 90-second round, with 15-second lobby voting and 8-second podium results. Unbanked points do not score; death or leaving the arena forfeits the current carry. Human slots replace bots between rounds; a late arrival practices in the lobby until the next match.

## Play
- Move with Roblox native controls. Dash with Q, controller X, or the on-screen button; 3-second cooldown. Cyan boost pads and purple jump pads open shortcuts. The server authorizes movement intent and owns pickup and deposit claims.
- Scramble (15 s), compete (45 s), Orb Rush (20 s; higher rare-orb rate), and final bank (10 s; no new orbs). Contested showers announce their location. Deadline checks reject late scoring and equal-distance claims rotate between round slots.
- Neon Stadium, Sky Circuit and Lost Temple are candidate arenas. Vote in the lobby; tied votes rotate. The first no-vote match is Stadium. Raised routes, distinct landmarks, a practice lane and a ceremony stage use authored geometry.
- The lobby includes a practice pickup/bank, career panel and current-server bests. The result podium shows ties, most orbs and largest haul. No global leaderboard, paid advantages or monetization.
- When fewer than six humans join, clearly labeled AI robots fill to six. They physically traverse shared geometry and use the same capacity, pickup and deposit rules. Their target policies account for value, travel time, return time and stuck routes. No free points.
- The existing `OrbRushProfiles_v1` namespace is retained. Legacy `p:<id>` personal bests are read but never rewritten; v2 career records use `career:p:<id>`. This avoids overwrites from old servers during rolling release. Career totals apply once per completed round receipt; failed writes retry and expose status. Leaving mid-round forfeits that round. The bounded receipt list is not an unlimited historical ledger. Studio uses isolated in-memory career data only.
- Audio uses an original adaptive arcade motif and separate cue/music buses over built-in Roblox samples, with a mute toggle. The exact sound availability and audio quality require actual playback verification.

## Automated evidence
The registered `tests/rules.luau` exercises capacity, deposit, loss, ties, deadline cutoffs, stages, orb odds, dash readiness, rotating pickup priority, event timing, bot target rules, tutorial progression, vote rotation, career migration/idempotency and HUD rectangles at nine desktop/tablet/phone viewport sizes. It also runs `tests/balance-sim.luau` (84 seeded complete planar match proxies).
The sim reuses shared gameplay decisions and checks point conservation, score distributions and skill proxy separation. It intentionally excludes real Roblox physics, actual geometry, input latency, humans, pad movement and rendered presentation. It is not a substitute for a playtest or an AI win-rate claim about humans.
CI compiles the Roblox sources and builds the Rojo place. The numerical settings (90 seconds, 12 capacity, 20 studs/s, 54 dash speed, six slots and orb odds) remain initial gameplay hypotheses. Original score units are preserved but legacy bests are not directly comparable to new-round scores.

## Studio acceptance — actual game, not fixtures
1. Download the `orb-rush-place` artifact from the latest successful PR workflow. Extract and open `orb-rush.rbxl` locally in Roblox Studio. Do not publish it or turn on API access to production services. Local Studio profiles are in-memory regardless.
2. Open View → Output. Test → Play (F5) runs one human and five bots. Watch the physical bots collect and bank. Test two and six clients via Test → Server & Clients; include a late join and departure. Confirm the AI does not receive fabricated scores, no bots share local test user IDs, no scoring occurs after the timer, and new players wait safely until the next round.
3. Complete practice (pickup, carry, bank), vote, synchronized countdown, dash (touch/Q/X), speed/jump pads, death, out-of-bounds recovery, contested events, final bank and podium. Play a complete match on each arena. Observe actual score distribution and win rate; explicitly test beginner difficulty.
4. Use Test device emulation for desktop, small phone portrait and landscape and tablet. Press F8 to print `ORB_QA_UI` and `ORB_QA_FRAMES`; phase transitions also print `ORB_QA_PHASE` and completed rounds print `ORB_QA_MATCH`. Inspect actual screenshots separately; HUD audits cannot detect native chat, touch control conflicts, graphical quality or audio playback.
5. Verify bank/collection/trail/ceremony effects, visible 3D routes and sign sightlines. Listen for distinct cues, escalation and mute; record any unavailable sound assets. Confirm native controls and camera are unobstructed. Repeat on a physical phone and controller.
6. Before publication, verify legacy and new career persistence in a separately authorized non-production environment. Do not enable Studio access to live profiles for a local test. Movement checks are a baseline, not a full anti-cheat solution.

## Release gates
Build and proxy tests are not a runtime PASS. Record the exact candidate SHA, Studio/local logs, devices, screenshots, match results and audio verdict. Do not claim actual mobile, bot balance or production persistence acceptance from CI. Main auto-publishes; keep the candidate draft until the actual-client gate is satisfied or the owner explicitly accepts publishing a playtest candidate.

## Deployment
Universe ID `10780662936`, start place `130425295935465`, existing save namespace and shared publishing key remain unchanged. [Open Orb Rush](https://www.roblox.com/games/130425295935465).
