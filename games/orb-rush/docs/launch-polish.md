# Orb Rush — launch polish

Three small pre-launch gaps, kept apart from the lobby work.

## New-player funnel

`AnalyticsService:LogOnboardingFunnelStepEvent`, logged by the server through
`TelemetryPolicy.onboard`. It shows on the Creator Hub Funnels dashboard as the
onboarding funnel. Roblox keeps only a player's first log of each step, so the
funnel measures each player's first run-through.

| Step | Name | Logged when |
|---|---|---|
| 1 | Player Joined | the server adds the player |
| 2 | Pressed Play | the player queues for a match |
| 3 | First Orb Pickup | the player picks up an orb in a match |
| 4 | First Bank | the player's first deposit scores |
| 5 | Finished First Match | a match the player was in ends |
| 6 | Started Second Match | a match starts for a player who has finished one (this session or in their saved career) |

Lobby practice is optional (Play skips it), so it is not a step; the existing
`orb_practice_*` custom events still cover it. The existing `orb_first_*`
custom events stay because they carry mode, player-count and arena fields the
funnel cannot. Studio suppresses delivery, as for the custom events; sink
failures cannot affect gameplay. Live dashboard delivery is not verified until
the published game has real players.

## Input-aware HUD

The HUD layout, ballot layout and button hints now follow
`UserInputService.PreferredInput` (client `InputMode` module) instead of
`TouchEnabled`, and re-lay out when the player switches input. A touchscreen
laptop on keyboard gets the desktop HUD; picking up a controller shows
controller hints (dash X, pass R1); tapping a touchscreen switches to the touch
HUD.

The effects budget and distant-mesh detail still key on `TouchEnabled`, on
purpose: they are a device-class performance proxy, and a phone with a
controller attached should stay on the lighter budget.

## Cloud engine suite

The isolated clarity smoke suite (engine, client, six arena placement probes
and six full-match probes, no publication) is allowed on
`orb-rush/launch-polish`. It is the first full cloud run since the bot
redesign merged.

The first run (revision 42) failed one check: on Frost, a bot sent to an orb
past a short launch ring walked instead of flying. Cause: during the bots'
imperfect-aim pass they steer toward a point up to 4.5 studs off the orb, and
ring and pad decisions were judged against that point; on Frost's short ring
(0.49 s flight, orb 23.6 studs away) the offset tipped the choice. Ring and pad
decisions now use the orb's real position; steering keeps the wobble. Revision
44 passed all 14 probes (engine, client, six arena placements, six full
matches): run 49645222762. The seeded bot benchmark was not rerun for this
change; it affects only route choice while aiming at an orb.
