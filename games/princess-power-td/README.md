# Princess Power TD

Dress your princess, then defend **Moonrose Castle**. This first playable is one solo castle, two lanes and six waves. No purchases, PvP, cross-game assets or public release.

## Play

1. Pick **Briar** for a strong stationary post or **Lumi** to redirect casts faster.
2. In **Wardrobe**, Equip affects gameplay. Wear as look changes the matching visual slot only; the dressed princess also appears on the board. Cosmetics may be equipped as gear, but grant no power. All gear is locked for the run.
3. Start a run, select a tower and tap a post to see its range. Tap again or choose **Place**. Tap an existing tower to inspect its range, **Upgrade** it to Tier 2, or **Sell** it for a 75% crown refund. The first tower starts the first wave. Both paths meet at one gate.
4. **Move** positions the princess at a post. **Tiara** highlights her cast area; tap her post or tap **Cast now** when foes enter. **Next wave** skips intermission. Two taps of Retreat end a run and settle cleared-wave rewards.
5. Earn Stitchstones from waves and Blueprints from chapter clears and first-time challenges. The **Royal Workshop** unlocks recipes, tools or castle features. Gear level 3 offers two freely reversible alternatives, separate from the Workshop.

Touch and mouse share the same controls. Gamepad uses Roblox GUI selection, with explicit movement among the eight posts. Keyboard: 1–4 selects towers; M selects Move; F selects Tiara (or casts when already in cast mode); U upgrades and X sells an inspected tower; Esc cancels inspection/preview; Space confirms placement, upgrades an inspected tower, casts in cast mode, or starts the next wave. The board is top-down UI art with a palette-driven character portrait, not a final 3D environment.

## Build and audit

```sh
cd games/princess-power-td
luau tests/profile.luau
luau tests/match.luau
rojo build default.project.json --output /tmp/princess-power-td.rbxl
```

The server owns enemies, build sites, budgets, inventory, unlocks, cooldowns, and rewards. Registered experiences use the unique `PrincessPowerTDProfiles_v1` DataStore namespace; Studio and zero-place-ID builds use in-session data only. Rewards settle a server-issued run sequence at most once. No targets are registered, and `auto_publish` is false.

Studio acceptance: inspect outfit changes, mouse, keyboard/controller and simulated touch in an isolated local build. Complete both princesses' matches; verify the Witch warning and echo, retreat rewards, and level-up and Workshop flows. Verify portrait and landscape. Studio does not write DataStore. Durable rejoin requires an authorized private experience and separate testing; no existing place ID should be reused. Luau fixtures and compilation do not replace this engine acceptance.
