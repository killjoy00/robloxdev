# Invite reward: Wingmate paint

Invite a friend who has never finished a run. When they finish one, win or lose, you both get **Wingmate**: teal armor with two coral stripes and coral engine trails. It changes looks only, is never sold, and can't be earned any other way.

## Rules
- **The inviter comes from Roblox** (`GetJoinData().ReferredByPlayerId`), never from a client message.
- **The friend must be new.** Their save must have loaded and show no finished run, Daily or Convoy. First Flight doesn't count, so skipping or finishing it changes nothing.
- **The friend's paint is part of the same save as their first finished run.** The inviter is paid only after that save is confirmed.
- **Once each.** The save holds one field, `wingmate`. A second invited friend still gets the paint, but the inviter never gets it twice.
- **The inviter can be offline or on another server.** Their save gains the paint and nothing else in it changes. Failed writes are tried four times, and a closing server waits for them.
- **Both are told once,** in the Starport, the next time they are there with nothing else open. An inviter who is playing on another server sees it on a later visit.
- **If the friend leaves before finishing a run,** they need to join from the invite again. We don't store who invited them.

## Owner: publish the banner
Roblox shows the reward at the top of its invite window only after you add it. Do this once the update is live.

1. In Creator Hub, open Star/Run and go to **Engagement › Referral Rewards**.
2. Choose **Add Reward Details** and enter:
   - **Name:** Wingmate paint
   - **Description:** Invite a friend who's new to Star/Run. When they finish a run, you both get this paint.
   - **Reward limit:** 1 per inviter
   - **Icon:** the teal and coral ship. No words.
3. Pick the start and end dates, then **Save** and **Publish**.

The paint works without the banner. The banner only advertises it.

## Testing in Studio
Set the Workspace attribute `InvitedBy` to any user ID before pressing Play to start as an invited pilot. Studio never saves, and never rewards that user. Clear the attribute afterwards.

## Before rolling back
An older version of the game drops save fields it doesn't know, so playing on it would erase a player's `wingmate` field.
