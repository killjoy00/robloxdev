# Orb Rush — robot intelligence redesign

Owner brief: bots alternated between optimiser-like efficiency and confused
crowds that made no progress. Keep overall difficulty; improve intelligence,
consistency, individuality and believability across all six arenas and modes.
Scoring, hot-bank rules, capacity, pickup arbitration and leaderboards are
unchanged.

## Why the old robots looked confused

Measured on the Revision 38 source (main `8342561`, 228 seeded full rounds, see
Benchmarks). Root causes found in `Bots.luau` / `BotNavigation.luau`:

1. **Everyone solved the same problem.** Every robot evaluated every orb on the
   map with the same utility (`value^bias / travel`) every 0.33–0.58 s, with no
   knowledge of what the others were doing. Showers, purple orbs and dense
   clusters pulled several robots onto one target; the losers re-targeted and
   converged again. Robots spent 51 s of a 90 s round pursuing an orb another
   robot was also pursuing.
2. **No commitment.** A fresh full re-evaluation each think, with no hysteresis,
   let small changes flip the target; every flip discarded the path.
3. **Oscillating local steering.** The obstacle fan tried left/right in a fixed
   order every tick, so a robot against a wall alternated sides. About 70 direction
   reversals per robot per round; 35 s per round of < 2 studs net movement.
4. **Weak stuck handling.** Paths were requested only for elevated targets; a
   goal moving more than 3 studs (storm orbs, the moving vault) reset the path
   every tick; a stuck robot abandoned its target only after 1.8 s of zero
   progress, then often chose it again.
5. **Idle at the bank.** With no fitting target (common in Full Haul and Team
   Rush, which require exact 12-point loads), the goal defaulted to the bank and
   the robot stood there.
6. **Mechanical perfection elsewhere.** Omniscient field evaluation, exact
   hot-window timing and instantaneous 180° turns, plus speeds up to 21 studs/s.

## Architecture

```
MatchSimulation (10 Hz, server-authoritative)
  └─ builds `world` once per tick: runner positions and teams, announced event
     preview / active event, co-op progress, published vault schedule
  └─ Bots.step(bot, …, world)
       ├─ BotBrain.update      objective: collect route | bank | stage | pickup | ferry | roam
       ├─ BotRoutes/BotLaunch  existing pad, ring, gate and mechanism traversal planning
       ├─ BotNavigation        async paths, corner cutting, turn-limited steering,
       │                       remembered detour side, progress monitor, keep-out zones
       └─ BotPresentation      unchanged rig/animation; playstyle attribute
Shared/BotPersonas (pure)     six playstyles + deterministic decision arithmetic (unit tested)
```

### Decision-making (`BotBrain`)

- **One objective at a time, with commitment.** A robot keeps its plan unless a
  new one is better by its playstyle's `commit` margin (22–32 %), or the plan
  becomes invalid (orb taken, capacity changed, load banked, path failed). It
  re-plans on its own cadence (0.65–0.75 s), not every tick.
- **Player-like vision.** A robot sees what a player would: a 200° cone ahead
  plus anything within 8 studs, within its sight range (24–34 studs; purple
  1.45×, gold 1.15×) and only with a clear line of sight, so orbs behind walls
  or up on platforms are found by moving around. Orbs it has seen stay in its
  memory for 5 s, so it will turn back for one it passed. Active event
  showers are known everywhere, as they are on the HUD and minimap. If nothing
  is in view or remembered it looks across the arena rather than idling.
- **Prefer what is ahead.** Route value scales from 1 straight ahead to 0.78
  directly behind (beyond 6 studs), so robots flow forward instead of
  U-turning for a slightly better orb.
- **Multi-orb routes.** For the best few first targets, a route is extended by
  nearby orbs that still fit (`depth` 1–2: most robots plan only the next orb, like players) and scored as value per second,
  charging only this load's share of the return trip. Exact full loads earn a
  bonus scaled by the playstyle's `fill` (always in full-load modes).
- **Awareness of other runners.** Robots publish their chosen target on a
  per-round board. A rival who has committed to the same orb and will arrive
  first makes it much less attractive; a tie makes it somewhat less attractive;
  arriving first barely matters. Players' intentions are unknown, so a player
  who is much closer simply looks likely to win it. Crowded areas away from
  banks and showers carry a soft penalty. Penalties never reach zero:
  legitimate races for valuable orbs and showers still happen, and nothing is
  reserved. Pickup arbitration is untouched.
- **Banking.** Reasons, in order: not enough time left (playstyle `margin`),
  full, a hot window on arrival with a big enough load (judged like a player:
  only for a window open or opening within the robot's `hotSense`, 2–3 s for
  most and 6 s for Hotshot, with a stable personal error of 15–35 % in its own
  travel-time estimate), the playstyle
  threshold, nothing in view fits the remaining capacity, or passing the bank
  with a respectable load. A near-free orb almost on the way may be picked up
  first. Mode rules (`botBankAdvice`) still decide whether a deposit is allowed.
- **Human-like imperfection without idling.** A stable per-robot misreading of
  each orb's worth (±55 %, deterministic, so it never dithers); imperfect aim
  (each robot steers to a point up to 4–5 studs from an orb and curves back if
  that pass misses); a 0.5 s delay before a newly spawned orb registers; a
  short re-orientation glance (0.38–0.48 s) after each completed objective,
  during which the robot keeps running; a turn-rate limit (4 rad/s) that carves
  wider arcs; dashing saved for rushing a load to the bank; and robots are
  solid (they steer around each other and players instead of passing
  through). No random inactivity, no fabricated score, no rubber-banding.
- **Give players room.** An orb within 25 studs of a player is treated as
  theirs: if the player would reach it first or about as soon, robots almost
  always leave it, otherwise they are less keen. Robots still race players
  for orbs elsewhere.
- **Failure memory.** Stalled or failed navigation abandons the objective and
  avoids that orb for 5 s × failures; unreachable elevated spots are shared
  arena knowledge for 7–30 s.

### Navigation (`BotNavigation`)

- Progress is measured toward the objective, not the next waypoint: no
  1.5-stud improvement for 1.5 s requests a path even for floor targets; 3.4 s
  abandons the objective.
- Paths survive small goal drift (max(3, 18 % of distance)), so moving storm
  orbs and the travelling vault no longer reset routes every tick.
- Corner cutting skips a waypoint when the next one is directly walkable.
- Steering keeps its detour side for 1.1 s, and the running heading turns at
  most 4 rad/s, slowing through sharp turns. If the heading is boxed in, the
  direct fan is tried.
- Optional keep-out circles (used for co-op holding, below).

### Playstyles (`Shared/BotPersonas`)

| Robot | Playstyle | Strategy |
| --- | --- | --- |
| Nova | Sweeper | Small sight, grabs what is near, most crowd-averse, 2-orb routes, banks at 8 |
| Bolt | Hunter | Widest sight, strongest preference for gold/purple, still contests valuable orbs |
| Comet | Hotshot | Watches the HOT countdown furthest ahead (6 s) and judges arrival best, times loads from 5 points, stages outside the circle |
| Pixel | Banker | Banks at 6, largest safety margin, low event appetite |
| Echo | Chaser | Strongest pull toward showers once they land (no head start), least contest-averse, likes powers |
| Dash | Hauler | Plans exact 12-point loads (2-orb routes), banks full hauls |

Speeds are 15.5–17.0 studs/s, average 16.25 (players run 20; old robots 16–21, average 18.5). The owner chose to ease the first calibration (average 16.75) by 0.5 stud/s; see "Owner easing" under Benchmarks. Differences
are in what each robot notices, values and commits to, not mainly in speed.
Each model carries an `OrbRushPlaystyle` attribute.

### Mode intelligence

- **Solo / Power Rush:** as above; power and capacity pickups are scored as
  objectives by their value and the playstyle's `powers` interest.
- **Team Rush:** teammates' declared targets are almost off-limits to each
  other (factor 0.12), which divides the field. The existing full-load team goal
  and runner relays are unchanged.
- **Vault Hunt:** the bank goal is the vault's predicted position at arrival
  from the published leg schedule (`ArenaIdentity.predict`), so robots meet the
  vault instead of chasing it.
- **Full Haul:** routes target exact capacity; when nothing in view fits, robots
  look across the arena instead of waiting at the bank; partial final-bank
  deposits in the last ten seconds as before.
- **Co-op Rush:** robots deposit freely while the deposit fits inside their fair
  share (goal ÷ seats, counting the hot rate). Beyond it they deposit only while
  the human players' banked total is at least 60 % of their pro-rata pace;
  otherwise they hold the load, keep out of the automatically capturing bank and
  ferry it toward a human, where the existing relay can pass it on. Five robots
  alone cannot fill a six-seat vault. With no humans present they play normally.

### Information the robots use

Only what a player can see or the HUD/minimap shows: runner positions, the
robots' own declared targets, announced showers, hot-window timing, the vault
schedule and co-op progress. No hidden spawn knowledge.

## Benchmarks

Headless Studio benchmark (`tests/bot-bench`): seeded, complete 90-second
rounds through the production round loop, arena builder, orb field, events,
scoring and bot modules on the real geometry, on assigned place
130425295935465 in a Play-mode server (discarded when play stops). Per arena:
6 modes × 4 seeds with six robots; Solo and a rotating mode × 2 seeds against
novice / typical / expert player-strategy proxies; Co-op with a typical and an
idle seated player. 39 matches × 6 arenas per implementation.

Run 5 (`results/full-run-5-eased.md`) compares frozen main `8342561` with eased
candidate `8305489` in the same Play session: 234 matched seed pairs,
468/468 matches, zero errors. All 97 mapped candidate scripts matched Git blob
SHA-1 before Play. Baseline modules were cloned from verified unchanged
sources, with the five changed existing server modules restored from main and
BotBrain excluded. Earlier runs 3 and 4 remain historical references at the
original average candidate speed of 16.75. Metric definitions:
`tests/bot-bench/README.md`.

These are **simulation results**: robot movement in the live game uses the same
scripted code path, but there are no humans, network, client physics or
rendering. Player-strategy proxies are scripted baseline-code robots, not humans.

### Confusion and inefficiency (per robot per 90 s round)

| | Fresh baseline | Eased redesign | Change |
| --- | ---: | ---: | ---: |
| No meaningful progress (s) | 35.15 | 2.93 | −92 % |
| Clustered away from banks/events (s) | 36.43 | 2.05 | −94 % |
| Pursuing an orb another robot also targets (s) | 51.62 | 2.65 | −95 % |
| Targets lost to a rival mid-pursuit | 6.31 | 3.19 | −49 % |
| Direction reversals | 69.78 | 4.60 | −93 % |
| Voluntary target switches per pickup | 0.23 | 0.18 | −23 % |
| Failed path requests | 1.14 | 0.77 | −32 % |
| Targets abandoned as stuck/unreachable | 1.54 | 0.60 | −61 % |
| Distance run (studs) | 1697.45 | 1309.75 | −23 % |
| Declared purposeful waiting (s) | 0 | 0.42 | |

No-progress time by arena (all-robot matches): Stadium 39.19 → 0.47,
Sky 33.94 → 2.73, Temple 39.76 → 0.27, Reactor 43.80 → 3.30,
Frost 10.72 → 1.70, Harbor 43.07 → 0.32. Legitimate clustering near banks,
relays and showers is reported separately and still occurs.

### Competitive level

| | Fresh baseline | Eased redesign |
| --- | ---: | ---: |
| Best robot per match (Solo, Vault Hunt, Power Rush) | 148.53 (sd 58.70) | 170.79 (sd 13.03) |
| Mean robot bank (all scenarios) | 86.90 | 144.37 |
| Within-match spread (CV) | 0.64 | 0.17 |
| Robots banking nothing (all-robot matches) | 17 / 864 | 0 / 864 |
| Full Haul: best robot hauls / mean robot hauls | 12.46 / 6.03 | 11.13 / 9.46 |
| Team Rush final margin | 103.50 | 53.92 |

The score a player must beat to win rises 15 % against this fresh baseline,
but is much more predictable. Per arena (best robot): Stadium 149.08 → 179.50,
Sky 129.25 → 169.17, Temple 151.58 → 168.25, Reactor 105.00 → 164.42,
Frost 201.42 → 175.25, Harbor 154.83 → 168.17. Frost is no longer an outlier.
The field below first place is stronger because robots rarely get stuck.

Player-strategy proxies (scripted, same code in both arms, 24 matches each):

| Proxy | Win share | Mean bank | Mean rank (of 6) |
| --- | --- | --- | --- |
| Novice (banks at 6, cyan) | .479 → .535 | 126.75 → 158.92 | 2.29 → 2.71 |
| Typical | .153 → .222 | 84.08 → 125.58 | 3.46 → 4.17 |
| Expert (aggressive) | .208 → .278 | 93.96 → 130.88 | 3.17 → 4.17 |

The mean proxy win share increases .280 → .345; all three improve relative
to the fresh frozen baseline. Ranks worsen despite better scores because
the rest of the field is stronger. These proxies are not human skill tiers.

### Mode outcomes

- Co-op: robots alone 24/24 → 24/24 filled; with a typical proxy
  12/12 → 12/12; **with an idle seated player 5/6 → 0/6**.
- Hot-bank deposits per robot 1.95 → 3.11; shortcut/route device uses
  0.64 → 1.35.
- Mean robot objective (all-robot matches): Solo 85.57 → 147.94,
  Team 95.68 → 155.92, Vault 84.16 → 135.01, Full Haul 6.03 → 9.46 hauls,
  Co-op 87.13 → 153.50, Power 82.50 → 152.95.

### Playstyles

Individual modes, six robots, 96 matches each (`results/full-run-5-eased.md`):

| Robot | Speed | Win share | Full hauls | Mean deposit | Hot share | Purple share | Shower pickups | Contested s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sweeper | 15.50 | .206 | 8.03 | 9.77 | .247 | .063 | 4.76 | **1.25** |
| Hunter | 17.00 | .158 | 8.32 | 10.83 | .210 | **.140** | 9.61 | 3.07 |
| Hotshot | 16.25 | .128 | 7.75 | 10.08 | **.276** | .079 | 5.08 | 2.69 |
| Banker | 16.25 | .209 | 6.68 | **9.16** | .232 | .062 | 4.63 | 2.24 |
| Chaser | 16.00 | .223 | 8.22 | 10.51 | .230 | .109 | **13.28** | 4.51 |
| Hauler | 16.50 | .076 | **9.29** | 10.70 | .214 | .078 | 5.34 | 2.42 |

Each specialist still leads its own measured trait. The largest win share is
.223 (about 1.34× a fair share); Hauler trades wins for complete loads.
Robot bank means range 132.90–149.94 (fresh baseline 72.67–105.20).

### Server cost

Authoritative 10 Hz score tick (all robots, arbitration) in Studio:
mean 0.738 → 0.773 ms, p95 1.852 → 1.775 ms, max 7.75 → 6.32 ms.
Path requests per robot per round 7.18 → 6.18.

### Owner easing

Commit `8305489` reduces every persona speed by 0.5 stud/s, average
16.75 → 16.25. No other strategic setting changes. The earlier run 4
candidate had stall 3.00 s, clusterBad 1.91 s, contested 2.56 s, best score
173.90, mean bank 147.30 and mean proxy win share .271. Run 5 at eased
speeds measures 2.93 s, 2.05 s, 2.65 s, 170.79, 144.37 and .345 respectively.
The winning bar is 1.8 % lower across these runs, not the predicted 4 %.
Novice proxy win share rises .333 → .535, expert .181 → .278, typical
falls .299 → .222. Idle-player co-op remains 0/6. All six playstyles retain
their characteristic leading trait.

Recommend retaining the owner easing. Run 5 confirms the major redesign
benefits survive, but it is a cross-session comparison against run 4, not
a controlled paired test isolating speed; fresh baseline scores also vary
between runs. The live-player acceptance below predates the speed easing.
No new human, mobile or multiplayer acceptance is claimed.

## Studio acceptance (actual game, normal input)

Historical pre-easing acceptance at candidate `4190459`. Assigned place
130425295935465 (universe 10780662936), cloud-backed Studio instance, all 97
mapped scripts verified equal to the then-current branch by full-source hash. `LOCAL • NO SAVE` profiles; no publish, save or production data access.
Normal mouse input on the lobby UI (Skip & join, vote chooser, arena and mode
tabs) and character navigation; one human + five robots per round. A read-only
observer (`tests/bot-bench/LiveObserver.luau`) sampled the real robot models
and their `OrbRushObjective` attribute every 0.5 s.

| Round | Mode / arena | Robot points | Robot still* | Crowded** | Notes |
| --- | --- | --- | --- | --- | --- |
| 1 | Solo / Neon Stadium | 159, 158, 157, 156, 148 | 0–1 % | 4–10 % | Hot deposit server-confirmed (9 → 13); 4 shower previews and events |
| 2 | Solo / Sky Circuit | 165, 160, 156, 149, 127 | 1–15 % | 4–8 % | Chaser and Hunter staged before showers; Banker's 15 % is final-bank seconds with nothing left to collect |
| 3 | Team Rush / Lost Temple | 185, 178, 177, 134, 130 | 0–6 % | 1–6 % | Team goal reached; two robot-to-player relay passes; capacity upgrades used |

\* share of samples moving < 0.5 stud in 0.5 s. \** two or more runners within
7 studs, including near the bank and the human. No script errors or warnings in
any round; every HUD audit reported zero flags. Robot scores fall inside the
benchmark ranges for those arenas.

Rendered evidence: Studio's screen capture shows the HUD, timer, leaderboard,
minimap and hot-bank feedback, but the 3D viewport captures white (the known
capture limitation recorded in earlier PRs; the owner has a manual workaround).
Robot motion and animation were therefore verified from runtime state, not from
images. Not covered live: Vault Hunt, Full Haul, Co-op and Power Rush (covered
by the benchmark), mobile/controller, multiplayer servers.

## Making the top robot beatable (run 7)

Owner goal: a player who banks 140–150 should be able to win, without slower
or visibly sluggish robots and without pauses. Findings
(`results/full-run-7-beatable.md`):

- Robots are movement-bound in a dense field (about 60 orbs, refilled within
  a second), so planning depth, value greed and bank thresholds barely move
  the top robot. Measured in Studio: speed −3 stud/s gives −12 % (rejected:
  sluggish); turning 4 rad/s −6 %; aim error, noticing delay and solid robots
  add little on their own.
- What changes outcomes for players is room: a stand-in calibrated to bank
  about 145 won 9/48 Solo matches without player room and 21/48 with a 25-stud
  room (average finish 3.2 → 2.2, its score ~150 → ~160), while the top robot
  stayed about 164–166.
- All-robot regression (156 matches): best robot 165.4, mean 143.3, stall
  0.6 s, bad clustering 0.3 s, reversals 1.2; co-op idle 0/6, absent 0/6,
  robots only 24/24; win share by playstyle .11–.22.

## Player-like perception (run 6)

Owner direction: make robots act as much like real players as possible,
without slowing them or adding pauses. Robots now see with a 200° cone,
line of sight and a 5 s memory, prefer orbs ahead of them, judge hot-bank
timing like a player, and get no head start on showers; sight is about 15 %
shorter. On run 5's seeds (`results/full-run-6-player-like.md`): no-progress
time 2.9 → 0.7 s, bad clustering 2.1 → 0.3 s, reversals 4.6 → 3.7, but the best
robot per match rose 170.8 → 175.8 and the mean robot 144 → 153. Hot deposits
were already near the chance rate, so the hot-timing change does not lower
scores. Lowering the top robot further needs a different lever (owner decision).

## Review fix: co-op pacing counts every seated human

Independent review of PR #122 found that co-op pacing counted humans only from
players who passed that tick's movement check, so a respawning, reset or
lag-rejected human briefly counted as "no humans" and robots banked freely; a
ferrying robot with no human in view also banked. `MatchSimulation` now counts
every seated participant (`BotPersonas.coopTally`), and a ferrying robot with
no human in view holds its load just outside the bank. A new harness case
(`absent`: a seated human who is never a valid contender) filled the vault on
6/6 arenas before the fix and 0/6 after; idle-player co-op stays 0/6 and
robots-only co-op 6/6 (`tests/bot-bench/results/coop-pacing-fix.md`). The
fallback wander target no longer divides by zero at the bank centre.

## Recommended separate balance decisions (not changed here)

- **Overall level.** Owner easing is implemented and benchmarked above. If further
  tuning is needed, use playstyle speeds rather than artificial idling. Bounded
  sight, glance and misjudgment remain the believability knobs.
- **Conservative play is still strong.** The novice proxy (bank at 6, take
  cyan) wins 53.5 % of its eased-candidate matches. That is a property of the scoring rules
  (12 capacity, cyan density near the bank, 1.5× hot windows), not of the
  robots; consider it in any future orb-value/capacity tuning.
- **Full Haul** robots now average 9.46 completed hauls (was 6.03) while the best
  robot is lower (11.13 vs 12.46). Check the mode feels fair with humans.
- **Co-op goal.** With fair-share pacing, a 30-per-seat goal requires the human
  to keep a reasonable pace. If that feels too hard for solo humans, lower the
  goal rather than the robots' share rule.
- **Playstyle visibility.** Each robot model carries `OrbRushPlaystyle`; showing
  it on the nameplate or podium would make the strategies legible to players.

## Limitations

- Benchmarks are headless simulations on real geometry. They exclude humans,
  latency, client physics and rendering; proxies are scripted baseline
  strategies.
- Robot win shares per playstyle use 96 matches each; differences of ±0.05
  are within noise.
- Studio acceptance (above) covers actual rounds with one human seat on the
  test machine; no physical device, multiplayer server or production data.
