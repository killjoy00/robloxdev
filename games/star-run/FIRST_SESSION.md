# First session and Convoy testing

The Convoy shortcut opens the local server roster. First-time players may train or skip. Invite friends after joining the queue. Invitations only open the panel. Both pilots must be eligible and join the same server, and only the captain can launch. Invite acceptance never grants a seat or moves a profile.

Under Lounge → Settings & Social → Auto upgrades, opt into basic stat picks and routine repairs. The default is off. Only ordinary solo campaign hands generated after level four qualify, and every card in the hand must be a basic stat or repair. In practice that is a late-run convenience: Studio simulation (December 22, four seeds per profile) found no automatic picks for fresh or one-third Hangar profiles through level 103, and a first pick around levels 121-127 with a maxed Hangar. Keep the existing cost, reward, score and draft logic. Multiple queued choices stop at the first protected hand or eight automatic choices. Manual rerolls and removes always surface their replacement hand.

## Measurement

Inspect Creator Dashboard custom events for the published experience. ObservationStarted marks first observation after this update, including existing accounts. Compare ReturnedD1 and ReturnedD7 with that day's denominator one or seven UTC days earlier, using completed days. These are first observed sessions, separate from Roblox's native new-user retention. SessionSeconds counts elapsed time from profile readiness to departure. Delivery is best effort.

- FirstFlightCompleted requires a saved ejection. FirstFlightSkipped requires a saved onboarding skip. Exiting an optional replay never counts as a skip. Each can happen once, including later completion after skipping. TrainingFinished alone includes early losses.
- FirstAbilityActivated requires a successful server cast, including guided defense or a wing cast.
- FirstBossReached and FirstBossDefeated refer to the real sector one boss. Training is excluded.
- FirstPermanentUpgrade requires a confirmed Hangar purchase. FirstRunStarted and SecondRunStarted count new committed launches across solo, Daily and Convoy. Session restores and reconnects do not advance them.

Flags persist with fenced profile saves and a best-effort departure write. Abrupt server loss can lose recent flags. No simulator, Studio or unsaved practice events. No new remote analytics input or external service.

## Published-client checks still required

1. Test phone and desktop with a fresh profile. Verify the two beam prompts, green feedback and transition to the first draft. Confirm the training grant once and the event split after a skip and replay.
2. Toggle automatic choices, reconnect, then inspect a late solo run. Compare with Daily and a restored manual draft.
3. Exercise a real invite, full and stale queues, a denied invitation, a captain departure and same-server rejoin within 75 seconds. Check the original reward receipt.
4. Follow discovery/TRAILER_CAPTURE.md for the storefront. Record actual rendered play and verify all HUD and audio without the Studio QA overlay. Retain original footage and the place revision. Do not use fixture scenes as gameplay.
