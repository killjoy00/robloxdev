# Bank-return and arena polish

Candidate only; no publication, cloud save, or live persistence. Based on the shortcut retirement work in draft PR #118.

## Route design and admission

A single 59-stud-wide, 3.2-stud-high perimeter divider creates a deliberate outer pickup terrace. The run-up contains one of the two existing ordinary ground seed rewards, not additional supply. The existing launch impulse crosses the divider toward the central bank. The divider has a supported, clear walking exit at either end. Retain only routes with checked entry/run-up/flight/landing and both walking bypasses, protected feature reservations, and a 1.5–2.5 second savings target. The timing baseline is ordinary walking on the new geometry, **not** a comparison against the old unobstructed arena or against jumping/dashing. In particular the new wall changes the ground route intentionally. No speed, dash, boost, score or pickup values were tuned.

An initial Studio server geometry fixture at the first implementation commit tested all 36 arena/mode combinations, seed 401, all plans constructed on the first attempt. A separate paired geometry/production bot-flight fixture tested nine outer-court positions per retained arena at 20 studs/s, no dash, using actual collision checks and first legal bank capture. Results:

| Arena | Samples | Average savings | Range |
|---|---:|---:|---:|
| Neon Stadium | 9 | 2.05 s | 1.99–2.18 s |
| Lost Temple | 9 | 2.07 s | 2.01–2.20 s |
| Reactor Core | 9 | 2.10 s | 2.04–2.23 s |
| Sunset Harbor | 9 | 2.07 s | 2.01–2.20 s |

Sky Circuit's south candidate flight cleared, but both ground bypasses intersected access ramps. The remaining orientations intersected bridge or floating-deck geometry. Frost Station's candidate orientations intersected research ramps/walks, active lane or shelf geometry. Neither gets a divider or ring. Legacy rails, rings and shuttles are retired from production. The placement probe repeats paired return checks with both 6 and 12 carried points, and the full randomized match probe verifies qualified admission.

## Visual treatment

Matte, arena-specific floor hues; reduced specular lighting, glare and bloom; muted long perimeter/deck trim and short sector accents; warm-gold bank rim over a quiet dark center, four cardinal guide ticks instead of repeated spokes, simpler procedural rim fallback. Retain imported landmark silhouettes and animated assemblies, with fewer repeated exterior accent pieces. New cuts have one octagonal launch hoop, gold label, floor arrow and landing tick, a subdued court and two walkaround indicators. The minimap adds a single distinct cut marker without duplicating the landmark, and carried central-bank guidance aims through the ring for nearby aligned runners.

The geometry fixture is not a human-playtime or visual-quality certification. Actual-client screenshots have previously shown a white 3D viewport; confirm appearance, cue legibility and normal human traversal in Studio before the release gate.
