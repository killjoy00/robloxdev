# Star/Run discovery trailer — capture checklist
Record real gameplay in the published Roblox client, at 1920x1080, with game audio and no external copyrighted music. Capture 30–45 seconds; don't present illustration or scripted concept footage as a gameplay recording.

- 0–5s: Starport arrival, outfitter, ship selection.
- 5–10s: cooperative launch formation from a real 2–4-player session.
- 10–17s: actual convoy combat; show individual hulls, rescue a disabled pilot, choose a wing upgrade.
- 17–25s: shared boss entrance and weapon abilities; warp into next sector.
- 25–32s: victory and recovery, fleet arrival.
- 32–38s: Daily terminal, leaderboard, call to action: STAR / RUN — Play free on Roblox.

QA before recording: test portrait/landscape phone, gamepad navigation and actual two/four-player sessions. Include a captain disconnect, full-party loss, rescue charge exhaustion, return to lobby, and receipt reconciliation. Check audio on each sector and reduced motion / high contrast / low detail. Do not use a fabricated video. Upload only after reviewing real capture.

## Local review edit

The 37-second launch cut follows LAUNCH_PACK.md. Capture clean 1920×1080 MP4 clips with original game audio. Save the original recordings and release revision separately. Trim copies to the preferred opening frames and name them as follows. Choose a readable midpoint for each gallery frame.

| Clip | Seconds used | Moment |
|---|---:|---|
| starport.mp4 | 4 | Bay and departure |
| combat.mp4 | 7 | Debris Belt formation |
| draft.mp4 | 5 | Player selects a weapon |
| boss.mp4 | 7 | Harvester beam and successful defense |
| convoy.mp4 | 8 | Real multiplayer rescue or fight |
| recovery.mp4 | 6 | Recovery and return |

Run from the game folder with Python 3, ffmpeg and ffprobe. Keep recordings and review output outside the repo.

```sh
python3 discovery/assemble_capture.py /path/to/clips /path/to/new-review-folder
```

If only solo footage exists, provide an eight-second solo.mp4 and append `--solo`. That edit omits the Convoy image. Never imply multiplayer in a solo edit.

The tool checks stream length and resolution, produces an MP4 and extracts up to five stills under 3 MB each. It cannot establish authenticity. Inspect every frame selection for readability, overlays, player information and accurate gameplay. Listen for audio cuts or missing sound. Recut source copies if necessary. Nothing is uploaded.
