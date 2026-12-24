# Badges

The game already checks for these five moments, but awards nothing yet: every ID in `src/server/BadgeAwards.luau` is 0, and 0 means skip.

To turn one on, create it in Creator Hub (Engagement › Badges), then paste its ID into `B.List`. Check Creator Hub for any creation fee before you confirm.

| Badge | Description to paste | Earned when | Icon brief (512×512, readable inside a circle) |
|---|---|---|---|
| First Bank | Bank your first orbs. | A deposit scores at least 1 point in a match. | One cyan orb dropping into the round gold bank, seen from above on dark navy. |
| First Win | Win a round. | You finish a full round as a winner. Shared team and co-op wins count. | A robot on the top podium step with one arm raised, gold light behind. |
| Hot Bank | Bank while the bank is hot for bonus points. | A deposit is paid at the hot rate. | The gold bank glowing orange with heat rings and three orbs landing in it. |
| Last-Second Bank | Bank with one second or less on the clock. | A deposit scores with 1.0 seconds or less left, on the server's clock. | An orb crossing the bank's edge inside a red timer ring that is almost empty. |
| All Six Arenas | Finish a round in all six arenas. | You have finished a full round in Neon Stadium, Sky Circuit, Lost Temple, Reactor Core, Frost Station and Sunset Harbor. | Six small coloured gems, one per arena, in a ring around a gold orb. |

## Good to know
- **Arena progress starts now.** Arenas finished before this update were never recorded, so returning players start this badge at 0 of 6.
- **Joining late:** a round you jump into partway can earn the three deposit badges, but not First Win or All Six Arenas ([late-join.md](late-join.md)).
- **If Roblox's badge service fails,** the server tries three times in the background and the match carries on. Earning it again later tries again.
- **Icons:** keep words out of them and leave the outer edge plain, because Roblox crops icons to a circle.
