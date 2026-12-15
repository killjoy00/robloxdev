# EZ Trivia — release QA procedure

**Scope:** The local QA file uses the shipped client GUI, actual stage/lobby modules and retained question bank. It uses **synthetic fixture snapshots**, not live server game sessions. It must remain an unpublished local place. The fixture server excludes production profiles, commerce receipts, badge awards, analytics, TeleportService, DataStore and MemoryStore; purchase buttons show fixture prices and do not prompt. The separate production place artifact is for actual local gameplay, with Studio API access disabled. Do not publish either file from Studio.

## Capture actual rendered screenshots (desktop / phone portrait / phone landscape)

1. Open the successful **EZ Trivia local Studio QA build** workflow for the release SHA. Download the `ez-trivia-local-qa` artifact, extract it, and open `ez-trivia-local-qa.rbxl` in Roblox Studio. Verify the included `commit.txt` matches the release being reviewed. Do not publish or connect it to the live experience.
2. Click **Test → Play** (F5), then click **QA • F8** in the top right. Select a fixture. This is the actual client, not a drawn mockup.
3. Review lobby and vote controls, all six kiosk signs, overhead board, long text, flag and diagram questions, correct/miss reveals, Classic/Team/Survival/Rapid results, Daily, Practice/Lightning/Flag Quest, Career, Club, Gallery, Friends and private-practice states. Use normal third-person movement and camera for lobby sign checks.
4. Click **Audit visible text and touch targets**. View → Output shows `EZ_QA_UI` JSON with viewport, text-fit flags, active hit targets smaller than 44 pixels, and offscreen controls. Treat flags as review leads. Use **Measure frame times** for a five-second Studio-host frame timing sample (not a low-end phone benchmark).
5. Select **Hide QA controls for screenshot (F8 restores)**. Capture the actual viewport with your OS screenshot utility; keep the entire screen safe area and native controls visible. Restore the selector with F8.
6. Use Studio's Test device emulator: repeat in desktop, a small phone portrait and landscape, and a tablet. Record the actual usable viewport dimensions from Output. Save images as `<sha>-<device>-<fixture>.png` and JSON logs with matching names. A physical-device screenshot is optional supplemental evidence for a reported mobile issue.
7. Choose **Play sound cue sequence** with sound on. Listen for distinct countdown/lock/correct/miss/streak/elimination/victory sounds, no clipping, music ducking, and mute/unmute. Studio may not be permitted to play universe-restricted audio in an unpublished file; record permission failure rather than granting assets broadly. The real published client is the final playback check.

## Actual local gameplay (separate from fixture screenshots)
Download the `ez-trivia-place` artifact from **Build and publish Roblox games** for the same SHA. Open locally in Studio, keep API services disabled, and use Test → Server & Clients with two or three clients. Run the existing LIVE-ACCEPTANCE.md sequences. Check actual Classic, Team, Survival and Rapid matches, vote with chat open, queue vs auto-join, disconnect behavior, touch emulator and controller. If a local save/API service is unavailable, record it as an environment limit. Never turn on Studio access to production saves for QA.

## Live acceptance
Use a non-owner test account, a second authorized friend account and a published Roblox client. A physical phone is optional for additional touch QA. Follow LIVE-ACCEPTANCE.md. Verify purchase **cancel** without charges, actual ownership/receipt replay only with preapproved test purchase or existing ownership, actual badge grant, friend invite/return and native private server access. Record device/OS, Roblox version, place revision, timestamp, screenshots and concrete observed outcomes. Do not spend Robux, rent a server, modify user profiles or award badges from unattended API jobs. Use the release readbacks to distinguish metadata checks from real player transactions.

## Evidence tiers
- **Build:** source compile, pure logic and artifact generation.
- **Headless engine:** exact published modules, deterministic complete rule scenarios, UI text measurements, built geometry and asset/commerce metadata. No actual client rendering or human play.
- **Studio screenshot:** actual rendered UI and fixture state, not live gameplay. A fixture is not a multiplayer match.
- **Real client:** actual play, interaction, audio playback, performance and service outcomes. Use a real published client for purchase/award/private-room acceptance. Record physical-device outcomes only if tested on hardware; those checks do not gate release.

No release is a full visual/live PASS solely because the first two tiers are green.

## Known code-review finding addressed in this release
The original lobby dock used 35-pixel rows and the vote close button was 25 pixels high. These are now 44-pixel minimum tap targets on supported mobile viewports; the ballot has a fixed Close button and scrollable content, and the dock is temporarily hidden when the ballot needs the full short-screen height. Actual hit testing remains a client acceptance item.

## First-show and winner ceremony acceptance
Use **First welcome**, **First intro**, **First question**, **First correct**, **First missed**, **First no pick**, **Classic results**, **Shared victory**, **No winner**, **Team draw**, and **Survival results**. Walk onto A–D during First question and off again: only the selected platform is outlined, and instructions respond to movement. Check the guide toggle and absence of overlays covering the arena on portrait and landscape. Fixtures show fabricated states, not saved results. On the results fixtures verify all three podium slots, raised names, reverse-order card reveals, champion/team/tie/no-winner labels, burst only for winners, camera dolly, readable score summary, 44px actions, close/reopen, and the sound toggle. Play Again queues one show (never enables AUTO). A real fresh-account public match is necessary to verify guide completion/save across sessions.

The continuation build also runs a catalog quality census and the actual shared warm-up/receipt transforms. Those are deterministic software tests; the QA fixture remains synthetic and cannot establish live save or multiplayer acceptance. The connected cloud place is not an acceptable substitute for opening the exact unpublished candidate artifact.

## Ordinary Studio play sessions: volatile isolation
The candidate now routes normal Studio gameplay to an in-memory store, never production profile, competition, leaderboard or credit stores. Studio badge awards, analytics delivery, commerce prompts/receipts, and reserved-server creation/teleport are blocked. All values disappear when Play stops; use the Career panel's Studio-session label to distinguish them from live saves. The separate synthetic fixture's unpublished-place guard remains unchanged. An exact-source, cloud-backed Edit session may be used to exercise this guarded ordinary Studio runtime without publishing; this does not replace the separate local-artifact or real-client acceptance tiers. Never enable production API access for QA.
