# Arena reshape

Before this pass every arena was the same 116-stud square deck with matching
metal walls. Identity came from floor markings, two side decks, exterior
landmark models and lighting, so from above Sky Circuit and Frost Station
were nearly the same map (see `visual-pass.md`).

## Outlines

`src/shared/ArenaShape.luau` defines a walkable outline per arena, cut from
the original 114-stud field (inner wall face at 57):

| Arena | Outline | Floor kept |
|---|---|---|
| Neon Stadium | Rounded racing oval (corner radius 36) | 91% |
| Lost Temple | Stepped cross of four courts | 86% |
| Reactor Core | Chamfered octagon | 88% |
| Frost Station | Jagged, asymmetric ice floe with two inlets | 92% |
| Sunset Harbor | Two dock fingers around a north slip, a west boat slip, cut south quays | 89% |
| Sky Circuit | Floating island with open bays at each corner and a south rift | 79% |

The cuts are mostly at the corners and edges, because the gameplay network
was authored against the square. `tests/rules.luau` checks every authored
site against each outline, with margins:

- the bank, the spawn ring and the three vault stops;
- raised decks and their ramps, event hotspots, and vault legs;
- flight-ring lanes, and the mechanism lane or shuttle sweep;
- the bank-cut seeds, wall row and both measured walking bypasses (stadium,
  temple, reactor, harbor).

## Build

`src/server/ArenaOutline.luau` builds:

- **Floor:** the outline, ear-clip triangulated into wedge pairs. The surface
  material is per arena (asphalt, sandstone, diamond plate, ice, wood planks,
  metal). Every map keeps Slate's physical properties through
  `CustomPhysicalProperties`, so footing is identical everywhere.
- **Walls:** themed walls on every outline edge, 3 studs high and 1.8 thick,
  as before. Slanted walls are laid in short runs. Placement and the
  bank-cut audit screen collision by axis-aligned bounds, so a single long
  diagonal wall would reserve a whole triangle of floor. The first build
  showed this: Reactor lost its bank cut until the walls were split.
- **Outskirts:** everything outside the walls is non-colliding, and any piece
  above floor height is dropped if it overhangs the walkable outline. The
  dressing per arena:
  - Stadium: a seating bowl, floodlight masts and trackside boards.
  - Temple: sunken jungle, ruin columns and corner pillars.
  - Reactor: a glowing coolant pit, pylons and coolant mains.
  - Frost: polar water, ice floes and icebergs.
  - Harbor: water, pilings, moored boats, buoys and cargo.
  - Sky: a cloud sea, drifting islets and lift emitters.

  Distant fill keeps clear of the exterior landmark models and the north
  skyline.

Arenas are rebuilt every round, so the floor and walls are built once per server
per arena and cloned on later builds. The outskirts sit beside the map folder
and are reused while the same arena is rebuilt in the same place.

Placement keeps clear of the new walls:

- Orb spawns stay 3.2 studs inside the outline.
- Pads, spawns, vault sites, event sites and feature-placement candidates
  use their own footprint radius as the margin.
- Identity edge signals and mode fascia follow the walls.
- The radar draws the outline.

## Unchanged

- Scoring, pickup arbitration, capacity, the hot bank, leaderboards and
  player data.
- Out-of-bounds handling. Jumping a wall into an open bay drops a runner
  below the reset height, which is the same as leaving the old square.
- The lobby ballot thumbnails are illustrated key art, not layouts, so they
  still fit the reshaped arenas (owner kept them).
