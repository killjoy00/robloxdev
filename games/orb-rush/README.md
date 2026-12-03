# Orb Rush

A first playable multiplayer Roblox collection arena. Run around the neon arena, collect cyan (1), gold (3) and purple (5) orbs, carry up to 12 points, and deposit at the central gold bank. A 75-second round rewards the highest banked score; 12-second intermission, ties, top-five leaderboard, and personal bests. Roblox avatar movement supports native keyboard, touch and gamepad. Server owns scoring, collision checks, round timing and persistent bests in OrbRushProfiles_v1; there are no client score-award remotes. Orb Rush is registered to its own Roblox experience for playtesting. Basic position checks are not a full anti-teleport solution; live multi-device performance, gameplay, save failure UI and exploit hardening remain to be tested. No monetization.

## Deployment

Orb Rush uses Universe ID `10780662936` and start Place ID `130425295935465`, recorded in the root `games.json`. Automatic publishing is enabled on main. The repository uses the existing shared `ROBLOX_API_KEY` secret with Assets Read and Write access; no additional secret or GitHub variables are required. Manual Actions workflow `game=orb-rush, publish=true` publishes only this place. Experience visibility is managed in Roblox, not by this workflow. [Open Orb Rush](https://www.roblox.com/games/130425295935465).
