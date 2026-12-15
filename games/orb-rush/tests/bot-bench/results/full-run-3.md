# Full run 3 — 2026-12-15 04:22–04:51 UTC (same session, same seeds)

234 baseline + 234 candidate matches, 0 errors. Baseline = frozen main 8342561
server modules. Candidate = commit d8b381d + BotPersonas b1dd5ed8.

| per robot per round | baseline | candidate |
| --- | --- | --- |
| bank | 88.8 | 147.9 |
| stall s (no progress, away from bank) | 34.67 | 2.85 |
| clusterBad s | 35.24 | 1.80 |
| contested s | 50.30 | 2.59 |
| lostRaces | 6.35 | 3.28 |
| reversals | 68.4 | 4.5 |
| switches (per pickup) | 9.11 (.23) | 12.37 (.18) |
| navFail / avoidAdds | 1.10 / 1.55 | 0.86 / 0.56 |
| pathReq | 7.19 | 6.38 |
| distance studs | 1697 | 1342 |
| hot deposits / hot bonus | 1.99 / 8.2 | 3.27 / 16.1 |
| shortcuts used | 0.64 | 1.34 |
| purposeful wait s | 0 | 0.45 |

All-robot matches (144 each): match best 158.3 (sd 54) -> 175.8 (sd 14);
within-match CV .65 -> .17; zero-bank seats 17/864 -> 0/864; match total 542 -> 895;
Full Haul best robot 12.7 -> 10.9 hauls (mean 6.4 -> 9.6).
Arena best robot (solo/vault/power): stadium 163->181, sky 143->170, temple 149->177,
reactor 130->173, frost 208->182, harbor 157->171.
Arena stall s: stadium 40.1->0.9, sky 33.6->3.4, temple 37.7->0.3, reactor 45.3->2.7,
frost 11.4->1.1, harbor 38.9->1.0.
Proxies (win share, mean bank, mean rank of 6): novice .521/143/2.17 -> .396/157/2.83;
typical .153/75/3.33 -> .181/123/5.04; expert .083/79/3.67 -> .125/103/5.00.
Co-op: robots only 23/24 -> 24/24; typical proxy 12/12 -> 12/12; idle seated player 5/6 -> 0/6.
Team margin 77 -> 47. Server score tick ms mean/p95/max .58/1.44/4.74 -> .60/1.39/4.56.

Candidate by robot (individual modes): win share Sweeper .224, Hunter .089,
Hotshot .121, Banker .103, Chaser .372, Hauler .091. Distinct traits: Hunter purple
share .144 (others .06-.11); Chaser event pickups 13.7 (others 4.6-9.8); Hotshot hot
share .291 (others .21-.24); Banker mean deposit 8.99 (others 9.8-10.8); Hauler full
hauls 9.07 (highest); Sweeper contested 1.27 s (lowest). Chaser over-represented ->
speed trimmed in the next revision.
