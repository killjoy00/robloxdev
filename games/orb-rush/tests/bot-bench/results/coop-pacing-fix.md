# Co-op pacing fix verification — 2026-12-15

Review finding (PR #122): co-op pacing counted humans only from players who
passed that tick's movement check, so a seated human who was respawning,
reset for leaving the arena, or lag-rejected counted as "no humans" and
robots banked freely; a ferrying robot with no human in view also banked.

Fix: `MatchSimulation` counts every seated participant via
`BotPersonas.coopTally`; a ferrying robot with no human in view holds its load
just outside the bank instead of banking.

Harness case `absent`: one seated human with a score but no position, never a
contender (worst case of the leak). Studio place 130425295935465, Play-mode
server, Co-op seed 54200 on every arena; "pre-fix" is the same code with only
the two changes reverted in a sandbox copy. 24 matches, 0 errors.

| Arena | Pre-fix absent | Fixed absent | Fixed idle (seed 54100) | Fixed robots only (41017) |
| --- | --- | --- | --- | --- |
| Stadium | 784/180 filled | 126 | 115 | 986 filled |
| Sky | 695/180 filled | 122 | 136 | 855 filled |
| Temple | 803/180 filled | 113 | 118 | 963 filled |
| Reactor | 796/180 filled | 114 | 96 | 923 filled |
| Frost | 725/180 filled | 115 | 120 | 1015 filled |
| Harbor | 698/180 filled | 109 | 122 | 929 filled |

Pre-fix 6/6 filled without the human; fixed 0/6 (absent) and 0/6 (idle);
robots-only co-op unchanged (6/6). Individual robots stop at 14–36 points
(fair share 30): a pickup made on the way to an approved deposit can push one
deposit slightly past the share; the shared total stays far below the goal.
