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
