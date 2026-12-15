# Orb Rush bot benchmark (Studio, headless)

Seeded, complete 90-second rounds at an accelerated clock, using the production
round loop (`MatchSimulation`), arena builder (`RoundLayout`), orb field, events,
scoring and bot modules on the real arena geometry. Headless: no network,
rendering, Roblox character physics or humans. Not part of the shipped place.

- `Harness.luau` runs one match or a batch, observes every seat from outside the
  bot implementation and accumulates results for the session.
- `Dispatch.luau` lets player-strategy proxy seats run the frozen baseline
  decision code while the other seats run the implementation under test.
- `Report.luau` aggregates results into the statistics used in
  `docs/bot-intelligence.md`.
- `results/` keeps the summaries quoted in the docs.

## Running it in the assigned Studio place

1. In Edit mode create `ServerStorage.OrbRushBotBench` with these three files as
   ModuleScripts (`Harness`, `Dispatch`, `Report`).
2. Before changing any bot code, freeze the baseline: clone every ModuleScript in
   `ServerScriptService.GameServer` into `ServerStorage.OrbRushBotBench.Baseline`
   (`Harness.captureBaseline()` does this).
3. Start Play. In the Server data model:

```lua
local B=require(game.ServerStorage.OrbRushBotBench.Harness)
local R=require(game.ServerStorage.OrbRushBotBench.Report)
local list={}
for _,arena in ipairs({"stadium","sky","temple","reactor","frost","harbor"}) do
    for _,spec in ipairs(B.plan("candidate",arena,4)) do table.insert(list,spec) end
end
B.batch(list,true)
print(game:GetService("HttpService"):JSONEncode(R.summary(B.results.candidate)))
```

Use `"baseline"` for the frozen copy. `Bench.plan(impl, arena, seeds)` covers all
six modes with all-robot seats, Solo plus a rotating mode against novice /
typical / expert strategy proxies, and Co-op with a typical and an idle seated
player. Everything is discarded when play stops; remove the
`OrbRushBotBench` folder when finished.

## Metrics (per robot per 90 s round unless noted)

- `stall`: seconds with < 2 studs net movement over 1.5 s, no pickup, deposit
  or flight, away from the bank (`stallBank` is within 18 studs of it).
  `wait` is declared purposeful waiting (an announced shower or hot window).
- `clusterBad`: seconds with two or more other runners within 7 studs, away
  from the bank, relay, charge station and active/announced events
  (`clusterOk` is the same near those).
- `contested`: seconds pursuing an orb another robot also targets.
  `lostRaces`: targets collected by someone else while being pursued.
- `switches`: voluntary target changes while the previous target was still
  available. `reversals`: successive half-second movement legs in opposite
  directions.
- `navFail`, `pathReq`, `avoidAdds`: failed path requests, path requests and
  targets abandoned as unreachable/stuck.
- `hot`, `hotBonus`, `shortcuts`, `deposits`, `hauls`, `collected`, `bank`.
- `serverTickMs`: wall time of the authoritative 10 Hz score tick (includes all
  bots and pickup arbitration), Studio on the test machine.

Proxies are scripted baseline-code strategies with fixed profiles, not humans.
They are a fixed reference so baseline and candidate can be compared; they say
nothing definitive about human skill.
