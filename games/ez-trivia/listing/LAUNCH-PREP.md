# EZ Trivia — launch media and storefront checklist

Scope: universe 10780773350, place 104059448588974. The current artwork is original illustration, not actual screenshots. Capture real gameplay from the latest published build before claiming that promotional media is finished. Do not alter production visibility, create paid products, or spend Robux without separate approval.

## Capture the seven clips

Use a 1920×1080 recording of the actual Roblox client or Studio playtest (no voice chat, personal details, notifications, fake crowds or simulated UI). Use an ordinary contestant view during movement and questions; Studio's Left Shift + P free camera is available in solo playtest for a studio establishing shot. Record each clip a little longer than its export duration with the desired action near the beginning. Trim unwanted footage before passing it to the exporter.

| Input | Seconds | Capture |
|---|---:|---|
| 01-arena.mp4 | 5 | Active question; avatar runs onto one of four answer platforms. Show the real timer and answer reveal. |
| 02-team.mp4 | 4 | Two or more human test clients in Team Showdown, visibly red and blue. Use the real scoreboard. |
| 03-survival.mp4 | 4 | Real remaining-life UI and a reveal or elimination; do not show a fabricated life counter. |
| 04-rapid.mp4 | 4 | Live short question, nine-second countdown and movement. |
| 05-lobby.mp4 | 4 | Walk toward the Showtime entrance, with Quizzy and kiosks visible. |
| 06-arcade.mp4 | 3 | Flag Quest or Lightning Quiz interaction. |
| 07-podium.mp4 | 4 | Actual winner ceremony, with a readable celebration and cosmetic effect. |

Prefer a controlled test session, including 2–3 consenting players for the team shot. Do not use unrelated experience footage. Use the default question-board size so the arena remains visible. If the capture contains an unintended overlay, voice or unreadable question, re-record it. No invented screenshots, AI enhancements, deceptive scoring or synthetic multiplayer. Keep the bottom of each thumbnail free of essential text; confirm legibility at small sizes.

## Export

Run from the repository root with Python 3, ffmpeg and ffprobe installed:

```sh
python3 games/ez-trivia/listing/launch_media.py ./captures ./launch-media --original-music
```

Creates a 28-second 1920×1080 H.264 video using only the provided gameplay and optionally the original game theme, six JPEG thumbnail candidates under 3 MB, and a review manifest with alt text. Input clips must be 16:9 with adequate resolution/duration. All source audio is removed. The preview has no narration, fictional UI, promotional overlays or added visual effects. Review every candidate visually before upload. If a frame is poor, trim/re-record the source or choose a stronger frame. The exporter cannot capture Roblox itself; it fails if source footage is missing. No upload is performed.

## Listing plan (review before applying)

- Keep the approved 512×512 Quizzy icon for the first test; compare a revised small-scale icon only if it better communicates the game.
- Detail page: authentic gameplay trailer first, then arena, Team, Survival, Rapid, studio and winners. Preserve the existing three approved illustrated assets until the new media passes moderation; do not exceed 10 total images/videos. Choose the strongest truthful existing art if fewer slots remain.
- Home page: activate 2–5 real 1920×1080 thumbnails. Start with arena, Team, Survival and studio; evaluate qualified play-through and playtime instead of raw clicks. Avoid resetting existing personalization without review.
- Description: proposed copy in launch-v2.json reflects current features. No misleading keywords or unsupported player numbers.
- Creator Hub place: https://create.roblox.com/dashboard/creations/experiences/10780773350/places/104059448588974/configure → Thumbnails → Home Page / Experience Detail Page; Videos for authentic video upload. Roblox currently provides 3 free video uploads/month. Upload only after final review.

## Public release gates

1. Read the actual Audience / Reach and content rating status. Verify account eligibility and complete the full accurate Content Ratings Questionnaire after question-bank review. Do not assume the game is eligible for children because it is a quiz.
2. Verify public/friends/playtest access and recommendation exclusion settings; do not change them until owner approves launch.
3. Close live-client acceptance in tests/LIVE-ACCEPTANCE.md (2–3 players, mobile/controller, persistence, private rooms, purchase). Cloud engine smoke does not cover these.
4. Verify all assets and the existing 99 Robux cosmetic pass, without charging a user. Confirm the latest build's actual audio.
5. Consider native Roblox badges, an experience event, and a small sponsored campaign only after discovery media and early-session metrics are ready.
6. Track qualified plays, first answer, first match completion, rematch, retention, and purchase conversion. Avoid launch ad spend until the first-session funnel is healthy.

Official references:
- https://create.roblox.com/docs/production/publishing/thumbnails
- https://create.roblox.com/docs/production/publishing/publish-games-and-places
- https://create.roblox.com/docs/production/publishing/kids-and-select
- https://create.roblox.com/docs/production/promotion/content-ratings
- https://create.roblox.com/docs/production/promotion/ads-manager

## Proposed purchases (not provisioned)

Keep competitive questions, scores, lives, rankings and eligibility identical for paying and nonpaying players. Proposed base prices for review: 29 Robux single color trail, 49 Robux themed podium effect, 79 Robux two-companion bundle, 149 Robux studio VIP cosmetic bundle, 19 Robux one-time-per-purchase lobby confetti show (repeatable developer product, no gameplay rewards), optional 49 Robux/month native private server only if the existing free friend-room feature remains free. All direct, known items: no random paid prizes, no lives, no score/XP multipliers. Verify dynamic regional price display, ownership, receipt deduplication and purchase cancellation before activation. Existing Showtime Style Pack remains unchanged.

## December 4 live storefront checkpoint
The icon and five illustrated launch thumbnails are approved and the start-place metadata was read back successfully (run 47432457710). The universe API separately reported private visibility, voice chat enabled and legacy 13+ rating; the settings retry updates description/voice and optionally enables the approved 49 Robux native private-server price, preserving public/private access and refusing to change an existing different price. Four permanent passes are provisioned; the entitlement activation script verifies the exact published engine build. Product and badge IDs stay zero until independently verified. Discovery personalization and product read calls returned scope errors. Required scopes: universe.thumbnail:read/write, developer-product:read/write, universe:write, legacy-universe.badge:manage-and-spend-robux (badge writes use expectedCost=0 and check free quota). Account-only ratings, Kids/Select, recommendation and actual client media remain dashboard/client gates. No public launch or Robux expense implied by code or a passed smoke test.
