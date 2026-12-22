# Star/Run continuation acceptance (December 11, 2026)

## 1,152-run paired pacing experiment

**Superseded for solo campaign (December 22):** slower drafts now ship together with retuned sectors. See [DIFFICULTY.md](DIFFICULTY.md). The results below used the original sectors.

CI 48860869479 / Star/Run job 150251217930, head 1b164a2f26cf6e3465b7d88ad711baae33abe277. All five build/planning jobs passed. 32 paired seeds, three policies, four progress populations, three input strategies. Veteran and Convoy ship rotation covers all seven chassis; fresh/starter use Vanguard. Convoy uses the actual standardized Hangar ranks.

| Reactive population | Legacy wins / drafts | Balanced wins / drafts | Early/late wins / drafts |
|---|---:|---:|---:|
| Fresh | 13/32 / 44.3 | 4/32 / 13.9 | 2/32 / 15.3 |
| Starter | 16/32 / 54.0 | 9/32 / 16.5 | 12/32 / 22.2 |
| Veteran | 32/32 / 168.2 | 32/32 / 40.1 | 32/32 / 42.8 |
| Convoy | 32/32 / 102.4 | 32/32 / 33.4 | 32/32 / 36.6 |

Fresh first-sector clears 29/32 across all policies; starter 30/32. Defensive strategy: fresh 5/2/2 wins, starter 5/1/4, veteran and Convoy 32/32 across policies. Passive fresh/starter 0/32 across policies; passive veteran 15/4/4. This isolates the main regression to later build progression, not the first boss. Do not promote either new candidate on these results alone. Next matrix compares two additional test-only policies: banked (legacy XP cost, paced decisions) and moderate (intermediate XP cost and intervals), and reports paired score deltas among mutually winning runs. A shared score formula does not itself demonstrate comparable competitive outcomes. No changes to saved policy versions, Daily rules, or production score stores are authorized by this experiment.

## Actual Studio observations

Studio place 94083437446941, universe 10780526228, reports revision 41. The last verified publication receipt was revision 39; four key scripts matched main in the open place. No new place saved or published. Desktop and iPhone 17 Pro landscape simulation (device preset 874x402, reported client viewport 750x381) showed working HUD but blank world/arena capture. Input tools reported success without a confirmed button action. On the iPhone, the actual existing launch RemoteEvent and guide request, sent only after verifying Studio practice and no existing run, produced an authoritative First Flight guide and combat state. The QA overlay covered the first ability and the long header truncated in landscape. These are distinct from source-only and simulated journey evidence. Candidate build still requires isolated rendered testing, real touch/controller input, full co-op, physical Gravity Hop, production leaderboard and live badge acceptance. Do not enable production API access for Studio tests.

## 1,920-run final release decision

Verified all five build/planning jobs on cd52319; publish skipped. Job 150269891738, workflow 48865838860. The fresh reactive legacy/Balanced/earlylate/banked/moderate win counts were 13/4/2/7/2 out of 32; starter 16/9/12/11/11. Veteran and reactive Convoy won all 32 under every policy. All policies preserved first sector counts, but later power and score diverged. Veteran paired winning-run score differences ranged from -1,835 to -1,984 points versus legacy; Convoy from -649 to -756. Do not admit any of these policies to new ranked flights or normal simulator flights. The pre-PR XP curve, score formula, routes, and difficulty remain controlling. Existing versioned policy checkpoints remain readable without migration. No live experiment or ranking reset. This is an explicit non-promotion decision, not a successful balance optimization.

Reduce friction without changing the rules: show the exact number of immediate banked upgrades during a continuous draft session, preserve scrolling per hand, support keyboard 1–4 selection, and bind new-client draft actions to a server hand receipt (including rerolls and removes). Old string requests retain existing legality checks. Tutorial/daily/legacy checkpoint behavior remains supported. Resolve the early ordinary-flight and rival beam hints so actual ready counters take precedence. No new analytics events or live experiments without approval; current telemetry source has bounded per-flight completion and sector events, but live dashboard acceptance is separate.
