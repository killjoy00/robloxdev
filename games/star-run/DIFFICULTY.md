# Star/Run difficulty curve (version 1)

Solo campaign flights follow one table, `src/shared/Curve.luau`. The goal is a continuous slope from training to a fully upgraded pilot, where every run earns something and no single win solves the game.

## What was wrong

Measured on revision 52 with `tests/career_sim.luau`: 180 simulated careers, 40 runs each, buying upgrades between runs.

- Sector 1 was the hardest part of the game. On a first run 3-15% of pilots cleared it and most died before the boss. Of the pilots who cleared it, most went on to win the campaign.
- After a first win, 99-100% of later runs were wins, with 10-20% of the Hangar bought. Insane was a 100% win at 10% Hangar.
- Three causes: XP cost stopped rising at 12, so late runs drafted about once a second (100-200 picks); ship damage grew 16x across a run while enemy strength about doubled, so the final boss lasted under a second; and a win paid about 1,100 Cores against 20-35 for an early loss.

## What changed

- **Sectors:** each has its own ship health, damage and boss hull. Sector 1 is gentler, sectors 2-4 climb.
- **Drafts:** the existing `balanced` policy spaces them out. A full campaign has about 42 picks instead of 100-200.
- **Pay:** smaller kill and sector bonuses, larger base pay. An early loss pays about 30-60 Cores and a win about 500-700.
- Hard and Insane keep their multipliers on top of the new table. Endless continues upward from the new sector 4.

Daily, Convoy, First Flight and flights suspended before this version keep their original rules.

## Result (180 careers, typical pilot)

| Runs | Average sectors before | after | Win rate before | after |
|---|---:|---:|---:|---:|
| 1 | 0.51 | 1.02 | 0% | 0% |
| 2 | 0.71 | 1.27 | 3% | 0% |
| 3 | 0.88 | 1.59 | 8% | 0% |
| 4-5 | 1.44 | 1.84 | 22% | 2% |
| 6-8 | 2.55 | 2.24 | 54% | 3% |
| 9-12 | 3.64 | 2.76 | 88% | 14% |
| 13-16 | 3.96 | 3.35 | 99% | 42% |
| 17-20 | 4.00 | 3.60 | 100% | 58% |
| 21-30 | 4.00 | 3.84 | 100% | 82% |
| 31-40 | 4.00 | 3.96 | 100% | 94% |

The Hangar is about half bought by run 40 instead of 90%. Median first win: run 15 for beginners, 13 for typical pilots, 10 for skilled pilots.

## Limits

- Simulated pilots are a model of human mistakes, not players. Check the slope against first-session analytics once there is data.
- Winning campaign scores are about 7% lower than before (fewer levels), so existing campaign records are harder to beat.
- Arcwing starts weaker than other ships (35% wins against 57-73% at 10% Hangar) and catches up by 30%.
- Auto upgrades almost never triggers: with fewer drafts, plain-stat hands are rare.
- The December 11 pacing study declined slower drafts because sector difficulty was not retuned with them. This version changes both together.

`tests/curve.luau` fails if a wall or a solved game comes back.
