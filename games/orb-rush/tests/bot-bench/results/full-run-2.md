# Full run 2 (candidate only) — 2026-12-15 04:07–04:21 UTC

234 candidate matches, 0 errors, same seeds as run 1. Candidate BotBrain fnv
0f7fbff0, BotPersonas 5dd18f20 (Banker/Hauler route limit added).

Per robot: bank 146.7, stall 3.0 s, clusterBad 1.88 s, contested 2.6 s,
reversals 4.8, lostRaces 3.15, navFail 0.82, switches 12.0, hot 3.18.
Match best 175.6 (CV 0.17). Proxies win share: novice .625, typical .222,
expert .139. Idle co-op 0/6. Server tick mean/p95 0.61/1.43 ms (one 33 ms max
outlier during path-request bursts).

Win share by robot (individual modes): Sweeper .334, Hunter .086, Hotshot .140,
Banker .096, Chaser .279, Hauler .065 -> Sweeper over-represented, Hauler not
distinct (partial deposits when passing the bank / hot windows). Fixed in the
next revision (speed rebalance, Hauler finishes loads).
