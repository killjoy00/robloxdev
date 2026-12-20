# Princess Power TD

Dress your princess, then defend **Moonrose Castle** in a walkable 3D castle. One solo castle, two roads, 16 rose pads, eleven towers in three families and a 15-wave campaign in three chapters. No purchases, PvP, cross-game assets or public release. A private test experience, Princess Power Tower Defense (place 121951768917956, universe 10791082766), was published from Studio for play-testing; it is not public and `auto_publish` stays off. The design and roadmap live in [`docs/princess-power-td/vision.md`](../../docs/princess-power-td/vision.md).

## Play

1. **Royal Dressing Room.** Between runs your princess walks the castle courtyard. Walk up to a station and press its prompt:
   - **Tiara Vanity, Gown Racks, Slipper Wall, Charm Case** open that wardrobe slot. Equip affects gameplay; Wear as look changes appearance only. The Gown Racks also offer eight gown colour palettes (appearance only).
   - **Princess Portraits** picks **Briar** (strong stationary post) or **Lumi** (faster, quicker tiara).
   - **War Table** chooses the **loadout**: up to 5 towers you bring into a run. New unlocks join automatically while there is room.
   - **Royal Workshop** spends Blueprints on the tech tree.
   - **Mirror Portal** starts a run.
   What she wears is what she fights in: gown, tiara, charm and shoes show on her character.
2. **Build.** Your princess appears on the royal dais between **Thornwood Road** and **Moonlake Road**, which meet at the castle gate. Pick a tower on the hotbar (keys 1-5), then click a glowing rose pad, or stand on one and press E. Pads 1-8 sit between the roads, 9-16 on their far sides. Hovering a pad previews the tower and the stretch of road it covers. The first tower starts wave one.
3. **Upgrade.** Click a tower: Tier 1 upgrades to Tier 2; Tier 2 chooses one of two Tier 3 paths (for example a Knight Hall becomes a Paladin Hall or a Lancer Hall). Sell refunds 75% of everything spent on the tower. Each tower has a placement limit per run.
4. **Walk and cast.** The rose pad you stand on becomes your post (pink ring): towers near it attack faster, and your **Tiara** casts over the road beside it. **Next wave** skips intermission; **Royal View** switches to an overhead camera; two taps of Retreat end a run and settle cleared-wave rewards.
5. **Progress.** Stitchstones come from waves; Blueprints come from every three waves cleared plus first-time challenges. The **Royal Workshop** unlocks outfit recipes and the tower tech tree.

### Tower families

| Family | Towers (unlock) | Job |
| --- | --- | --- |
| Damage | Rose Archer, Lantern Mage (starters); Crossbow Ballista, Starfall Spire (Arms branch) | Kill things. Archer, Mage, Ballista and Starfall also hit flying foes. |
| Utility | Thorn Hedge (starter); Glass Guard, Bell Tower, Fairy Fountain (Court branch) | Slow, stall, speed up nearby towers, earn crowns and heal troops. |
| Troops | Knight Hall (starter); Royal Stables, Griffin Roost (Barracks branch) | Knights hold up to two ground foes each at a rally point and fight; cavalry charge from the gate; griffins dive on fliers and the Witch. |

Workshop boosts: **Rose Steel** (damage towers +10%) and **Knight Captains** (+1 knight per hall). New foes test each family: **Moth Swarms** fly over knights and hedges, **Thorn Ogres** smash knights, **Mirror Healers** heal nearby foes. Waves 11-15 add runner rushes that slip past slows.

### Controls

Shortcuts use the Input Action System. Keyboard: 1-5 select loadout towers, E builds on the pad you stand on, F casts the tiara, U upgrades and X sells, Q starts the next wave, R toggles Royal View, Backspace closes the tower panel. Gamepad: D-pad left/right cycles towers, X builds, Y casts, L2 next wave, L1 Royal View, B closes. Touch: tap a pad twice to build; tap hotbar cards; tap a tower to upgrade.

## Code map

| Path | What it owns |
| --- | --- |
| `src/shared/Content.luau` | Towers, paths, foes, waves, chapters, tech tree, palettes |
| `src/shared/Match.luau` | Server-authoritative match rules: placement, upgrades, troops, charges, waves |
| `src/shared/Profile.luau` | Save data: wardrobe, loadout, tech tree, rewards |
| `src/shared/Layout.luau` | 3D map geometry: roads, 16 pads, spawn points (plain numbers, tested) |
| `src/server/World.luau` | Builds the castle, roads, pads, Dressing Room and lighting from code |
| `src/server/Princess.luau` | Dresses the player's character in her outfit |
| `src/client/Match3D.luau` | 3D match view, HUD and controls |
| `src/client/Models.luau`, `Effects.luau` | Part-built tower, foe and troop models; shot and burst effects |
| `src/client/Main.client.luau` | Dressing Room panels (wardrobe, towers, workshop) and the match hand-off |

## Build and audit

```sh
cd games/princess-power-td
luau tests/profile.luau
luau tests/match.luau
rojo build default.project.json --output /tmp/princess-power-td.rbxl
```

`tests/match.luau` plays the full campaign with a bot: a mixed loadout must win all 15 waves with both princesses, and a damage-only loadout must lose. Balance note: in these bot runs a damage + utility build without troops also wins, so troops are strong but not yet required.

The server owns enemies, build sites, budgets, inventory, unlocks, cooldowns, troops and rewards. Registered experiences use the unique `PrincessPowerTDProfiles_v1` DataStore namespace; Studio and zero-place-ID builds use in-session data only. Rewards settle a server-issued run sequence at most once. `auto_publish` is false.

Studio acceptance still to do: a full playtest of the Dressing Room stations, both princesses' runs through all 15 waves, troops and cavalry on the roads, the Witch warning and echo, Tier 3 paths, retreat rewards, Workshop and loadout flows, and mouse, keyboard/controller and simulated touch in portrait and landscape. Studio does not write DataStore; durable rejoin needs the private test experience. Luau tests and compilation do not replace this engine acceptance.
