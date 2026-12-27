# First session and Convoy testing

## What a new player sees

New pilots start in First Flight, not the Starport. The rules are in `src/shared/Arrival.luau`:

- It starts once the save has loaded, the player's `Presence` is Connected (so a pre-roll ad can't cover it) and the join link has been read. If `Presence` never reports, it starts after 60 seconds.
- It never starts for a pilot who has finished or skipped First Flight, a suspended run, a failed save load, or someone who joined from a Convoy invite.
- It starts once per visit. Leaving the flight goes to the Starport and stays there. A pilot who leaves the game before finishing or skipping gets it again next visit.
- **Skip intro** stays on screen during the fight and on the upgrade cards.

In Studio, set the workspace attribute `ReturningPilot` to true before pressing Play to start in the Starport instead.

After a pilot's first World 1 win, the Starport offers a Convoy once per profile. Pilots who won World 1 before this update don't get it.

The Convoy shortcut opens the local server roster. First-time players may train or skip. Invite friends after joining the queue. Invitations only open the panel. Both pilots must be eligible and join the same server, and only the captain can launch. Invite acceptance never grants a seat or moves a profile.

## Measurement

Inspect Creator Dashboard custom events for the published experience. ObservationStarted marks first observation after this update, including existing accounts. Compare ReturnedD1 and ReturnedD7 with that day's denominator one or seven UTC days earlier, using completed days. These are first observed sessions, separate from Roblox's native new-user retention. SessionSeconds counts elapsed time from profile readiness to departure. Delivery is best effort.

- FirstFlightCompleted requires a saved ejection. FirstFlightSkipped requires a saved onboarding skip. Exiting an optional replay never counts as a skip. Each can happen once, including later completion after skipping. TrainingFinished alone includes early losses.
- **First Flight changed in the first release after revision 142** (built 2026-12-26). Before it, a new player had to press two buttons to begin, so FirstFlight counts left out anyone who quit in the Starport. Now everyone new starts it. Expect more starts and more skips, and a lower completion rate from the same players. Don't compare FirstFlight rates across that release. What each event means has not changed.
- JoinSource fires once per visit when someone arrives from a tagged link. The tag is in CustomField01 as "Source - name". Players who join without a tag send nothing.
- FirstAbilityActivated requires a successful server cast, including guided defense or a wing cast.
- FirstBossReached and FirstBossDefeated refer to the real sector one boss. Training is excluded.
- SoloRunSectors and SoloRunWinRate fire once when a solo campaign flight ends. Their average is sectors cleared and win rate. Break them down by Run (bands 01 to 41+, matching DIFFICULTY.md), Difficulty and Ship. The run number is the pilot's saved flight count plus one, so Daily and Convoy flights also advance it. Flights abandoned without ending are not counted.
- FirstPermanentUpgrade requires a confirmed Hangar purchase. FirstRunStarted and SecondRunStarted count new committed launches across solo, Daily and Convoy. Session restores and reconnects do not advance them.

Flags persist with fenced profile saves and a best-effort departure write. Abrupt server loss can lose recent flags. No simulator, Studio or unsaved practice events. No new remote analytics input or external service.

## Marketing links

Create a Share Link in Creator Hub and set its launch data to a short tag, for example `yt_trailer` or `src=yt_trailer`. A tag is up to 32 letters, numbers, dashes and underscores; anything else is counted as `other`. Never put anything about a player in a tag. The Convoy invite tag `star-run-convoy-v1` still opens the Convoy panel. `friend_invite` is already used by invites sent from the Wingmate paint screen. Studio sends no events.

## Published-client checks still required

1. Test phone and desktop with a fresh profile. Verify the two beam prompts, green feedback and transition to the first draft. Confirm the training grant once and the event split after a skip and replay.
2. Exercise a real invite, full and stale queues, a denied invitation, a captain departure and same-server rejoin within 75 seconds. Check the original reward receipt.
3. Follow discovery/TRAILER_CAPTURE.md for the storefront. Record actual rendered play and verify all HUD and audio without the Studio QA overlay. Retain original footage and the place revision. Do not use fixture scenes as gameplay.
