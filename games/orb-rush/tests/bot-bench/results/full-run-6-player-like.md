# Run 6 — player-like perception and hot timing — 2026-12-15

Candidate = 22fc7ce plus: 200° vision cone + 8-stud all-round sense, line of
sight, 5 s memory; route preference for orbs ahead (0.78 behind → 1 ahead);
hot-window planning only within a per-playstyle attention span (2–3 s, Hotshot
6 s) with a stable 15–35 % arrival-time error; no pre-shower staging (no head
start); sight −15 % (24–34 studs). Speeds and the re-orient step unchanged.
BotPersonas fnv 13dce496, BotBrain c0c49858.

Studio place 130425295935465, Play-mode server, same seeds as run 5:
6 arenas × (6 modes × 4 seeds all-robot + idle co-op + absent co-op) =
156 matches, 0 errors. Proxies not run (no frozen baseline installed); compare
with run 5's candidate column (same seeds, different session).

| Per robot per round | Run 5 candidate | Run 6 |
| --- | ---: | ---: |
| Bank | 144.4 | 152.8 |
| Stall s | 2.93 | 0.67 |
| Bad clustering s | 2.05 | 0.28 |
| Contested s | 2.65 | 2.48 |
| Reversals | 4.60 | 3.71 |
| Lost races | 3.19 | 3.61 |
| Nav failures | .77 | .82 |
| Pickups | 67.8 | 71.5 |
| Hot deposits / bonus | 3.11 / 15.4 | 3.27 / 16.0 |
| Purposeful wait s | .42 | .13 |
| Best robot (Solo/Vault/Power) | 170.8 (sd 13.0) | 175.8 (sd 11.2) |
| Full Haul best | 11.13 | 11.04 |

Best robot by arena: Stadium 182.2, Sky 166.5, Temple 176.3, Reactor 173.6,
Frost 181.9, Harbor 174.4. Co-op: robots only 24/24, idle 0/6, absent 0/6.
Win share (individual modes): Sweeper .220, Hunter .247, Hotshot .122,
Banker .132, Chaser .165, Hauler .115. Hot share .22–.28 for every playstyle
(≈ the 4-in-15 s chance rate): hot timing was never the source of the gap.

Finding: these changes make robots smoother and more player-like but about
3 % stronger at the top, not weaker (removed staging waits, fewer U-turns).
