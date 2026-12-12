# First bank and route clarity — candidate evidence (2026-12-11)

PR #114; baseline revision 16 / main d75965e08210810636bcf93230d35b637422cbd2. No merge or publication authorized. Preserve the #112 full acceptance suite and placement ledger. The root AGENTS.md was not present in the reviewed tree; README, QA instructions, registry, recent PRs and relevant source modules were inspected. This is a targeted implementation review, not a claim of exhaustive line-by-line inspection or human playtesting.

## Changes
- Optional collect -> practice boost -> bank sequence with authoritative staged carry and first-bank feedback, without auto-queue or automatic auto-join changes. Existing quick queue remains available; voting optional.
- State-aware mode guidance, including final-window Full Haul relay banking. Grounded rail direction and timed closure cues, ring approach markings, and Stadium/Sky landing markers. New cues are noncolliding; no placement safeguards relaxed or external art added.
- Bot route planning uses the bank capture radius (9 primary, 6 relay), considers arrival-time lane availability and shuttle dwell/boarding cost, and cancels uncommitted collecting detours after switching to bank intent.
- AnalyticsService server milestones for first pickup/bank/completed round per connection (practice and match distinct), and up to four device entry/exit pairs per player per round. Three bounded custom dimensions: mode, human-count bucket, arena/device/outcome. No explicit player identifiers in custom fields. Studio suppresses delivery; sink failures cannot block gameplay. Invalid-layout and supply-shortfall diagnostics are rate-limited server warnings, not misattributed player events. Shuttle contact is observed, not proof of a full successful ride; missing character root cancels an active shuttle event. Speed lanes and pads share a speed category; passive gate crossings not instrumented. Live analytics delivery/dashboard not verified.
- No new maps, modes, currencies, progression, ranking, round-length, scoring, player-speed or bot-stat changes.

## Executed evidence
Normal build workflow 48863293348 succeeded at 77add01c624f2d7021cec205d0fd53ddd899ea5c. Targeted Studio candidate probe at cc75538069386995b7182590e71c93e18060b21f returned ORB_CANDIDATE_TARGETED_PASS (ordered practice pickup/boost/bank, invalid stage/height, queue isolation, carry, boost duration, guidance, telemetry cap/dedup/failure isolation).

At 77add01c624f2d7021cec205d0fd53ddd899ea5c, isolated Studio play-session probes used exact changed modules from that SHA and unchanged revision-16 dependencies. Imported decorative art was suppressed for geometry and lighting changes stubbed. These are engine samples, not full packaged-candidate or rendered visual acceptance.

36 complete layouts: 12 each Stadium, Sky, Harbor (six modes x two seeds, 19000 + mode index*100 + seed). All valid.

| Arena | Attempts total / max | Shortcuts faster / sampled | Mean saved when faster |
|---|---:|---:|---:|
| Stadium | 15 / 4 | 96 / 144 | 0.471 s |
| Sky | 62 / 18 | 96 / 144 | 0.426 s |
| Harbor | 13 / 2 | 96 / 144 | 0.505 s |

72 near-bank rejection assertions passed. Shortcut timings include full approach, traversal, egress and waiting; 48/144 per arena were unfavorable. These are geometry-based model estimates. In 72 additional simulated authoritative shortcut journeys, 48 selected routes beat walking, 24 wait-unfavorable routes were declined; mean saved among selected was 0.440 s.

Flight-ring straight-supported-path comparison: 1296 per arena (432 each for carries 0, 6, 12). Stadium empty: 49 faster, 374 no advantage, 9 unsupported comparisons; carried: 0 faster, 864 no advantage. Sky empty: 10 faster, 255 no advantage, 167 unsupported; carried: 0 faster, 546 no advantage, 318 unsupported. Full Haul partial cases represent the final bank window. Bank comparisons end at the deposit perimeter. These are modeled times, not human route measurements. Unsupported direct comparisons may have indirect routes; rings should not be presented as universal bank shortcuts.

12 complete 90-second accelerated matches: six paired route-enabled/ordinary-navigation cases with identical starting fields, one seed per pair. Scoring/round reset/conservation passed, 10800 score ticks, 32400 mechanism ticks, 60 events, 528 event orbs, 6 departures/rejoins each, 1200 cutoff checks, 0 recoveries.

| Arena / mode | Route-enabled bank | Ordinary navigation bank |
|---|---:|---:|
| Stadium Solo | 1207 | 1257 |
| Stadium Full Haul | 1270 | 1218 |
| Sky Vault | 412 | 218 |
| Sky Co-op | 506 | 485 |
| Harbor Teams | 914 | 585 |
| Harbor Power | 1123 | 819 |

Stadium aggregate effectively flat (2477 vs 2475); Solo still worse. Harbor sample encouraging (2037 vs 1404), not proof across all modes/seeds or versus previous tuned routing. Sky shuttle had three stuck-abandoned approaches of five chosen; Harbor completed three of three. Sky layout retry count remains elevated. Do not infer player enjoyment or retention from these simulations.

## Acceptance and remaining gates
- Full isolated CI run 48862584339 at cc75538069386995b7182590e71c93e18060b21f failed before engine invocation: workflow trigger allowed branch, shell allowlist did not. Exact branch added to shell allowlist; no weakening of place/universe checks, isolated request, expected pass markers or publication protections. Revision 29 requests full suite again. Final candidate additionally cancels rootless shuttle telemetry rather than labeling it finished.
- Baseline Studio play showed HUD but a blank/white 3D viewport on repeated captures. No candidate visual acceptance, physical human controls, device/viewport/audio or actual multiplayer acceptance claimed. Studio stopped without saving.
- Full registered 216-match / 1440-layout regression and client/engine checks remain required at final head; sample execution is supplementary. Further route design must make useful flight choices and reduce Sky retries without silently dropping features. Broader art, bot character, feel and progression polish remains outside this immediate pass.
- Keep PR draft until outstanding review gates resolved. No publish or main merge.


## Local-first continuation (December 11, 2026)
- The preceding full cloud run at `4449d174` passed 13/14 jobs, including 1,440 layouts and 216 matches. The remaining engine assertion failed on a Sky elevated flight because exact navigation test destinations were inadvertently treated as bank capture zones. The explicit capture-radius argument now separates those contracts. Original ring flight assertions passed locally for all 15 rings across six arenas (including the elevated Sky ring).
- Installed the 21 candidate gameplay sources directly in the open Orb Rush Studio Edit DataModel after byte-exact comparison with the prior repository baseline; one new module, TelemetryPolicy. Subsequent FeaturePlacement, ArenaIdentity and BotRoutes edits were made in the same open project before GitHub synchronization. Play only; no cloud save or publication.
- Actual local player character navigated through orb pickup, speed pad (WalkSpeed 34), bank (+1 practice completion, zero competitive carry/bank), and join/leave queue. Tutorial reached 3; queued=false, autoJoin=false, playing=false. Lobby construction/asset/sightline regression passed (99 parts, six billboards, three displays, four prompts, three floor labels; eleven imported assets).
- Sky's jointly solved elevated group plus useful bankward preference: 240/240 plans, 240 distinct, 317 total attempts and max 9 (prior 1,820/max 61). Stadium: 240/240, 240 distinct, 251 attempts/max 4. Ground ring catalog preference uses supported full approach/flight/exit vs walking to bank perimeter, supplements only useful Sky entries, falls back to ordinary complete layout selection. 234/240 Stadium and 205/240 Sky plans offered such a route (mode counts Stadium vault 34, others 40 each; Sky coop 36, teams 33, power 36, vault 28, solo 37, haul 35). Average predicted savings for first eligible ring 0.259s and 0.281s. No extra orb supply or changed scoring.
- New BANK ROUTE label only when central bank is active (moving vault gets FLIGHT RING until final ten seconds). Existing one-way and closure cues retained. Local materialized 60 layouts/arena; bankward geometry/label checks 59 Stadium and 54 Sky. First 18 seeds: 36 Stadium and 32 Sky matched route/walk bot trips with carry 6/12, dash deliberately unavailable, actual capture predicate, 0 losses or failed flights, mean savings 0.264s and 0.228s. This is not human physics or a ready-dash comparison. Existing spawn-to-bank comparisons remain unfavorable; useful approaches are specific, not universal.
- Locally installed full-match suite: Stadium 36 matches, zero recoveries, route-enabled bank 22,632 vs ordinary 22,683 (before shuttle-only fix; Stadium unaffected by it). Sky 36 matches before shuttle fix, 8/16 boarding completions. Root-cause trace: an already-stuck bot selected a valid outward approach but inherited its old stuck timer and cancelled after its first successful step. Reset stuck time only on an accepted shuttle plan; existing route cancellation limits preserved. After repair Sky 36/36 complete, 16/16 boardings, zero recoveries, bank 6,414 vs 6,969 ordinary (-7.96%). Harbor 36/36, 39/42 boardings, zero recoveries, 15,774 vs 15,506 ordinary (+1.73%). The aggregate Sky navigation score is still an unresolved tuning concern. Async pathfinding and small samples make paired scores diagnostic, not release guarantees.
- Local exact new bankward acceptance fragment and inherited-stuck shuttle regression passed in both shuttle arenas. Full local monolithic placement and engine command exceeded Studio tool transport/execution capacity; no claim of complete final 14-job acceptance until isolated CI returns. Added full placement assertions for >=80% useful ring layouts in Stadium/Sky, labels, supported walking path, sampled carry journeys, and recovered shuttle approach. These gates are chosen for the first two arenas, not a change to competition rules.
- Render capture still returns white 3D viewport despite real camera, loaded assets and a temporary opaque neon diagnostic part directly in view. Removed diagnostic; submitted tool feedback without game source or personal information. HUD, character navigation and queue interaction worked. Human visual/audio/controller/multiplayer acceptance and live analytics delivery remain unverified. Do not merge/publish without explicit authorization and final acceptance.

## Local play-through follow-up
- Completed an actual Studio Solo 90-second round after using the Skip & join button; six runners, queue consumed once, auto-join remained off. Collected with normal character movement, banked six competitive points, carry cleared, returned to WAITING with no new queue.
- Compact iPhone 17 Pro landscape simulation exposed the Roblox native roster covering rank/carry. Local-first Main fix suppresses only the roster during compact matches/results, restores its previous enabled state on desktop/lobby/GUI teardown, and leaves chat enabled. Captured unobstructed HUD at 750x381 viewport; changing back to desktop restored roster=true, chat=true.
- Actual lobby exposed pre-existing WorldVisuals checkpoint bug (the chained Lua expression returned the trial table instead of trialTarget). Local-first correction returns a validated Vector3. Second full Studio Solo round completed through RESULTS and WAITING, queue=false/autoJoin=false, checkpoint world position exactly matched target minus 2.62 studs, no logged runtime errors or visible-HUD flags in the second session. The compact countdown/playing and desktop results/lobby were exercised. Added an automated client regression for valid/invalid/queued checkpoint targets.
- Studio left in Edit with source changes installed and default viewport restored. No cloud save or publication. 3D screen capture remains blank, so world aesthetic and actual human audio/controller/multiplayer acceptance remain unverified. Latest request revision 31 repeats full isolated acceptance on the two-client-file follow-up; revision 30 remains evidence for unchanged server/shared gameplay.
