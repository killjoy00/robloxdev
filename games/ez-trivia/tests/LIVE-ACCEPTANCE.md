# Showtime expansion live acceptance
Automated pass requires rules/compile/Rojo and exact published place confirmation. Do not mark live rows passed without observed client evidence.

| Check | Procedure | Expected |
|---|---|---|
| 2-client desktop | Studio Server & Clients, 2 clients; launch from lobby | Both spawn with one first-show entry and auto OFF; leave queue, join one show, turn AUTO ON separately, skip one show and resume automatically; no obstructed answer pads |
| 3-client team | Vote Team with 3, split 2/1; one disconnects | Fixed starting-slot normalization; empty team incomplete; no duplicate team wins |
| Survival | Vote Survival; deliberately miss 3 times; correct remaining contestants | Lives decrement on server lock, elimination returns to lobby, simultaneous last-life ties resolve correctly, spectators can watch; no classic record pollution |
| Rapid | Vote Rapid Fire | 5 short distinct text questions, 9-second timer; score and podium after Q5; no classic leaderboard changes |
| Arcade & secrets | Perfect warm-up, Lightning, Flag Quest; find stars, enter both rooms, rejoin | Visuals readable; prizes once and persisted, vault locked until 5 stars, exit returns to lobby |
| Mobile | Studio Device Simulator phone portrait and landscape; actual phone if available | Portrait: text above all four visible pads. Landscape: text beside all four visible pads. Long answers wrap and scroll without hiding text; READ +, HIDE, resize, native joystick and jump work. Flag/diagram art remains visible. Test a long question and complete a full match on each orientation. |
| Controller | Controller Emulator and actual controller | Native movement; RB focus, X/Y question size, prompt activation, close dialogs |
| Purchase | Non-owner account opens Career, prompts 99-Robux Showtime Style Pack; cancel first; use approved test account for actual purchase only if owner authorizes spending | Cancel grants nothing. Verified paid ownership grants exact existing premium cosmetics only, persisted after reconnect |
| Multiplayer persistence | Complete public match, earn prize, reconnect another server | All existing profile data retained, receipts idempotent, mode stats and cosmetics correct |
| Private room | Two actual Roblox friends accept invite and transfer to reserved server, then return | Access restricted to invited members; no competitive rewards |
| Audio and visuals | Lobby, arena and watch view; mute/unmute | Distinct lounge loop if approved, correct arena theme, no leaking audio or obstructed paths |
| Analytics | Play a new session through first answer and second match | Events appear in Creator Hub; no duplicate steps |
Do not spend Robux, mutate a user's live profile, or change visibility as part of unattended verification. Studio instructions: https://create.roblox.com/docs/studio/testing-modes.

## Lobby readability follow-up
- With Roblox global chat open in a graphical client, wait for the next-show ballot. Test portrait and landscape touch using Studio device simulation, optionally supplementing with a physical phone. Chat must disappear while voting; tap all category/mode buttons, close the ballot, and confirm prior chat state returns. Reopen using VOTE / MODES in the bottom dock. Check portrait and landscape; opening an activity or starting a match closes the ballot and restores chat. Verify gamepad navigation to the dock and ballot.
- From spawn, central runner and the side stations, inspect the raised central live/vote screen, all six elevated kiosk marquees, front displays, counter labels and approach markers. Check signage at avatar eye height and with a normal third-person camera. No new collision or touch barriers.
- In solo matches check that Nova sometimes moves before another bot and sometimes selects a wrong answer while another is correct. The displayed locked platform must agree with the score/reveal. Existing per-tier accuracy is unchanged.

## First public show and winner ceremony
Fresh account: verify the initial one-show queue and optional vote, guide enabled, movement to each answer pad, moving off a pad, changing choice, locking at zero, correct/miss/no-pick reveal feedback and first-match completion. The guide should be off only after a completed public match with two distinct regulation answers locked and a confirmed profile save. Complete an all-no-pick show and verify the guide persists after reconnect; complete a qualifying show and check graduation, then replay via GUIDE. Exiting early, a save failure, spectator prediction and private practice must not graduate. Check all four modes including eliminated Survival participants. Verify winner camera and all three podium spots in portrait/landscape, clear names, shared victory/team draw/no-winner and private practice wording, close/reopen results, mute, and Play Again without auto-enrollment. Play a second complete show and confirm no stale guide highlight, podium effects, or camera override. Record screenshots and actual session results.

## Continuation acceptance (not yet observed)
- Join mid-show, tap WARM-UP, keep the one-show queue active; verify warm-up cancels at admission without changing AUTO. Repeat with explicit leave queue, AUTO on, ordinary arcade and one-human bot fill.
- For a seven-way shared result page through all winners; check personal XP, trophy/reward count and graduation only after the match receipt is confirmed. Test late receipt and save failure; physical stage remains three podium slots.
- Across consecutive public shows verify recent-120 preference, fallback and distinct in-show questions; Daily remains unchanged. Measure real pad travel and reading before any timer adjustment.

- Verify the finale anticipation → finalists → winner → settled beats; first 1.8 seconds briefly stabilize only the three podium contestants. Close must release immediately; respawn, disconnect and next phase must restore the captured root. Reduced-motion mode skips local camera interpolation/card scaling/confetti and requests hold release; shared server lighting and particles remain common to all players. Test both arena and follow preference, reopening results, closing with countdown visible, and repeated matches.
- Confirm A/B/C/D + distinct shape markers match the stage, mobile cards and answer reveal, including long and visual questions. First-guide lock progress remains in the revealed explanation rather than relying on the brief intro. No public question timer change.

- Exercise cancel/rejoin while a warm-up timeout/reveal callback is pending; verify neither a stale callback nor an old answer token can advance a replacement session. Verify an ordinary arcade still blocks admission, while a late-arrival warm-up yields only to an actually queued show. Check confirmed receipt idempotence and an older late save response cannot replace a newer match's displayed receipt.
