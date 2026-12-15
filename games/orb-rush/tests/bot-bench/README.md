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
2. Freeze the real baseline, main `8342561`, under
   `ServerStorage.OrbRushBotBench.Baseline`. If the Studio scripts already
   contain the redesign, clone only ModuleScripts from verified
   `GameServer`, exclude `BotBrain`, and replace `Bots`, `BotNavigation`,
   `BotPresentation`, `ArenaIdentity` and `MatchSimulation` with their exact
   source from `8342561`. Verify the remaining source hashes against main.
   Do not capture a clone of the redesigned modules as a placeholder: the
   frozen proxy Bots will wait for BotBrain, which is absent from its sandbox.
   `Harness.captureBaseline()` is only appropriate when called in Edit mode
   on the actual baseline before changing any bot code.
3. Verify all mapped candidate script hashes, local/no-save isolation and
   Studio target. Start Play, attach a client-side VirtualUser Idled handler
   to avoid the 20-minute Studio idle kick, then run in the Server data model.
   Run both arms with the same seeds; split into bounded chunks and check
   progress/errors after each. Do not stop Play until both reports are saved:

```lua
local B=require(game.ServerStorage.OrbRushBotBench.Harness)
local R=require(game.ServerStorage.OrbRushBotBench.Report)
for _,impl in ipairs({"baseline","candidate"}) do
    for _,arena in ipairs({"stadium","sky","temple","reactor","frost","harbor"}) do
        print(B.batch(B.plan(impl,arena,4),true))
    end
    print(game:GetService("HttpService"):JSONEncode(R.summary(B.results[impl])))
end
```

`Bench.plan(impl, arena, seeds)` covers all
six modes with all-robot seats, Solo plus a rotating mode against novice /
typical / expert strategy proxies, and Co-op with a typical, an idle and an
`absent` seated player (seated with a score but never a valid contender). Verify 234 results per implementation, zero errors and pairwise equality of
arena, mode, seed and proxy before comparing. Runtime results are discarded
when Play stops; remove the Edit-mode `OrbRushBotBench` folder afterward and
recheck candidate script hashes. Do not save or publish the Studio place.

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
