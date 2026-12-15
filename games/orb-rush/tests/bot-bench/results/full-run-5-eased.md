# Full run 5 (owner-eased candidate) — 2026-12-15

468/468 matches, zero errors; 234 baseline and 234 candidate, verified exact
matching arena/mode/seed/proxy pairs. Studio place 130425295935465, universe
10780662936, place version 38 (unpublished working copy). Candidate
`8305489fc32b6f2a68d5a41bb97d5bdc4a9482f4`, baseline
`8342561c382f76b50c715a4dec288ecc992b33b2`. All 97 mapped candidate scripts
matched Git blob SHA-1 before Play. Five changed baseline server modules
restored from main (Bots, BotNavigation, BotPresentation, ArenaIdentity,
MatchSimulation); BotBrain excluded from frozen baseline. Remaining baseline
modules identical to main by Git tree comparison. Baseline proxies use frozen
Bots, not candidate Bots. Client VirtualUser idle handler attached. Both arms
run using Harness.plan and production code on real geometry.

This is a headless benchmark, not a human playtest or live release.

| Metric | Frozen baseline | Eased candidate |
| --- | ---: | ---: |
| Matches / bot seats | 234 / 1314 | 234 / 1314 |
| Bank | 86.90 | 144.37 |
| Stall / stallBank / wait (s) | 35.15 / .07 / 0 | 2.93 / .02 / .42 |
| Bad / legitimate clustering (s) | 36.43 / 3.50 | 2.05 / 2.14 |
| Contested (s) | 51.62 | 2.65 |
| Lost races / switches / claims | 6.31 / 9.14 / 39.52 | 3.19 / 12.06 / 67.75 |
| Reversals | 69.78 | 4.60 |
| Nav failures / path requests / avoid adds | 1.14 / 7.18 / 1.54 | .77 / 6.18 / .60 |
| Distance (studs) | 1697.45 | 1309.75 |
| Hot deposits / bonus | 1.95 / 7.98 | 3.11 / 15.39 |
| Shortcuts | .64 | 1.35 |
| All-robot match best (72 Solo/Vault/Power) | 148.53 (sd 58.70) | 170.79 (sd 13.03) |
| All-robot match CV | .64 | .17 |
| All-robot zero-bank seats | 17 / 864 | 0 / 864 |
| All-robot mean bank | 87.10 | 146.55 |
| Full Haul best / mean (24 all-robot matches) | 12.46 / 6.03 | 11.13 / 9.46 |
| Team margin | 103.50 | 53.92 |
| Server tick mean / p95 / max (ms) | .738 / 1.852 / 7.75 | .773 / 1.775 / 6.32 |

All-robot arena results (best / stall seconds / mean bank):

| Arena | Baseline | Candidate |
| --- | --- | --- |
| Stadium | 149.08 / 39.19 / 72.63 | 179.50 / .47 / 150.47 |
| Sky | 129.25 / 33.94 / 86.92 | 169.17 / 2.73 / 143.76 |
| Temple | 151.58 / 39.76 / 72.91 | 168.25 / .27 / 144.77 |
| Reactor | 105.00 / 43.80 / 58.98 | 164.42 / 3.30 / 138.34 |
| Frost | 201.42 / 10.72 / 161.60 | 175.25 / 1.70 / 158.80 |
| Harbor | 154.83 / 43.07 / 69.57 | 168.17 / .32 / 143.17 |

Mode objective (all-robot): solo 85.57 → 147.94, teams 95.68 → 155.92,
vault 84.16 → 135.01, haul 6.03 → 9.46 hauls, coop 87.13 → 153.50,
power 82.50 → 152.95.

| Proxy (24 matches each) | Baseline win / bank / rank | Candidate win / bank / rank |
| --- | --- | --- |
| Novice | .479 / 126.75 / 2.29 | .535 / 158.92 / 2.71 |
| Typical | .153 / 84.08 / 3.46 | .222 / 125.58 / 4.17 |
| Expert | .208 / 93.96 / 3.17 | .278 / 130.88 / 4.17 |
| Average win share | .280 | .345 |

Co-op: bots only 24/24 → 24/24; typical 12/12 → 12/12; idle 5/6 → 0/6.

Candidate by robot (96 individual-mode matches each):

| Robot | Speed | Win | Bank | Full hauls | Mean deposit | Hot share | Purple share | Event pickups | Contested s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sweeper | 15.50 | .206 | 148.24 | 8.03 | 9.77 | .247 | .063 | 4.76 | 1.25 |
| Hunter | 17.00 | .158 | 136.72 | 8.32 | 10.83 | .210 | .140 | 9.61 | 3.07 |
| Hotshot | 16.25 | .128 | 142.63 | 7.75 | 10.08 | .276 | .079 | 5.08 | 2.69 |
| Banker | 16.25 | .209 | 144.42 | 6.68 | 9.16 | .232 | .062 | 4.63 | 2.24 |
| Chaser | 16.00 | .223 | 149.94 | 8.22 | 10.51 | .230 | .109 | 13.28 | 4.51 |
| Hauler | 16.50 | .076 | 132.90 | 9.29 | 10.70 | .214 | .078 | 5.34 | 2.42 |

Historical run 4 at average speed 16.75: best 173.90, stall 3.00, mean bank
147.30, proxy average win .271. Run 5 average speed 16.25: best 170.79,
stall 2.93, mean bank 144.37, proxy average win .345. The best score is
1.8% lower across runs. The fresh main baseline differs from run 3, so use
run 5 for same-session comparisons and do not claim a causal speed-only effect.
The full matrix and pair verification passed; one long status poll timed out
without interrupting the simulation. Studio returned to Edit mode and the
benchmark folder was removed without saving or publishing.
