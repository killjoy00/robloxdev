# Orb Rush

A first playable multiplayer Roblox collection arena. Run around the neon arena, collect cyan (1), gold (3) and purple (5) orbs, carry up to 12 points, and deposit at the central gold bank. A 75-second round rewards the highest banked score; 12-second intermission, ties, top-five leaderboard, and personal bests. Roblox avatar movement supports native keyboard, touch and gamepad. Server owns scoring, collision checks, round timing and persistent bests in OrbRushProfiles_v1; there are no client score-award remotes. Initial build is private/test-only and not registered to a place until the owner creates a separate experience. Basic position checks are not a full anti-teleport solution; live multi-device performance, gameplay, save failure UI and exploit hardening remain to be tested. No monetization.

## Deployment

Create a new blank private Roblox experience named Orb Rush, not another place inside Star/Run. Copy its universe ID and start place ID. Create a separate Open Cloud API key scoped to Orb Rush with Assets Read and Write. Add repository secret ORB_RUSH_ROBLOX_API_KEY and variables ORB_RUSH_ROBLOX_UNIVERSE_ID, ORB_RUSH_ROBLOX_PLACE_ID. Register its exact place_id in games.json; keep auto_publish false until requested. Manual Actions workflow game=orb-rush, publish=true publishes only that place. Never send API keys in chat. No changes to Star/Run settings.
