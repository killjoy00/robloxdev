# Convoy III / presentation V release gate

Owner-approved roadmap: 3, 4, 6, 13, 14, 15, 17, 18, 19, 20 (issue #71).

## Testable functionality
- Personal wing drafts: each wing pilot has four independently ranked weapons and up to three independently ranked active abilities, its own cooldowns and limited earned points. The captain retains the original command-ship draft/route engine. Promotion retains the shared command engine; a former captain returning to the wings has the wing loadout, not a cloned command inventory. Full native independent run engines are not claimed.
- Four co-op boss coordination mechanics are layered on the existing scaled sector bosses (not four additional sectors). Failed counter windows expire; a role missing from a 2-pilot party does not hardlock the encounter.
- 75-second same-server active-convoy reconnect reservation; only a successfully loaded, authoritative profile can reclaim the prior seat, with the same reward ID. No cross-server convoy recovery; no disconnected-player payout farming. Failed active-member settlements retry at bounded cadence.
- Fixed-pixel critical combat HUD, scrollable personal draft, layered noncolliding hull geometry and bounded pooled fragments, named sector/boss/victory sequences respecting reduced motion.
- Expanded existing cosmetic-only pass, including three premium liveries, one earned finish, two uniforms, visor, two departure trails, decal. No price changes and no combat modifications.
- Server analytics for readiness, training resolution/skip, run start/end/win, sector completion, duration, personal drafts and disconnect/rejoin. Native Roblox retention/acquisition metrics remain platform-provided.

## QA and capture
Existing CI runs convoy_ii and all other game simulation tests plus Luau compilation and Rojo build; new tests cover individual rank/ability isolation, actual wing damage, raid counters/timeouts, reconnect, cosmetic authority, and 24 bounded seeded 2/4-pilot simulations. These are not live client or real network/device load tests. Before declaring complete, verify portrait and short landscape phone HUD, controller, gamepad focus, live 2/4-pilot launch, disconnect/rejoin and payouts, audio and visuals. Existing Linux runners build places, not a Roblox-rendered client. Cinematic preview is not genuine gameplay footage; do not submit it as authentic gameplay. See discovery/TRAILER_CAPTURE.md.

## Discovery
Read-only Analytics Query API request for universe 10780526228 received HTTP 403 in workflow 47531920776 (2026-12-05). No acquisition data was returned. Required permission: universe.analytics:read in universe-analytics. Do not infer impressions or conversion rates, nor reorder/change thumbnails based on nonexistent metrics. Existing approved icon, three thumbnails and description remain. Once authorized and sufficient data is available, evaluate unique-user impressions/plays, qualified play rate by acquisition source, D1/D7 retention, and FPS/crash by platform. Compare matching windows and require enough impressions before changing artwork; avoid spending Robux or changing live metadata without evidence. Official docs: https://github.com/Roblox/creator-docs/blob/main/content/en-us/cloud/guides/analytics/index.md
