# Orb Rush — launch readiness (2026-12-16)

The last pass before marketing. It covers the code changes in this branch and what was found and checked outside the code.

## Code changes in this branch

### Invite friends on the results screen
- The results card now has a native **Invite friends** button underneath it. It uses `SocialService:CanSendGameInviteAsync` and `PromptGameInvite`, the same flow as the lobby's Invite button.
- **Placement:** `Layout.plan().resultInvite` puts the button below the card at a 44 px touch height. On screens too short for that (the 280×230 minimum), it moves inside the card's top-right corner and the winner line shortens to make room.
- **Tests:** `tests/rules.luau` checks the slot at twelve desktop, tablet and phone sizes. At each size it must fit on screen, meet the touch minimum, and not cover the header or the card.
- **Invite tagging:** both invite buttons now pass `ExperienceInviteOptions` with `LaunchData`: `invite_lobby` or `invite_results`. They also set a short prompt message ("Race me in Orb Rush!" / "Beat my score in Orb Rush!").

### Join-source tracking
- **Parsing:** `shared/JoinSource.luau` reads `Player:GetJoinData().LaunchData` and turns it into a short lowercase tag. It accepts `yt_trailer`, `src=yt_trailer&…` and `{"src":"yt_trailer"}`. Anything else becomes `other`, and empty data becomes nothing.
- **Polling:** the server polls join data for up to 10 seconds, because invite launch data can arrive late (Roblox's invite-prompt guide recommends this).
- **Logging:** it logs one custom analytics event per server session, `orb_join_source`, with the tag in `CustomField03`.
- **Privacy:** no user identifiers are logged. Studio logs nothing, the same as the other telemetry.
- **Where to read it:** Creator Hub → Analytics → Custom events → `orb_join_source`, broken down by CustomField03.

### Custom poses on the new avatar joints
- **What happened:** this place already gives R15 avatars Roblox's **Avatar Joint Upgrade** joints: 15 `AnimationConstraint`s and no Motor6Ds, as seen in a Studio playtest. The upgrade becomes mandatory for every game on **2027-02-18**.
- **Effect:** `CharacterMotion` only looked for Motor6Ds, so the custom stride, dash, bank and victory poses had silently stopped applying to R15 players.
- **Fix:** it now also takes `AnimationConstraint` joints and applies the offset as `offset * Transform`, as Roblox recommends for them. Motor6D rigs (R6 and robots) keep their original order. Poses are skipped while the Animator is throttled.
- **Studio check:** on the real upgraded joints, the victory pose lifted both shoulders by about 1.5 rad (from about 0.1 at idle).

## Share links for marketing (owner action in Creator Dashboard)

Roblox Share Links are the trackable off-platform links. Creator Dashboard → Creations → Orb Rush → **Share Links → Experience Links**, then create one link per channel with **Use custom LaunchData** turned on:

| Where the link goes | LaunchData |
|---|---|
| YouTube: main trailer description | `yt_trailer` |
| YouTube Short 1 (Last-Second Bank) | `yt_short1` |
| YouTube Short 2 (Score Surge) | `yt_short2` |
| YouTube Short 3 (Arena Tour) | `yt_short3` |
| TikTok (one per clip) | `tt_short1`, `tt_short2`, `tt_short3` |
| Discord / community | `discord` |
| X / other socials | `x`, `social` |

- **Where to post them:** put each link in that video's description or pinned comment.
- **What you get:** the dashboard reports link visits and new users per link, and the game logs `orb_join_source` with the same tag when that person joins.
- **Format:** keep tags to letters, numbers, `_` and `-`, at most 32 characters.

## Checked outside the code

- **Audio:** all 16 Orb Rush audio assets are **Approved** in moderation (Open Cloud Assets API, 2026-12-16). That's 3 music layers, 7 effects and 6 arena arrangements, so live players hear the real score, not the fallbacks.
- **Store page (public, logged out):**
  - Title "Orb Rush", a six-mode / six-arena / 90-second-rounds description, and a gameplay video in the media.
  - Genre Action. Desktop, phone and tablet enabled.
- **Owner decisions found:**
  - **Age label:** the page shows **"Maturity: Minimal • Ages 16+"**, while the Open Cloud universe reports `AGE_RATING_UNSPECIFIED`. A 16+ recommendation hides an all-ages arcade game from much of Roblox's audience. Recheck the Maturity & Compliance questionnaire answers in Creator Hub.
  - **Server size:** decided **15** (owner, 2026-12-16). Every queued human races, robots still fill to 6, and the orb supply now scales to 105 at 15 players (pool 120). Players 13–15 start 4 studs inside spawns 1–3.
  - **VR:** it is **enabled** but has never been tested. Console is disabled.
  - **Game passes:** the 11 cosmetic passes are provisioned but still off sale (README). Decide before launch whether they go on sale.
  - **PR #119** (launch art and scoped media release) is still open. The live page already has media, so it may be stale.
- **Draft listing:** `assets/LAUNCH-LISTING.md` described four modes. The game has six: Solo Rush and Team Rush always, plus a 2-hour rotating event mode (Vault Hunt, Full Haul, Co-op Rush, Power Rush). The draft is updated to match the live page.

## Not verified here

- **Real devices:** a real phone or tablet round, and controller play. Only Studio's device simulator was used.
- **Live behaviour:**
  - the invite prompt itself (Studio can't send invites);
  - `orb_join_source` arriving in Creator Hub, which needs real players on a published build;
  - Share Link analytics.
