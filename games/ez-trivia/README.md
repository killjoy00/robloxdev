# EZ Trivia: Showdown

Roblox-native game-show adaptation of [EZ Trivia](https://github.com/killjoy00/EZTrivia). A shared live arena with four answer zones and a ten-question round, playable alone or with friends. Walk onto the pad before the timer expires; your server-observed position at lock determines your answer. Correct answers give 100 points plus a capped streak bonus (25 per previous consecutive correct answer, up to 100 bonus). Questions ramp 3 easy / 4 medium / 3 hard from ten different categories, with shuffled answer positions. Late joins play from the next question; a full ten-question match is required for a saved score or competitive win. Solo rounds save personal records but do not award multiplayer wins.

## Content
4,760 text questions (17 categories, 100 easy / 100 medium / 80 hard each) imported from [QuestionReview.csv at 29fd0b9e953db0bf1ec4a52e46f53f8b6f1da7f5](https://github.com/killjoy00/EZTrivia/blob/29fd0b9e953db0bf1ec4a52e46f53f8b6f1da7f5/QuestionReview.csv). IDs, prompts, options, correct answers and explanations preserved; correct indexes converted from source answer strings to Luau one-based indexes. The 241 image-dependent World Flags questions are excluded until artwork is uploaded and verified. Catalog is under ServerScriptService, never ReplicatedStorage; public snapshots omit answers and explanations until the lock. The private test bank still needs Roblox audience/content review before public release.

## Playtest
Default Roblox movement supports keyboard, gamepad and touch. The arena, labels and HUD are generated at runtime. Scoreboard, correct-answer reveals, personal best, completed matches and wins use the independent EZTriviaProfiles_v1 DataStore; a failed save is surfaced and does not invalidate play. No new secret, external backend, monetization, custom audio or public release. Persistence, multiple devices, text readability and exploit resistance require Roblox testing. Movement replication is not a full anti-teleport solution.

## Build and publish
Run the shared Actions workflow with game=ez-trivia and publish=false. The registry is intentionally unbound: create a private Roblox experience and provide its universe and start place IDs. After readback/validation, publish only this game using the shared Roblox key. Auto-publish remains off until the experience is verified.
