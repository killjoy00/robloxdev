# Deep Trouble UI/UX and accessibility review (Roblox)

Baseline ccb13b3bb9be5ae5a17e370c3a97f9538ec57794; source review plus existing mobile engine receipts, not a new live graphical review.

| Area | Finding | Implemented |
|---|---|---|
| Harbor/onboarding | Existing berth navigation and optional lesson; welcome contrast small | Stronger CTA contrast and larger welcome detail |
| Timed choices | 44px actions and phone framing already established; selection mostly color | Distinct selected outline, stronger text/action contrast, visible selected/sending status; selection neighbors and no selection on inactive decisions |
| Motion/transparency | Game toggle independent of Roblox system preference; translucent result receipt | Honor live system Reduce Motion and preferred transparency in key UI; remove receipt fade |
| Locker | Narrow 5-tab split layout, small arrows/action | Full-width compact tab rows, 44px controls, vertically scrollable preview and footer, checkmark selection, failed-save message |
| Help/progression | Fixed small text and wasted harbor help space | Structured scrollable text, no blank harbor control row, larger auto-size labels and 44px progression buttons |
| Scores | Long names truncated score/status; dark costume backgrounds reduce contrast | Separate name and reserved score/status column with suit accent and neutral surface |
| Results/drawers | Phase transition dismisses optional drawer | Preserve deliberate drawer across non-decision phases; existing new compact checkpoint priority retained |
| Audio/tutorial/social | Existing visual cues and quiet sound; no additional rules | Preserve; no new audio-only signals |

Roblox Creator Hub references: https://create.roblox.com/docs/production/publishing/accessibility and https://create.roblox.com/docs/production/publishing/adaptive-design. Unscaled scrollable text honors preferred text-size rendering; fixed compact HUD uses bounded text and is not a full largest-font accessibility certification. No game rules, timing, scoring, progression, camera, backend, monetization, or publication changes. Pure policy tests cover motion, transparency and 7 locker widths; real touch, controller, physical safe areas, visual review, large font, audio and frame-rate acceptance remain open. Follow LIVE-QA.md.

## Polish and reduced-scrolling pass
Harbor shrunk to 98px two-row HUD; recording moved to Settings rather than play. Four primary ready-room navigation buttons, optional locker/profile/help/log in Menu. Remove repeated desktop overlay labels; put hull condition into the decision console, settings and guided lesson entry in Help. Preserve timed choices, camera fit, all game modes, and meaningful results. Shorten tutorial, progression, results and transition copy. Rescue minigames are opt-in and the duplicate live spectator preview is hidden; rescue, reactions and games remain available. Updated geometry and engine acceptance expectations. No server/rules/timer change; real GUI and touch acceptance still required.

### Reliability integration
This change incorporates the existing UI PR and the revision-32 departure fix without overriding the MemoryStore regression tests. Authoritative choice acknowledgements, bounded arrival fallback, six-dive completion policy, transfer correlation and explicit save-failure recovery are described in LIVE-QA.md.

## Descent redesign
Default live exterior replaces the tiny optional observation camera. Cabin remains one tap away. Exterior and cabin share public-depth vertical parallax, stronger deep-water color grading, and checkpoint movement. New deterministic terrain and water particles are allocated once per destination. Harbor uses a large Dive action with a secondary berth picker and four direct utilities. No server or risk changes. See LIVE-QA.md.
