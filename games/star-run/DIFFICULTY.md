# Star/Run difficulty curve (version 1)

Solo campaign flights follow one table, `src/shared/Curve.luau`. The goal is a continuous slope from training to a fully upgraded pilot, where every run earns something and no single win solves the game.

## What was wrong

Measured on revision 52 with `tests/career_sim.luau`: 180 simulated careers, 40 runs each, buying upgrades between runs.

- Sector 1 was the hardest part of the game. On a first run 3-15% of pilots cleared it and most died before the boss. Of the pilots who cleared it, most went on to win the campaign.
- After a first win, 99-100% of later runs were wins, with 10-20% of the Hangar bought. Insane was a 100% win at 10% Hangar.
- Three causes: XP cost stopped rising at 12, so late runs drafted about once a second (100-200 picks); ship damage grew 16x across a run while enemy strength about doubled, so the final boss lasted under a second; and a win paid about 1,100 Cores against 20-35 for an early loss.

## What changed

- **Sectors:** each has its own ship health, damage and boss hull. Sector 1 is gentler and its ships arrive more slowly; sectors 2-4 climb. Sectors 2-4 also allow 60 more seconds, because tougher bosses otherwise ended healthy flights on the clock.
- **Drafts:** the existing `balanced` policy spaces them out. A full campaign has about 42 picks instead of 100-200.
- **Pay:** smaller kill and sector bonuses, larger base pay. The first three runs average about 65 Cores and a win about 685.
- Hard and Insane keep their multipliers on top of the new table. Endless continues upward from the new sector 4.

Daily, Convoy, First Flight and flights suspended before this version keep their original rules.

## Result (180 careers, typical pilot)

| Runs | Average sectors before | after | Win rate before | after |
|---|---:|---:|---:|---:|
| 1 | 0.51 | 1.40 | 0% | 0% |
| 2 | 0.71 | 1.59 | 3% | 0% |
| 3 | 0.88 | 1.78 | 8% | 0% |
| 4-5 | 1.44 | 2.04 | 22% | 0% |
| 6-8 | 2.55 | 2.38 | 54% | 7% |
| 9-12 | 3.64 | 2.78 | 88% | 8% |
| 13-16 | 3.96 | 3.16 | 99% | 29% |
| 17-20 | 4.00 | 3.53 | 100% | 55% |
| 21-30 | 4.00 | 3.74 | 100% | 70% |
| 31-40 | 4.00 | 3.89 | 100% | 85% |

Most pilots reach the first boss on run 1 (88% of beginners, 97% of skilled pilots). The Hangar is about half bought by run 40 instead of 90%. Median first win: run 15 for beginners, 14 for typical pilots, 12 for skilled pilots. More than 99% of runs end in an affordable upgrade or a new best.

Hard and Insane still matter later: a typical pilot with 30% of the Hangar wins 88% on Normal, 62% on Hard and 19% on Insane (16 runs each, so these are rough).

## Limits

- Simulated pilots are a model of human mistakes, not players. SoloRunSectors and SoloRunWinRate report live flights in the same run bands (see FIRST_SESSION.md).
- Winning campaign scores are about 9% lower than before at 40% Hangar (fewer levels), so existing campaign records are harder to beat.
- Starting ships are close at 10% Hangar (44-60% wins). Wraith was at 33% until its volleys gained an extra missile that seeks a second target and its guns became 20% faster: now 48% at 10% Hangar and 76% at 30%. Vanguard is at 48% and 71%. Arcwing is at 44% and 72%, since its spare chain jumps strike the same target again. (240 flights each.)
- The December 11 pacing study declined slower drafts because sector difficulty was not retuned with them. This version changes both together.
- A pilot who never presses an ability usually dies about 47 seconds in, just before the first boss. Abilities are meant to matter, and First Flight teaches them.

`tests/curve.luau` fails if a wall or a solved game comes back.

## Moving ship

The ship now flies a path instead of holding one spot. Enemies lead their shots, so moving is not a dodge. Measured with 640 simulated flights at each Hangar level:

| Hangar bought | Average sectors, still | moving | Win rate, still | moving |
|---|---:|---:|---:|---:|
| 0% | 1.20 | 1.21 | 0% | 0% |
| 15% | 3.11 | 3.07 | 27% | 25% |
| 35% | 3.79 | 3.75 | 73% | 70% |

The win-rate gaps are within the noise of the test. First Flight takes the same 73 seconds.
