# Under Pressure — Roblox edition

Independent Roblox project; standalone iOS/Android/web edition and canonical design: [killjoy00/underpressure](https://github.com/killjoy00/underpressure/blob/main/DESIGN.md).

Prototype: 3–100 crew rules, secret simultaneous Stay/Escape decisions, 6.5-second server-controlled windows, continuously increasing depth display, six dives, solo continuation with zero on implosion, practice bots, a detailed modular 3D pressure chamber with gauges, manifolds, numbered bays and panoramic portholes; four depth-dependent ocean scenes (kelp/fish, wreck, jellies, abyssal life); animated practice diver models, public status badges, optional cinematic cabin camera, pressure-wave/debris effects, and a polished mobile HUD. Actual server capacity must be configured and load-tested. The effects toggle reduces motion and particles; actual Roblox device rendering and multiplayer Studio playtests still need verification. The separate Roblox place is registered on this development branch; auto-publication remains disabled until the gameplay owner is ready. No credentials or data from another game are used.

Run the workspace's existing Luau compiler and Rojo build pipeline. In Studio, start a local server or use the host's Add 7 Bots button and Start. Public matchmaking across separate servers, spectator reactions, authored character cosmetics, audio, and published experience setup are future work. DataStore namespace reserved for later cosmetics; this version does not persist profiles.

Publication uses the workspace's existing shared ROBLOX_API_KEY secret. The root games.json records Universe ID 10780662763 and start Place ID 111700655370661, with publish_mode assets and auto_publish false. Once merged, the manual workflow can publish game=under-pressure with publish=true, or the gameplay owner can enable auto_publish. No new per-game GitHub secrets or variables are required. [Roblox experience](https://www.roblox.com/games/111700655370661). Never point this game at Star/Run or Orb Rush.

## Approved animal cabin

The standalone-style seated cabin is the primary Roblox view. Default Roblox avatars do not spawn in this edition: each actual active player or actual practice bot is represented by one original animal rig (otter, axolotl, cat, frog, penguin, rabbit, pufferfish, crab). The seating grid adapts to all active IDs (including 100), and resolved escapes remove the corresponding character. No generic crowd or duplicate human avatars. A 12-player room has three rows of four. The camera is deliberately fixed on the seated stage; character movement is cosmetic, not a gameplay mechanic. Species and seat layout are deterministic and separately tested. Matte pastel styling and the plain wordmark replace the industrial art. Real-device and Studio playtesting remains necessary.

## Required social gameplay
Choose animal and suit before each match; identity remains associated with the Roblox player during the match and same-server reconnect. A single remaining player gets a close-up, spotlight, name and pressure cue. Public servers auto-start with at least three connected humans; the host can start a private or practice game manually. Eight fixed bluff/reaction messages are available to aboard and escaped crew, with separate private decisions. Named bots have personalities. The standings drawer shows live scores, rank moves, round results and final awards. The help drawer teaches the full game. The original score curve, hazards and timing remain unchanged. Local audio uses a packaged cue and pitch variations; custom Roblox audio asset playback and real-device verification are not yet established. Cross-server matchmaking and persistent cosmetics beyond a server session are not implemented.

## Expedition progression

Each resolved dive is recorded in the match's personal scorecard. The Rescue drawer lets escaped players watch an individual diver; the final diver always takes priority. Animal reactions and six round-specific scenery sets are cosmetic and independent of failure. The animal picker has a live 3D preview. Roblox profile persistence is implemented through the server-owned UnderPressureProfiles_v1 DataStore, with a session fallback; save/load operation in a published experience has not yet been verified. Career milestones and history never affect score or odds.

## Cosmetic locker
Twelve species, twelve suits, eight headgear choices and four pod designs are available immediately. The locker previews the actual selected character and pod, and the server validates all four selections. Saved profiles retain the complete look, including old profiles with default gear and pod. Escape cinematics instantiate each resolved diver's selected pod and suit; cosmetics never influence gameplay.

## Emotes and victory collection
Eight separate expressive emotes and six victory animations. Players earn the latter from server-owned match history, including practice, and can preview locked effects in the locker. The server validates selected victory effects and stores the selection with the rest of the cosmetic profile. A winner's chosen animation appears in the results viewport. Reduced motion freezes the celebration. Nothing changes score, hidden risk or timing.

## Pressure and tension pass
Depth-driven branching window cracks, buckling ribs, rattling pipes and four water jets; damage resets between dives. Final four/three/head-to-head get larger seats, tighter camera and individual warm spotlights. A playful pitched score, bubbles, creaks, escape and implosion motifs intensify with depth and survivor count. These cues depend solely on visible public state. Roblox audio uses a bundled sound sample until uploaded authored assets can be verified in the live client.

## Storybook observation lounge and softer sound
Warm reading lamps, rounded two-tone window frames, brighter reef, padded tiered seating and more expressive faces. A second collapsible live exterior viewport tracks the current submarine, the actual resolved escape pods and implosion without obscuring controls. The sound mix softens the existing tonal cue with EQ and gentle room reverb, adds short built-in wood/water textures, replaces countdown pings, and uses a slower lilt. This is not the standalone authored sample bank: custom Roblox audio requires uploaded asset IDs and published-experience playback verification. No change to rules or hazard.

## No terminal depth

The 800 m guaranteed implosion has been removed. The existing triangular reward ladder continues at every 100 m checkpoint (700 m = 28, 800 m = 36, 900 m = 45), with a single hidden shared conditional roll from 600 m onward, with baseline risk 60% multiplied by the dive's private fragility factor (0.65–1.35). Escape resolves before the roll, and last aboard can keep diving at the same risk. Six dives, decision timing and shallow risk remain unchanged.

## Escape incentives and variable hull risk
Every dive samples a secret uniform hull fragility multiplier from 0.65–1.35; all baseline checkpoint risks are multiplied by it, with the first crossing safe and deep-water risk 39–81%. No future rolls or multiplier appear in snapshots. A deliberate sole escape earns +1 Solo Launch (including last aboard); every deliberate escape on the same checkpoint as an implosion earns +2 Close Call. Bonuses stack, timeout escapes earn base only, and the server records the breakdown once. The rescue pod party shows actual escaped animals and their customized pods in a paged animated viewport, with dedicated emotes, live watch controls and a lighter tune. All safe players remain listed even when the viewport is paged.

## Acoustic storybook revision
The same ten-file CC0 acoustic instrument/short original foley bank is in audio/. DiveAudio uses the uploaded game-specific IDs from AudioAssets; the uploader targets only the registered universe and refuses fees. Missing assets do not fall back to electronic pings or splash beds. A pair of quiet tactile built-ins provide temporary choice/impact feedback until upload is confirmed. The cabin has cream-edged rounded windows, stronger warm light, soft seat trim, brighter reef fish and rounded pod doors. No rule changes.

### Custom acoustic audio upload

All ten acoustic instrument and original Foley assets were uploaded successfully through Open Cloud, with Use permission granted to Under Pressure's universe (`10780662763`). See `audio/asset-ids.json` for the verified IDs and upload receipt. `AudioAssets.luau` wires these assets into the acoustic player. Do not rerun the uploader for these files: they already have asset IDs. Final moderation and playback in a published Roblox client remain to be verified.

### Quiet acoustic mix
The uploaded instrument samples are retained, but both versions now use a sparse monophonic guitar line, generous rests, no accompaniment and no reaction stingers. One outcome cue per batch; music yields to effects. Only one last-second wooden knock for an undecided diver; occasional single creaks on major damage transitions. No ambient layer or gameplay changes.

### Player-experience refinement
Personal cash-out tickets show banked depth, actual points and bonus breakdown, or zero with prior scores retained. Risk is explicit on Stay; checkpoint banners name resolved escapees and count losses. Camera and small-room survivor seating transitions ease into the new composition, with immediate positioning when reduced motion is enabled. The rescue party adds bright pennants, floating cushions, bigger animals and calmer idle poses. All gameplay rules and the quiet acoustic mix remain unchanged.

### Guided first dive and animal art
The ready console includes an optional guided lesson with Pebble and Fin. It runs the real Rules engine in an isolated local client state, uses the same cabin and decisions, and demonstrates banking, secret changeable choices, Solo Launch and Close Call, the rescue party and collapse. No lesson state reaches the server or profile; actual multiplayer starts take priority. Completing the lesson changes the replay label for this session. The twelve original animal models now have distinct head proportions, sculpted cheek/face geometry, larger eyes, species-specific markings, rounded ears, gills and spines, and softer uniform details. Existing outfits and quiet audio unchanged. Persistent progression is separately tracked in https://github.com/killjoy00/underpressure/issues/1.

### Destination environments and cinematics
The six dives now have distinct water palettes and actual 3D landmarks: towering kelp and a ribbon ray, coral gardens, striped-awning diner and teacup, luminous jelly lanterns, a stone canyon arch with crystals, and a large friendly whale with abyss lights. DestinationArt builds both the cabin-window scenery and exterior viewport. Only public depth shades the water. Every resolved escape pod gets a curved release and rise, with a distinct local player's light and bubble wake. A resolved collapse compresses the exterior hull before a soft bubble cloud, with subdued cabin lighting and no new audio. Reduced motion uses static poses. Effects do not block controls or reveal unresolved choices or future failures.

### Crew lounge and native invites
The Crew tab in the ready room/rematch console displays the actual connected roster, host and bot labels, the real animal portraits (first 12), quick locker and wave controls, and Roblox's native friend invitation prompt. The client checks CanSendGameInviteAsync before opening PromptGameInvite; failed/unavailable prompts have a clear fallback message. A public-room host may hold departure once for up to 90 seconds, release early, or start manually with three crew; the original 12-second automatic departure resumes when the hold ends. Non-hosts, training, private instances and bot rooms cannot acquire a hold. This is an invitation into the experience through Roblox, not guaranteed same-instance routing. No scoring, cosmetics or private choices changed. Live invitation delivery and playback require actual Roblox clients.

### Live-play feedback fixes
Reduce over-bright ambient light and exposure; increase contrast and saturation, with richer teal furnishings. Escape pods animate only in the separate exterior viewport, never in the cabin or over active divers. A central outcome screen automatically shows the resolved implosion in a dedicated large viewport, then the actual highest per-dive scorers (including ties and zero-point outcomes) with animated victory art. Final dive recognition transitions to overall expedition champions. The timed decision phase never shows this overlay. No scoring or risk changes.

### Intermission
Twenty seconds between dives so the entire crew can see the collapse, round winner and standings. Decision timer remains 6.5 seconds; the final dive and training lesson end directly.

### Twenty-second results show
Each intermission now stages the resolved collapse (when applicable), animated round champion, three-place podium with tie-aware ranks and personal score, then a next-destination and cumulative-leader preview. The countdown follows the authoritative server deadline. Final results transition from the last-dive champion to overall champion. No scoring or decision timing changes.

### Sprint #32 — initial presentation/social slice
Added richer recessed cabin instrument architecture, deck details, differentiated species animation tempo and fidgets, a larger separately framed rescue pontoon with live sub status, intermission reaction controls, last-aboard winner recognition, and verified public-record highlight selection. These are incremental improvements, not completion of the sixteen-item sprint. Live visual and multiplayer verification remain outstanding.

### Sprint 32 career and highlights
Career tab shows recent career stats and up to 20 human rivals derived from the last 100 completed records. Only bot-free matches where both players completed all six dives and remained connected count toward rivalries. Legacy records retain career totals without fabricated opponents. End-of-match highlights follow the champion display. DataStore and live visual verification remain required.

### Lifetime career and shared transport
Lifetime totals and personal bests migrate from the retained legacy ledger; records already discarded before migration cannot be recovered. New results are aggregated exactly once within a 1,024-receipt replay window, with older replays rejected using a persisted cutoff. The last 100 records remain available for recent history and human rivalries. Per-player writes are serialized and retried with backoff; pending results are visible but marked unsaved. Shared public state is broadcast once per meaningful update, private profile data is unicast only on load/write, and public reaction bursts are coalesced at four batches per second. Initial state retains the requesting player's private choice only. Actual 100-client load and DataStore persistence still require live validation.

### Phase 1 presentation pass
Reworked color grading, matte cabin architecture and seat upholstery; benches fit the real seated rows instead of covering the entire cabin. Species have articulated close-up acting and lower update cadence for larger crowds. Escaped divers use a dedicated floating party deck with a separate live survivor viewport, showing actual final contenders and bankable points. The round show retains actual round winners and separately recognizes a successful last-aboard escape. Victory styles have distinct stage props and motion. Deepest Close Call is selected from resolved escape depth, not identical bonus values. All original timers, risk, scoring and acoustic audio are unchanged. Live client art review remains necessary.

### Additional sprint completion: cabin themes and practice bots
All six expedition destinations now recolor the real interior, seating and trim with distinct art motifs (kelp, coral, diner, jelly lanterns, crystals and whale). These are automatic expedition themes, not yet selectable earned submarine skins. Practice bots use distinct risk curves, score-aware behavior and solo preferences; they receive no hidden fragility or other choices. Human scoring, hazard probabilities and timers are unchanged.

### Cross-server crews and cosmetic rewards
Crew lounge now offers explicit public crew search and expiring private-party codes backed by a server-only MemoryStore directory and reserved Roblox servers. Discovery is best-effort: stale/full/starting rooms and cross-play restrictions may prevent joining. Active dives and unsaved queued results cannot be abandoned through the travel controls. All original looks remain free; eight earned additions (two animal variants, suits, accessories and pods) have real preview geometry and server-side unlock checks. Titles derive from lifetime statistics. See LIVE-QA.md; the cross-server code and real-device behavior still require published-client acceptance.

### Dive Club Harbor
Walk around the original surface dock, visit the physical diver locker, captain's log, crew office, dive school and workshop. Kelp Cruiser and Coral Comet have independent 3-to-place-capacity public boarding queues; Little Dipper is solo bot practice. Enter and leave via boarding prompts, or leave from the port HUD. Public departures count down 12 seconds once three divers board; solo practice counts down five. No automatic departure for unboarded users. A server-only MemoryStore ticket binds the actual boarded players to a reserved expedition instance; batches of at most 50 share that reservation. Mission servers retain existing six-dive rules, results, rematch and return-to-harbor controls. The guided lesson remains local with no career progress. Studio cannot execute Roblox teleports; actual reserved-server arrival, mobile prompts, navigation, profile continuity and 100-client acceptance require live checks. Harbor uses players' Roblox movement avatars while the submarine uses their selected animal looks. Public Find Crew and private invitation codes remain at Crew Office.
