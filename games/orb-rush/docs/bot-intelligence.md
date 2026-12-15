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
- **Bounded awareness.** Ordinary orbs are noticed within 28–40 studs (purple
  1.45×, gold 1.15×); announced and active event showers are known everywhere,
  as they are to players. If nothing is in view the robot looks across the arena
  rather than idling.
- **Multi-orb routes.** For the best few first targets, a route is extended by
  nearby orbs that still fit (`depth` 2–3) and scored as value per second,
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
  full, a hot window on arrival with a big enough load, the playstyle
  threshold, nothing in view fits the remaining capacity, or passing the bank
  with a respectable load. A near-free orb almost on the way may be picked up
  first. Mode rules (`botBankAdvice`) still decide whether a deposit is allowed.
- **Human-like imperfection without idling.** A stable per-robot misreading of
  each orb's worth (±38 %, deterministic, so it never dithers); a short
  re-orientation glance (0.38–0.48 s) after each completed objective, during
  which the robot keeps running; a turn-rate limit (7.5 rad/s) that slows sharp
  turns. No random inactivity, no fabricated score, no rubber-banding.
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
  most 7.5 rad/s, slowing through sharp turns. If the heading is boxed in, the
  direct fan is tried.
- Optional keep-out circles (used for co-op holding, below).

### Playstyles (`Shared/BotPersonas`)

| Robot | Playstyle | Strategy |
| --- | --- | --- |
| Nova | Sweeper | Small sight, dense nearby clusters, most crowd-averse, 3-orb routes, banks at 10 |
| Bolt | Hunter | Widest sight, strong preference for gold/purple, still contests valuable orbs |
| Comet | Hotshot | Times loads for the 1.5× windows from 5 points, collects only routes that finish in time, stages outside the circle |
| Pixel | Banker | Banks at 7, largest safety margin, low event appetite |
| Echo | Chaser | Moves to announced shower locations before they land, least contest-averse, likes powers |
| Dash | Hauler | Plans exact 12-point loads (3-orb routes), banks full hauls |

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
scoring and bot modules on the real geometry, on the assigned place
130425295935465 in a Play-mode server (discarded when play stops). Per arena:
6 modes × 4 seeds with six robots; Solo and a rotating mode × 2 seeds against
novice / typical / expert player-strategy proxies; Co-op with a typical and an
idle seated player. 39 matches × 6 arenas per implementation. The frozen
baseline (main `8342561`) and the candidate ran in the same session with the
same seeds (`results/full-run-3.md`); the final candidate revision was re-run
on the same seeds (`results/full-run-4-final.md`) and is quoted below. Metric definitions:
`tests/bot-bench/README.md`.

These are **simulation results**: robot movement in the live game uses the same
scripted code path, but there are no humans, network, client physics or
rendering. Player-strategy proxies are scripted baseline-code robots, not humans.

### Confusion and inefficiency (per robot per 90 s round)

| | Baseline | Redesign | Change |
| --- | ---: | ---: | ---: |
| No meaningful progress (s) | 34.7 | 3.0 | −91 % |
| Clustered away from banks/events (s) | 35.2 | 1.9 | −95 % |
| Pursuing an orb another robot also targets (s) | 50.3 | 2.6 | −95 % |
| Targets lost to a rival mid-pursuit | 6.4 | 3.2 | −49 % |
| Direction reversals | 68 | 4.5 | −93 % |
| Voluntary target switches per pickup | 0.23 | 0.18 | −22 % |
| Failed path requests | 1.10 | 0.78 | −29 % |
| Targets abandoned as stuck/unreachable | 1.55 | 0.58 | −63 % |
| Distance run (studs) | 1697 | 1339 | −21 % |
| Declared purposeful waiting (s) | 0 | 0.45 | |

No-progress time by arena: Stadium 40.1 → 1.0, Sky 33.6 → 3.4, Temple 37.7 → 0.3,
Reactor 45.3 → 2.6, Frost 11.4 → 1.4, Harbor 38.9 → 0.5. Legitimate clustering near
banks, relays and showers is reported separately and still occurs.

### Competitive level

| | Baseline | Redesign |
| --- | ---: | ---: |
| Best robot per match (Solo, Vault Hunt, Power Rush) | 158 (sd 54) | 174 (sd 13) |
| Mean robot bank | 88.8 | 147.3 |
| Within-match spread (CV) | 0.65 | 0.16 |
| Robots banking nothing | 17 / 864 | 0 / 864 |
| Full Haul: best robot hauls / mean robot hauls | 12.7 / 6.4 | 11.0 / 9.3 |
| Team Rush final margin | 77 | 43 |

The score a player must beat to win (the best robot) rises 10 % on average and
becomes predictable instead of swinging between 65 and 220. Per arena (best
robot): Stadium 163 → 180, Sky 143 → 169, Temple 149 → 172, Reactor 130 → 171,
Frost 208 → 181, Harbor 157 → 170. Frost Station, previously the hardest, is no
longer an outlier. The average robot is much stronger because no robot is
stuck; the field is more competitive below first place.

Player-strategy proxies (scripted, same code in both arms):

| Proxy | Win share | Mean bank | Mean rank (of 6) |
| --- | --- | --- | --- |
| Novice (banks at 6, cyan) | .52 → .33 | 143 → 135 | 2.2 → 3.5 |
| Typical | .15 → .30 | 75 → 144 | 3.3 → 3.3 |
| Expert (aggressive) | .08 → .18 | 79 → 118 | 3.7 → 4.7 |

Proxies score more because robots no longer swarm their targets; their average
chance of winning is about the same (.25 → .27), and the more skilful proxies
are no longer punished relative to the passive one.

### Mode outcomes

- Co-op: robots alone 23/24 → 24/24 filled (no humans: unchanged rules); with a
  typical proxy 12/12 → 12/12; **with an idle seated player 5/6 → 0/6**.
- Hot-bank deposits per robot 2.0 → 3.2; shortcut/route device uses 0.6 → 1.3.
- Mean robot objective: Solo 85 → 148, Team 95 → 157, Vault 89 → 140,
  Full Haul 6.4 → 9.3 hauls, Co-op 99 → 159, Power 80 → 159.

### Playstyles

Individual modes, six robots, 96 matches each (`results/full-run-4-final.md`):

| Robot | Win share | Full hauls | Mean deposit | Hot share | Purple share | Shower pickups | Contested s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sweeper | .18 | 8.1 | 10.1 | .23 | .06 | 4.8 | **1.4** |
| Hunter | .11 | 8.4 | 10.6 | .24 | **.14** | 9.6 | 3.3 |
| Hotshot | .16 | 7.8 | 10.1 | **.27** | .07 | 4.9 | 2.8 |
| Banker | .21 | 6.6 | **9.0** | .23 | .06 | 4.8 | 2.2 |
| Chaser | .27 | 8.4 | 10.6 | .25 | .11 | **13.5** | 4.3 |
| Hauler | .07 | **9.4** | 10.6 | .22 | .08 | 5.2 | 2.2 |

Each specialist leads its own trait. No robot wins more than ~1.6× a fair
share (the baseline's Pixel won .30). Hauler trades wins for complete loads; a
small future speed nudge can lift it if desired. Robot bank means range
135–154 (baseline 76–103).

### Server cost

Authoritative 10 Hz score tick (all robots, arbitration) in Studio:
mean 0.58 → 0.60 ms, p95 1.44 → 1.39 ms, max 4.7 → 4.2 ms. Path requests per
robot per round 7.2 → 6.3.

## Studio acceptance (actual game, normal input)

Assigned place 130425295935465 (universe 10780662936), cloud-backed Studio
instance, all 97 mapped scripts verified equal to this branch by full-source
hash. `LOCAL • NO SAVE` profiles; no publish, save or production data access.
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

## Recommended separate balance decisions (not changed here)

- **Overall level.** If the owner wants the winning bar exactly where it was,
  the single cleanest knob is the playstyle speeds in `BotPersonas` (−0.5 stud/s
  ≈ −4 % best-robot score). Bounded sight, glance and misjudgment are the
  believability knobs; prefer them over adding idling.
- **Conservative play is still strong.** The novice proxy (bank at 6, take
  cyan) wins ~40 % of its matches. That is a property of the scoring rules
  (12 capacity, cyan density near the bank, 1.5× hot windows), not of the
  robots; consider it in any future orb-value/capacity tuning.
- **Full Haul** robots now average 9.6 completed hauls (was 6.4) while the best
  robot is lower (10.9 vs 12.7). Check the mode feels fair with humans.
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
- Studio acceptance (below) covers actual rounds with one human seat on the
  test machine; no physical device, multiplayer server or production data.
