# Orb Rush — store listing

**Status (2026-12-16):** this records the live public page, read from the Open Cloud universe API and the logged-out game page. Store settings are changed only by the owner in Creator Hub.

**Title:** Orb Rush

**Description (live):**

> ⚡ Collect. Dash. Bank.
>
> Race against the clock in Orb Rush, a fast-paced arcade competition where every orb and every shortcut matters!
>
> 💎 Collect glowing orbs and bank your haul.
> 🚀 Master boost pads, jump routes and arena shortcuts.
> 🏆 Compete in six game modes across six unique arenas.
> 🤖 Challenge friends and AI robot rivals.
> 🎨 Unlock trails, auras, titles and victory celebrations.
> 📈 Climb the leaderboards and complete daily and weekly challenges.
>
> 90-second rounds. Six competitors. Every second counts.
>
> Play on desktop or mobile!

The claims match the game:
- **Modes:** six. Solo Rush and Team Rush are always on the ballot, and Vault Hunt, Full Haul, Co-op Rush and Power Rush rotate as the event mode every two hours (UTC).
- **Arenas:** six.
- **Rounds:** 90 seconds.
- **Competitors:** six, with robots filling empty seats.

**Media:** the live page shows a gameplay video. The launch videos (main trailer, three Shorts) are real Studio footage; their edit sources live outside this repo.

Original illustration sources remain in this folder: `launch-icon.svg`, `launch-thumbnail.svg`, `arena-showcase.svg` and `mode-showcase.svg`. Export them with `python3 assets/export_launch.py <output-folder>`. The mode illustration still shows four modes, so update it before using it.

**Open owner decisions:** see `docs/launch-readiness.md`. They cover the age label (the page shows "Minimal • Ages 16+"), server size (50), VR enabled but untested, game passes off sale, and PR #119.

Roblox Creator Hub: https://create.roblox.com/docs/production/publishing/experience-icons and https://create.roblox.com/docs/production/publishing/thumbnails.
