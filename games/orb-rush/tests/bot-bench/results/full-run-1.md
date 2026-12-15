# Full run 1 — 2026-12-15 03:37–04:10 UTC

Studio place 130425295935465 (Play-mode server, headless harness), 6 arenas ×
39 seeded matches × {baseline, candidate} = 468 matches, 0 errors.
Baseline = frozen Revision 38 / main 8342561 server modules.
Candidate = working tree before the final Banker/Hauler route change
(BotBrain fnv 40137ef0, BotPersonas 5dd18f20).

Per robot per round (all seats that are robots):

| metric | baseline | candidate |
| --- | --- | --- |
| bank | 86.17 | 146.75 |
| stall s | 35.50 | 2.80 |
| clusterBad s | 36.52 | 1.84 |
| contested s | 51.92 | 2.70 |
| lostRaces | 6.04 | 3.39 |
| reversals | 69.83 | 4.72 |
| switches | 8.77 | 12.07 |
| claims | 39.11 | 69.00 |
| navFail | 1.03 | 0.80 |
| avoidAdds | 1.47 | 0.61 |
| distance studs | 1700 | 1334 |
| hot deposits | 1.95 | 3.18 |
| shortcuts | 0.63 | 1.35 |

All-robot matches: match best (individual modes except Full Haul) 160.0 → 173.1;
within-match CV 0.67 → 0.16; zero-bank seats 15/864 → 0/864; match total 528 → 896.
Proxies (win share / mean bank): novice .479/131 → .500/166; typical .111/76 → .174/126;
expert .069/72 → .194/112. Co-op idle seated player: 5/6 → 0/6 filled; typical
proxy 12/12 → 12/12 filled; robots only 24/24 → 24/24. Team margin 85.7 → 54.1.
Server score tick ms mean/p95/max 0.59/1.46/9.58 → 0.62/1.42/4.92.

Arena mean robot bank (baseline → candidate): stadium 73 → 154, sky 88 → 146,
temple 69 → 144, reactor 58 → 143, frost 159 → 162, harbor 81 → 146.
Arena best robot (solo/vault/power): stadium 146 → 176, sky 153 → 171, temple 163 → 166,
reactor 133 → 168, frost 210 → 186, harbor 155 → 172.
Mode mean robot objective: solo 83 → 150, teams 91 → 157, vault 90 → 141,
haul (full hauls) 5.8 → 9.3, coop 93 → 155, power 85 → 157.
Stall by arena (baseline → candidate): stadium 39.8 → 0.7, sky 33.6 → 1.9, temple 40.9 → 0.4,
reactor 43.8 → 2.2, frost 13.2 → 0.9, harbor 39.8 → 0.9.
