# Star/Run — visual acceptance checklist

This branch includes a Studio-only QA inspector. Preview fixtures are synthetic; Studio server sessions use practice profiles, no production saves, purchases or leaderboard requests. The published client does not activate the inspector.

## Run the preview
1. Use the connected, already-open Star/Run Studio place (place 94083437446941, universe 10780526228). Confirm Edit mode and practice/no-save safeguards. Synchronize its mapped scripts to the current reviewed PR commit through Studio MCP, checking for source conflicts and verifying readback. GitHub remains authoritative. Only use a downloaded local artifact if direct synchronization is genuinely unsafe or unsupported; do not routinely ask the owner to open one.
2. Coordinate with other Studio sessions, then start Play through MCP (or F5). In the lobby, click **QA • F8** or press F8.
3. Pick a fixture (Combat, Upgrade draft, Hangar upgrades, Paused build, Damage dealt, Damage taken, Run results, Departure, Recovery, Ship docking, Gravity Hop, Station map). Use the actual client UI and cinematics.
4. Run **Audit current rendered text** and review Studio Output. A passing geometric audit is not a guarantee of visual quality; inspect actual text, spacing, alignment, clipping and controls.
5. Use viewport presets for flight UI, and Studio's device emulator for whole-screen and lobby/cinematic checks. Hide QA for screenshots; F8 restores it.
6. For Gravity Hop, run the course geometry audit and actually walk/jump from numbered pad 1 through 9. Check guidance, missed-jump reset and finish time. Studio practice does not post leaderboard results.
7. Exit preview, stop the playtest you started, restore device simulation to default and leave the updated working copy in Edit mode. No direct publish or explicit cloud save without authorization.

## Release acceptance
- First visit: a fresh profile goes from the loading screen into First Flight with an enemy on screen within about 5 seconds of the save loading. Skip intro works in the fight and on the cards. Afterwards the Starport opens and the flight doesn't start again.
- Returning pilot (workspace attribute `ReturningPilot`): starts in the Starport.
- Run card: ship, weapons, time, World or sector and score are readable on a small phone in landscape, and all four results tabs still open.
- Convoy offer: appears once in the Starport after a first World 1 win, never during a flight, and both buttons work.
- Invite reward (workspace attribute `InvitedBy`): the first finished run gives Wingmate paint, the Starport says so once, and the paint can be worn. Locked, its button opens Roblox's invite window. The inviter's side needs a live server.
- Portrait and landscape: readable controls, no XP/world/pause/ability collisions; sufficient space to play.
- Draft/hangar: title, ranks/cost, description and recommendations readable; scrolling and selection work.
- Pause: resume, speed, build and damage views visible and usable.
- Departure: recognizable ship lifts, shutter opens, ship travels through aperture; captions don't cover the action.
- Recovery: capsule enters the station, approaches the recovery pad, brakes and docks; hold shot is understandable. Test skip and reduced-motion paths.
- Gravity Hop: all nine pads physically reachable, unobstructed, in the correct order; timer and reset work. Production score posting requires separate live verification.
- Test normal play, co-op and mobile device controls before declaring full verification.

Record actual screenshots/video and observed failures in issue #71. CI tests pure layout rectangles, shot paths, synthetic fixtures and game logic; CI does not run the Roblox renderer or avatar physics. Do not treat CI alone as visual signoff.
