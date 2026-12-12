# Star/Run — launch media and storefront package

Prepared December 11, 2026. Roblox only; not the standalone mobile game. Place 94083437446941 / universe 10780526228. [Experience](https://www.roblox.com/games/94083437446941). Candidate runtime a9d3c880099760860805711257db5e90362df763; [all five CI jobs passed](https://github.com/killjoy00/robloxdev/actions/runs/48879412469), publishing skipped. This package is a draft for the approved release; it is not evidence of publication.

## Storefront copy

**Name:** Star/Run

**Short pitch:** Build your ship. Break the enemy fleet. Fly again.

**Description:**

Your ship fires automatically. Your choices decide whether it survives.

Launch from Starport One, pick powerful upgrades and time your active abilities to break enemy formations and defeat massive bosses. Every flight offers a different build.

- Unlock seven ships and discover weapon evolutions and ability fusions.
- Fight through four sectors, then push into Endless or uncover the Silent Archive.
- Earn Cores to upgrade your fleet and take on rival captains.
- Fly solo, compete in Daily Challenges or join a 2–4-pilot Convoy.
- Return to Starport One to prepare your next run.

Free to play. Optional purchases are cosmetic only.

**Audience/genre:** Space combat roguelike; Action (verify current available taxonomy and existing configuration rather than overwriting it). Keep title recognizable; no keyword stuffing, unsupported claims, fake reward hooks, or unverified performance claims.

**Announcement draft (use only after live release is verified):**

Star/Run is ready for its next flight. Build a ship, choose upgrades as you fight, and time your abilities against enemy fleets and sector bosses. Fly solo or form a Convoy with friends. Every run is a chance to try a different build.

Play Star/Run: https://www.roblox.com/games/94083437446941

## Media package

Use real gameplay captures of the release candidate or verified published build. No AI-generated substitutes presented as screenshots, fake co-op, synthetic QA fixtures labeled as gameplay, or blank viewports. Keep the current approved icon/three thumbnails until replacements are actually reviewed. Existing media inventory is historical from RELEASE_CONVOY_III.md; current live readback not available.

| Asset | Format | Capture / art direction | Suggested accessible alt text | Status |
|---|---|---|---|---|
| Icon | 512 x 512 PNG, readable at 150 x 150 | Hero crop of actual Vanguard hull, cyan engine, dark starfield, silhouette dominant; no tiny type. | Vanguard starfighter against a dark starfield. | Pending real source capture |
| Homepage / detail 1 | 1920 x 1080, 16:9, PNG/JPG under 3 MB | Lead with actual Debris Belt combat: ship, a readable enemy formation and distinct weapons; retain enough HUD to show the real game. | A starfighter exchanges fire with enemy ships in the Debris Belt. | Pending |
| Homepage / detail 2 | Same | Harvester charging a beam, with an equipped defense ready; visually show the boss and counter opportunity. | The Harvester prepares a beam attack as the pilot readies a defense. | Pending |
| Detail 3 | Same | Starport One, recognizable launch bay with an actual ship and station architecture. | The launch bay at Starport One. | Pending |
| Detail 4 | Same | Genuine upgrade draft with readable payoff and ship visible behind it if possible. | A pilot chooses the next weapon or ability upgrade. | Pending |
| Detail 5 | Same | Real 2–4-person Convoy, independently visible ships, no staged substitute. | A Convoy of pilots fights enemy ships together. | Pending real multiplayer |
| Optional gallery | Same | Late-sector enemy silhouette or recovery sequence only if it adds a distinct view. | Describe the actual accepted frame. | Pending |
| Video thumbnail | 30–40 sec, 1920 x 1080 | Real gameplay highlights with original in-game audio; no added narration, lyrics, external footage or exaggerated graphics. | N/A | Pending |

Homepage launch set: start with combat and boss images when both are accepted; add Convoy only after genuine multiplayer capture. Detail gallery order: combat, boss, Starport, draft, Convoy. Do not change currently active media or start personalization experiments before owner release authorization and readback of the current inventory. Roblox supports up to 10 detail-page images/videos, 2–5 active homepage thumbnail variants for personalization, and three video thumbnail uploads monthly; don't waste quota on unreviewed captures.

**Trailer edit:** 0–4s actual launch bay/departure; 4–11s Debris Belt formation; 11–16s real draft choice; 16–23s Harvester charge and defense; 23–31s real Convoy fight/rescue or genuine additional solo combat if a multi-client session isn't available (do not imply co-op); 31–37s recovery/return. In-game text and simple game logo only. See TRAILER_CAPTURE.md for the longer cooperative coverage checklist. Source audio and video must be reviewed before upload.

## Capture acceptance and blocker

Attempt on December 11: the assigned Star/Run Studio instance reported Play with Client/Server DataModels, but the start call returned "Start play hasn't finished yet." Studio Output recorded the built-in Assistant plugin failing to load in both PlayClient and PlayServer. screen_capture and client execute_luau returned Target is not reachable / no OnInvoke handler. Repeated targeted Stop returned the same unfinished-start error. No genuine new 3D screenshot was obtained or accepted; do not promote earlier blank captures. The issue was reported to Roblox. Only this game's playtest was initiated; other Studio instances were not modified. The last state remains Play. Recover the assigned Star/Run session (Stop, restart that Studio instance only if needed), then verify practice isolation and exact Git source readback before capturing. No downloaded artifact is needed.

## Launch sequence

1. Preserve current publication hold. Obtain release authorization before merging (main auto-publishes Star/Run). Never publish unrelated experiences.
2. Resolve capture/renderer blocker; review real desktop gameplay, actual Harvester encounter, mobile/device/controller input and frame pacing. Capture media only after review. Verify actual multi-client Convoy, disconnect/rejoin, reward receipts; physical Gravity Hop and production score recording. Native badges are enabled; live award delivery still requires acceptance.
3. Read current game metadata/icon/preview order, active homepage media, visibility, allowed devices, audience/content maturity questionnaire, and owner eligibility. Prior Open Cloud universe:read probe was denied; do not change permissions or guess. Public page read also unavailable in this review. Verify current settings in Creator Dashboard or via granted read scopes. Do not infer a content rating from screenshots or set an audience without the accurate Roblox questionnaire.
4. Confirm all five badges, cosmetic-only entitlement, persistence/suspend/settlement, and live ranking/analytics readback. Prior analytics read received 403; no live performance/retention claims. Existing telemetry supports session-ready, First Flight resolution, starts/finishes, sector clears, flight/session duration and disconnect. Additional first-defense/Harvester/relaunch/upgrade funnel events require a separate reviewed instrumentation plan. Do not fabricate analytics.
5. After explicit release approval, use normal GitHub publish flow, verify exact published revision and play in the published client. Upload approved icon and previews only after preserving existing metadata and review/moderation; no Robux, paid promotion, monetization or visibility changes without approval. Recheck storefront copy and images on desktop/mobile. Review native badge awards and leaderboards using a permitted live test profile.
6. Controlled soft launch first: inspect onboarding completion, first meaningful cast, first sector reach/clear, relaunch, session duration, qualified play rate, D1/D7 retention, crash/FPS and device breakdown where actually available. Compare matched windows and sample sizes. Pause full promotion if first-run abandonment, crashes, reward loss or multiplayer failures appear. No paid campaign until explicitly approved.

## References

- [Roblox icons](https://create.roblox.com/docs/production/publishing/experience-icons): square 512x512 or larger, recognizable at small sizes, accurate broad-audience imagery.
- [Roblox thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails): 16:9 / ideally 1920x1080, homepage image limits, authentic video policy.
- [Roblox Open Cloud icon/thumbnail management](https://create.roblox.com/docs/cloud/guides/experience-icons-and-thumbnails): existing media readback before replacing lists, required asset and thumbnail scopes.
- [Release PR](https://github.com/killjoy00/robloxdev/pull/95) and [tracking issue](https://github.com/killjoy00/robloxdev/issues/71).

No assets were uploaded, no new screenshots were fabricated, no public settings were changed, and no Robux was spent.
