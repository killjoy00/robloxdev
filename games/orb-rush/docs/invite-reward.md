# Beat my score: the Duo Comet trail

Invite a friend who has never played Orb Rush. When they bank their first orbs, you both get **Duo Comet**, a cyan-and-gold trail. It changes looks only, is never sold, and can't be earned any other way.

## Rules
- **The inviter comes from Roblox** (`GetJoinData().ReferredByPlayerId`), never from a client message.
- **The friend must be new.** Their saved career must have loaded and be empty. If the load fails, nothing is given.
- **Both are paid at the friend's first scoring deposit,** including in a round they joined late. Just opening the game gives nothing.
- **Once each.** The save holds one yes/no field, `duo`. Inviting more friends still gives a new friend the trail, but never a second one to the inviter.
- **The inviter can be offline or on another server.** Their own save record is updated with the usual retries. If they are playing on another server, the trail appears after their next save there, or next time they join.
- **If the friend leaves before banking,** they need to join from the invite again.

## Owner: publish the banner
Roblox shows the reward at the top of its invite window only after you add it. Do this after the update is live.

1. In Creator Hub, open Orb Rush and go to **Engagement › Referral Rewards**.
2. Choose **Add Reward Details** and enter:
   - **Name:** Duo Comet trail
   - **Description:** Invite a friend who's new to Orb Rush. When they bank their first orbs, you both get this trail.
   - **Reward limit:** 1 per inviter
   - **Icon brief:** Two comets, one cyan and one gold, circling each other on dark navy. No words.
3. Pick the start and end dates, then **Save** and **Publish**.

The trail works without the banner. The banner only advertises it.

## Before rolling back
An older version of the game drops save fields it doesn't know, so playing on it would erase a player's `duo` field.
