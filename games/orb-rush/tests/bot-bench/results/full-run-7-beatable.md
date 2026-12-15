# Run 7 — making the top robot beatable — 2026-12-15

Studio place 130425295935465, Play-mode server, headless harness. Candidate =
run 6 plus: depth 1–2, misjudge .55, bank thresholds −2 (Hauler unchanged),
value exponents .50–.90, dash only when banking, turn rate 4 rad/s, aim error
4–5 studs, 0.5 s noticing delay, robots solid to other runners (2.4 studs),
player room 25 studs. BotPersonas fnv b1af12b0, BotBrain 5f9c1098,
BotNavigation d0b690f0, Bots 04a99f48.

## Top robot (72 matches: Solo/Vault/Power × 4 seeds × 6 arenas)

| Step | Best robot | Mean robot |
| --- | ---: | ---: |
| Run 6 (start) | 175.8 | 152.8 |
| + depth 1–2, misjudge .55, bank −2 | 176.9 | 151.5 |
| + value .50–.90, dash only when banking | 174.6 | 152.0 |
| Experiment: speed −3 (not adopted, sluggish) | 153.7 | 134.1 |
| Experiment: turn 4 rad/s only | 164.7 | 143.5 |
| + turn 4, aim 4–5, notice .5 s, solid robots | 165.5 | 143.7 |
| Experiment: aim 8, notice 1 s (not adopted) | 161.8 | 139.4 |

## Player stand-in calibrated to bank ~145 (proxy brain at 13.5 studs/s)

Solo, 6 arenas × 4 seeds, two seed sets (61000+, 62000+):

| Player room | Player score | Avg finish (of 6) | Player wins | Top robot |
| --- | ---: | ---: | ---: | ---: |
| none | 142.7 / 149.6 | 3.67 / 3.17 | 4/24 + 5/24 | 166.7 / 166.0 |
| 14 studs (set 1) | 151.3 | 3.08 | 3/24 | 164.0 |
| 25 studs (adopted) | 151.6 / 160.4 | 2.96 / 2.17 | 8/24 + 13/24 | 163.8 / 163.6 |

The stand-in's own brain is the earlier candidate code at player-like pace; it
is a calibration device, not a human.

## All-robot regression (156 matches, 0 errors)

Per robot: bank 143.3, stall .61 s, bad clustering .33 s, contested 2.47 s,
reversals 1.21, lost races 3.74, nav failures .81, pickups 68.8, hot 3.05,
purposeful wait .09 s. Best robot 165.4 (Stadium 169.4, Sky 162.2, Temple
161.2, Reactor 165.5, Frost 169.8, Harbor 164.6); Full Haul best 10.3.
Co-op: robots only 24/24, idle 0/6, absent 0/6. Win share: Sweeper .177,
Hunter .157, Hotshot .147, Banker .216, Chaser .194, Hauler .109.
Server score tick mean .64 ms.
