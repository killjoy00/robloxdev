# Orb Rush — gameplay visual pass

Rendered review of real matches, then changes to orbs and runners. Arena
structure is reviewed but not changed here.

## How it was reviewed

Studio's own capture returns a white 3D viewport, so frames were taken from the
real Studio window (desktop capture) during normal Play-mode matches with five
robots, on the cloud-backed place 130425295935465. A scripted camera (bound
after the game camera each frame, removed afterwards) gave a top overview, a
player-height view across the field, and close-ups of orbs and robots.

Before: all six arenas, main at 9f7c6a2. After: Lost Temple, Reactor Core,
Sunset Harbor and Neon Stadium, with the branch's orb, runner and halo changes
installed in Studio. The Studio session also held another agent's unsaved
lobby work; only the files this branch changes were swapped in, and every
file was restored afterwards and checked against its original by hash. Nothing
was saved or published from Studio.

## Findings (before)

- Orbs did not light themselves. The core was plain glossy plastic, so in the
  night and dusk arenas (Neon Stadium, Reactor Core, Sunset Harbor) every orb
  turned dull and dark.
- Gold rendered tan/bronze and nearly vanished on the brown floors of Lost
  Temple and Sunset Harbor.
- Value did not read: gold's ball was only 10% larger than cyan's, and its
  ring was a 0.14-stud metal band invisible past ~20 studs. Purple, the rare
  orb, did not stand out at range.
- Orbs and runners had nothing on the floor below them. The place renders with
  `GlobalShadows` off, so robots and avatars looked pasted onto the floor.
- Carried-load markers were cyan balls circling each runner at orb height,
  indistinguishable from collectible orbs, especially around the busy bank.
- A full load looked the same as a partial one.
- Arenas share one rectangular slab layout; identity comes only from floor
  color and backdrop props (Sky Circuit and Frost Station look nearly the same
  from above). Not changed in this pass.

## Changes

- **Orb jewels (server, `OrbJewels`).** Each orb is a Neon energy core inside a
  translucent glossy shell: Neon is unlit, so orbs keep their color at night,
  and the shell keeps a 3D surface. Gold is a deeper amber with a bold Neon
  ring; purple is violet, larger, with a Neon ring and facets. Part names and
  counts (3/15/17), welds, offsets and the collection envelope are unchanged;
  the invisible root still decides pickup.
- **Ground cues (client, `OrbArt`).** A faint glow pool on the floor under each
  orb (subtler for cyan, stronger for gold and purple), a thin tether down to
  the floor for raised orbs, a sky beam over purple orbs, and a quick pop ring
  when an orb appears nearby (skipped with reduced motion). Up to 72 pools, 4
  pops at once; nothing collides or is queryable.
- **Runner contact shadows (client, `GroundShadows`).** A soft dark disc under
  every robot and avatar within 70 studs, shrinking and fading with height, and
  eased so it glides with robots' interpolated bodies.
- **Carry halo (client, `WorldVisuals`).** Carried-load markers sit in a halo
  above the head instead of circling at orb height, and turn gold at a full
  load.

## Not done / limits

- Arena structure and identity are unchanged.
- Bot head-turn toward what a robot is looking at: not done.
- Phones and low-graphics settings were not captured; the new parts respect
  the existing distance budgets but frame time was not measured.
- After shots cover four arenas; Sky Circuit and Frost Station were captured
  only before.
