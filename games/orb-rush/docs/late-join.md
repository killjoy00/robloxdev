# Jump in: late arrivals take over a robot

Written before the code (2026-12-24).

## The swap
- **Offer:** a player in the lobby sees **Jump in** while a round is playing, at least 20 seconds are left and a robot is still in it. The server checks all three again when they press it.
- **One step:** the server removes the robot and seats the player without pausing in between, so two players can never get the same robot. The second player gets the next robot, or stays in the lobby if none is left.
- **The player gets:** the robot's seat and team, that seat's starting spot, 0 points, 0 carried, the normal 12 capacity and a ready dash.
- **The player does not get:** the robot's points, carried orbs, extra capacity or power-up.
- **Which robot:** the one with the lowest score, so the leading robot is the last to go. In Team Rush, it comes from the team with fewer humans first.

## What happens to the robot's points

| Mode | Banked points | Why nothing is lost, copied or given away |
|---|---|---|
| Solo Rush | Leave the standings with the robot | Scores are personal. The newcomer starts at 0 and everyone else keeps theirs. |
| Power Rush | Same as Solo | The robot's active power-up ends too. |
| Vault Hunt | Same as Solo | The vault schedule does not change. |
| Full Haul | Full hauls and points leave with the robot | The newcomer starts at 0 hauls. |
| Team Rush | Stay in the team total, in the same "departed" total used when a human leaves | The team score is identical before and after. Full loads already counted toward the team magnet stay counted. |
| Co-op Rush | Stay in the shared vault | The vault is one shared number, and the goal does not change because the number of seats does not. |

- **Carried orbs:** forfeited, the same as when a human leaves.
- **Orb supply:** it depends on the number of runners. One leaves and one joins, so it stays the same. The robot's carried orbs were already replaced when it picked them up.

## Reconnecting players come first
- Someone who drops out keeps their own seat and points for 20 seconds, as today. That seat stays empty and is never offered.
- After 20 seconds they can jump in like anyone else, starting from 0. In Team and Co-op, what they banked before stays with the team.

## Partial rounds: points only (owner approved, 2026-12-24)
A round joined late counts the points, not the match.

- **Counts:** banked points, orbs and deposits, for XP (1 per point), seasons, career totals and the point, orb and deposit goals. The deposit badges (First Bank, Hot Bank, Last-Second Bank) can be earned.
- **Does not count:** a win, a completed match or its 50 XP, match goals, personal bests, the solo leaderboards, First Win, or progress toward All Six Arenas.
