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
  each orb's worth (±32–38 %, deterministic, so it never dithers); a short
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

Speeds are 16.0–17.0 studs/s (players run 20; old robots 16–21). Differences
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

BENCHMARK_RESULTS

## Recommended separate balance decisions (not changed here)

RECOMMENDATIONS

## Limitations

LIMITATIONS
