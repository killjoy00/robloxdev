# Invite reward: the Forget-Me-Not Circlet

Invite a friend who has never cleared a wave. When they clear their first one, you both get the **Forget-Me-Not Circlet**, a tiara of little blue flowers with a gold heart. It changes looks only, is never sold, and can't be earned any other way.

![The circlet worn, its wardrobe tile, and the reward card on desktop and phone](invite-reward.jpg)

## Rules
- **The inviter comes from Roblox** (`GetJoinData().ReferredByPlayerId`), read by the server, never from a client message.
- **The friend must be new.** Their save must have loaded, with no wave ever cleared. If the load fails, nothing is given.
- **Both are paid at the friend's first cleared wave,** including in a battle they joined late: only waves cleared while they were there count. Just opening the game gives nothing.
- **Once each.** The save holds one number, `circlet`: 0 not earned, 1 earned, 2 earned and seen. Inviting more friends still gives each new friend one, but never a second to the inviter.
- **The inviter can be offline or on another server.** Their own save record is updated, with retries, and a card tells them the next time they are in the Dressing Room. If they are playing on another server, it arrives with their next save there or their next visit.
- **No save is created** for an inviter who doesn't have one, for example because their data was erased.
- **If the friend leaves before clearing a wave,** the invite counts again only if they come back through it.
- Nobody's user ID is stored in someone else's save or sent to analytics. One `InviteReward` event is logged for each friend who earns it.

## Owner: publish the banner
The reward works without this. The banner only advertises it at the top of Roblox's invite window. Do it after the update is live.

1. In Creator Hub, open Princess Power Tower Defense and go to **Engagement > Referral Rewards**.
2. Choose **Add Reward Details** and enter:
   - **Name:** Forget-Me-Not Circlet
   - **Description:** Invite a friend who's new to the castle. When they clear their first wave, you both get this tiara.
   - **Reward limit:** 1
3. Pick the start and end dates, then **Save** and **Publish**.

## Before rolling back
An older version of the game drops save fields it doesn't know, so playing on it would erase a player's circlet.
