# Orb Rush — arcade overhaul
A server-authoritative arcade competition: collect cyan (+1), gold (+3) and purple (+5) orbs, carry 12 points and bank them at the central gold circle. A 3-second arena countdown precedes a 90-second round, with 15-second lobby voting and 8-second podium results. Unbanked points do not score; death or leaving the arena forfeits the current carry. Human slots replace bots between rounds; a late arrival practices in the lobby until the next match.

## Play
- Move with Roblox native controls. Dash with Q, controller X, or the on-screen button; 3-second cooldown. Cyan boost pads and purple jump pads open shortcuts.
- Scramble (15 s), compete (45 s), Orb Rush (20 s; higher rare-orb rate), and final bank (10 s; no new orbs). Contested showers announce their location.
- Neon Stadium, Sky Circuit and Lost Temple are candidate arenas. Vote in the lobby; tied votes rotate. The first no-vote match is Stadium.
- The lobby includes a practice pickup/bank, career panel and current-server bests. The result podium shows ties, most orbs and largest haul. No global leaderboard, paid advantages or monetization.
- When fewer than six humans join, clearly labeled AI robots fill to six. They physically traverse shared geometry and use the same capacity, pickup and deposit rules. No free points.
- Existing numeric personal bests in `OrbRushProfiles_v1` migrate in place to v2 profiles. Career totals apply once per completed round receipt; failed writes retry and expose status. Leaving mid-round forfeits that round. The bounded receipt list is not an unlimited historical ledger.
- Audio uses a built-in pitched pulse/chime sequence with a mute toggle; this is an adaptive placeholder, not a licensed or composed soundtrack.

## Acceptance gates
The initial numerical choices (90 seconds, 12 capacity, 20 studs/s, 54 dash speed, six slots and orb odds) are hypotheses, not playtested balance. The original score unit is preserved, but bests across versions are not directly comparable because match duration and supply changed.

Automated registered test: `tests/rules.luau` exercises capacity, deposit, death loss, ties, stage boundaries, orb odds, dash readiness, voting and profile migration/idempotency. CI compiles the Roblox sources and builds the Rojo place. Those checks cannot establish Studio physics, network ownership behavior, rendering, audio availability or real player enjoyment.

Before merging to auto-publishing main, verify in Studio:
1. One human + five bots, two human clients, six human clients; bots move visibly, obtain real pickups, deposit and are beatable without being trivial. Compare score distributions by map and participant count.
2. Practice flow, vote and tie resolution, synchronized 3-second countdown, fair spawns, late join, death, out-of-bounds recovery, contested events, final bank and podium. Test dash on touch/keyboard/controller; test speed/jump pads and elevated decks.
3. Complete full matches on each map; inspect spawn distribution, paths, bottlenecks and navigation. Adjust capacity, duration, speed, pad strength and orb odds after observing matches. Check whether extra arenas deserve retention.
4. Phone portrait/landscape and desktop: readable HUD and long names, safe areas, visible arena, unobstructed native controls, event arrows, camera, vote buttons and career panel. Check pickup/trail, banking/podium particles and adaptive audio actually play.
5. Verify persistence with authorized DataStore access (legacy numeric best, new profile, retry and reconnect), latency and malicious movement rejection. Movement checks are a baseline, not a full anti-cheat solution.

## Deployment
Universe ID `10780662936`, start place `130425295935465`, existing save namespace and shared publishing key remain unchanged. The registry has auto-publish enabled on main; this candidate should be reviewed and playtested before merge. [Open Orb Rush](https://www.roblox.com/games/130425295935465).
