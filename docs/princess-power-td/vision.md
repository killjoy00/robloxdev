# Princess Power TD: 3D vision

Dec 19, 2026. Repo copy of the living vision doc; the diagrams are written out as lists here.

## The pitch

Princess Power TD becomes a third-person 3D game: you **are** the princess, walking the walls and courtyards of Moonrose Castle while monster waves march up two winding roads to the gate. You build towers by walking up to glowing build pads, fight beside them with tiara magic, and between waves you run back to a Royal Dressing Room where every outfit change shows on your character.

What changes from the first playable:

| First playable | 3D version |
| --- | --- |
| Flat UI board, lanes drawn as bars | A walkable castle map with two 3D roads, bridges and a gate |
| Princess is a small portrait icon | Princess is your character, seen in third person, moving with WASD, thumbstick or tap-to-move |
| Towers are labelled squares | Towers are animated 3D builds (kitty archers on a cat-eared turret, a hedgehog in the thorn hedge, unicorns in the stables) |
| Enemies are coloured dots | Enemies are readable 3D creatures with health bars and death effects |
| Wardrobe is a list of text buttons | A dressing room with mirrors, a turntable preview and clothes worn in battle |

The rules, waves, rewards and save code mostly stay; the presentation and controls are rebuilt from scratch.

## Lessons from Roblox tower defense

Tower defense is one of Roblox's biggest genres: one tracker puts it at more than 150,000 players online at once each day ([RoWatcher](https://rowatcher.com/news/tower-defense-is-thriving-on-roblox-inside-the-genre-s-renaissance)). The leaders all share one shape: your avatar stands in a 3D map, you drop towers from a hotbar, and friends play the same match beside you.

| Game | Scale | What it does best |
| --- | --- | --- |
| [Anime Vanguards](https://rowatcher.com/news/tower-defense-is-thriving-on-roblox-inside-the-genre-s-renaissance) | 1.82B visits; 340,167 all-time peak players | Strongest visuals; co-op up to 24 players; frequent large updates |
| [All Star Tower Defense](https://rowatcher.com/news/tower-defense-is-thriving-on-roblox-inside-the-genre-s-renaissance) | 7.67B visits since May 2020 | Long-lived; unit collection and story mode |
| [Toilet Tower Defense](https://www.switchbladegaming.com/roblox/best-tower-defense-games/) | 5.9B visits | Simple and silly; aimed at casual, younger players; rarity tiers |
| [Tower Defense Simulator](https://www.switchbladegaming.com/roblox/best-tower-defense-games/) | 1.5B+ visits | The classic: 20+ towers, two upgrade paths each, no gacha |

What we take from them:

- **Your avatar lives on the map.** You walk around the battlefield while you build. It makes the match feel like a place, and it lets friends see each other.
- **A ghost preview before you place.** A see-through tower plus its range follows the pointer.
- **Short matches, deep collection.** A run fits in 10 to 20 minutes, but towers, upgrades and cosmetics keep players coming back for weeks.
- **Co-op is the glue.** Sessions run from 4 to 24 players across the genre. Playing with a friend is the main reason people return.
- **Readable enemies.** Each enemy type has a distinct silhouette, colour and health bar.
- **What we skip:** anime licences and paid random summons. Our hook is fashion and princess fantasy. Anything sold is a look at a fixed price, never power and never a random draw.

## Lessons from Roblox dress-up games

Dress-up games win on one feeling: seeing yourself transformed and having other people see it too. Our TD is unusual in having that hook, and it should show up in every match, not only in a menu.

| Game | Scale | What it does best |
| --- | --- | --- |
| [Dress to Impress](https://en.wikipedia.org/wiki/Dress_to_Impress) | 2.7B plays; peak 651K players at once (2024) | 6-minute themed dressing round, runway walk, 1 to 5 star votes, top 3 on a podium |
| [Royale High](https://en.wikipedia.org/wiki/List_of_Roblox_games) | 8.2B visits by Oct 2022; live since 2017 | Fantasy royal school roleplay; long-term outfit collecting; seasonal events |

What we take from them:

- **A real room to dress in.** Walking to a rack and trying something on is part of the fun.
- **Layers and colour.** Players spend most of their time on small colour choices.
- **A stage moment.** Ours is the castle balcony between waves and a victory pose when the gate holds.
- **Poses and emotes are shareable.** A good victory pose is free marketing.
- **Seasonal themes.** Moonrose Castle can host a "Winter Ball" or "Rose Festival" reskin.
- **Audience note:** both games reached young players first and then drew older players, which points to a bright, readable look over a babyish one.

## Core experience: a castle you walk

A match is a walk through Moonrose Castle, not a screen of buttons. Where the princess stands matters: towers near her fight harder and her tiara casts around her, so running between the two roads is the core decision.

**The map.** Two roads climb toward Moonrose Castle and meet at the gate:

- **Thornwood Road (upper):** winds through a rose-bramble forest.
- **Moonlake Road (lower):** runs past Moonlake.
- **The courtyard:** the Royal Dressing Room, behind the gate.
- **Build pads:** 16 glowing rose circles, eight between the roads and eight on their far sides. The roads run 52 to 76 studs apart, so walking from one to the other takes about 3 to 5 seconds: close enough to answer both, far enough that moving is a real choice.

**Controls** (keyboard, touch and gamepad all supported):

| Action | Keyboard and mouse | Touch | Gamepad |
| --- | --- | --- | --- |
| Walk | WASD | Thumbstick | Left stick |
| Pick a tower | 1 to 5, or click the hotbar | Tap the hotbar | D-pad left/right |
| Place | Click a rose pad, or stand on one and press E | Tap a pad twice | X |
| Upgrade or sell | Click the tower; U upgrades, X sells | Tap the tower | Panel buttons |
| Tiara cast | F | Tiara card | Y |
| Royal View | R toggles an overhead planning camera | Button | L1 |

**Royal View** switches to an overhead camera over the whole map. Roblox's orthographic camera is still a Studio-only beta, so the built version uses a high perspective camera.

**A match, start to finish:** dress in the Royal Dressing Room, step through the Mirror Portal, place a first tower to start wave 1, fight 15 waves in three chapters with short breaks, face the Mirror Witch in wave 15, then collect rewards.

## Princesses, towers and enemies in 3D

**The princess is you.** Each player plays as their own Roblox avatar, dressed in our gown, tiara, charm and slippers. Face, skin, hair and back accessories stay; hats and clothing are set aside for the outfit. The old "post" becomes the rose pad where she stands, and "moving posts" becomes walking. A crown sets her play style:

| Crown | Rule | In 3D |
| --- | --- | --- |
| Rose Crown | Tiara lasts 1 s longer; towers near her post attack 12% faster | Strong when she holds a spot |
| Moon Crown | Tiara recharges 3 s faster | Walks faster between roads |

The crowns keep the old Briar and Lumi save IDs, so existing progress carries over.

**Enemies.** Each has its own shape and colour plus a floating health bar: Thistle Foe (basic), Briar Runner (fast), Mirror Knight (armoured), Mirror Shade (hidden until close), Mirror Witch (boss, wave 15, copies herself onto the other road), Witch Echo, plus the phase 4 foes below.

**Gate hearts** stay at 12. The gate door darkens as hearts are lost.

## Phase 4: deeper tower defense

Phase 4 turns the six-wave demo into a real tower defense: three tower families, knights and cavalry that march out to fight, a tech tree that unlocks the roster over many runs, and three-tier upgrades.

**Status: built, not yet playtested.** All eleven towers, Tier 3 paths, knights, cavalry, griffins, the three new foes, 16 pads, 5-tower loadouts, the War Table station and the 15-wave campaign are in the game code. A bot that plays the full campaign wins all 15 waves with a mixed loadout and loses at wave 13 with damage towers alone. One gap remains: in those bot runs a damage + utility build without troops also wins, so troops are strong but not yet required. Balancing waves 11 to 15 against that build is the next tuning pass.

**What the big Roblox tower defense games do.** [Tower Defense Simulator](https://bloxodes.com/wiki/tower-defense-simulator/towers) sorts its towers by job: damage (Scout, Soldier), support that buffs or heals (Commander, Medic), economy (Farm), and spawners that send units down the path (Military Base, Crook Boss). Players unlock towers slowly, from free starters to 4,000 coins and account level 30, and many towers cap how many copies you can place. [Anime Defenders](https://www.switchbladegaming.com/roblox/best-tower-defense-games/) gives each unit a skill tree with five possible final builds. The lesson: variety of jobs, a long unlock ladder and deep upgrades keep players coming back.

**Three tower families.**

| Family | Tower | What it does | How you get it |
| --- | --- | --- | --- |
| Damage | Kitty Archer | Steady shots; hits fliers | Starter |
| Damage | Lantern Owl | Splash damage that pierces armour | Starter |
| Damage | Puppy Ballista | Very long range; each bolt pierces a line of foes | Arms branch |
| Damage | Starfall Spire | Slow, huge star strikes that also hit hidden Shades | Arms branch |
| Utility | Thorn Hedge | Slows the leading ground foes | Starter |
| Utility | Glass Guard | Stalls one strong foe | Court branch |
| Utility | Bell Tower | Nearby towers attack 15% faster | Court branch |
| Utility | Fairy Fountain | Extra crowns every wave; heals nearby troops | Court branch |
| Troops | Knight Hall | Three Bunny Knights hold the road and fight | Starter |
| Troops | Unicorn Stables | A unicorn charge rides down the road every 20 seconds | Barracks branch |
| Troops | Griffin Roost | Flying riders that strike foes knights can't block | Barracks branch |

**How troops work.**

- **Bunny Knights** stand at a rally point on the road beside their hall. Each knight holds up to two ground foes, who stop to fight her. Fallen knights return after 10 seconds. Rally points are automatic.
- **Unicorn cavalry** ride out from the castle gate toward the enemy gates, striking every ground foe they pass once, until their charge runs out.
- **Griffin riders** circle their roost and dive on fliers and the floating Mirror Witch first.
- Foes fight back: knights have health bars, and Thorn Ogres smash every knight holding them.

**Upgrades.** Every tower upgrades from Tier 1 to Tier 2, then picks one of two Tier 3 paths. Example: a Knight Hall becomes a **Paladin Hall** (tough knights who heal each other) or a **Lancer Hall** (knights who hit far harder).

**Tech tree.** The Royal Workshop has three tower branches; each node needs the one above it and costs Blueprints:

- **Arms (damage):** Puppy Ballista → Rose Steel (damage towers hit 10% harder) → Starfall Spire.
- **Court (utility):** Glass Guard → Bell Tower → Fairy Fountain (Gate Bastion also hangs off Glass Guard).
- **Barracks (troops):** Unicorn Stables → Knight Captains (one more knight per hall) → Griffin Roost.
- **Starters, no unlock needed:** Kitty Archer, Lantern Owl, Thorn Hedge, Knight Hall.

**Roster and loadout.** A run brings a **loadout of 5 towers**, chosen at the War Table in the Dressing Room. Four starters cover all three families.

**More to fight.** The campaign has 15 waves in three chapters (Thornwood Dusk, Moonlake Night, The Mirror Witch), with three new foes:

- **Moth Swarm:** flying, so knights and hedges can't touch it; needs archers, mages, ballistas, starfall or griffins.
- **Thorn Ogre:** huge health, smashes knights; needs slows and stalls.
- **Mirror Healer:** heals nearby foes; needs long-range damage.

Waves 11 to 15 add runner rushes that slip past slows.

**Phase 4 decisions.** All five recommendations were confirmed and built: 16 fixed pads, 5-tower loadouts, Blueprint unlocks (one per 3 waves cleared plus first-time rewards), automatic rally points and 15 waves in three chapters.

## The Royal Dressing Room

The lobby is a walk-in marble hall in the castle courtyard, and it replaces the old full-screen menus. Colonnades with rose garlands line both sides, chandeliers hang over a carpet runway, and petals drift down. Each station has a glowing ring on the floor to step onto, and its displays (tiaras on velvet cushions, a dress form for every gown, charms in a glass case, crowns under glass domes) turn slowly.

| Station | What you do there |
| --- | --- |
| Tiara Vanity | Tiara slot |
| Gown Gallery | Dress slot, plus eight gown colour palettes (appearance only) |
| Slipper Wall | Shoes slot |
| Charm Case | Charm slot |
| Crown Pedestals | Choose the Rose Crown or the Moon Crown |
| Royal Runway | Choose your victory pose and strike it on the mirror stage |
| War Table | Choose the 5-tower loadout |
| Royal Workshop | Spend Blueprints on recipes and the tech tree |
| Mirror Portal | Start a run |
| Fashion Show Bell | Start or join a Royal Fashion Show |
| Hall of Nights | See the best waves and the Endless Night looks |
| Royal Boutique | Try on looks-only gowns and pet outfits |

Each station opens its wardrobe page as a side panel while the camera frames the princess, so changes show on her at once. Every gown has its own cut: Starlight is a full ball gown, Roseguard has a petal hem, Wanderweave has three tiers and Moonlit is an A-line.

**Victory poses.** When the gate holds, she strikes her chosen pose while the camera circles her, with confetti and fireworks over the castle. Royal Curtsy and Crown Cheer are open from the start; Star Reach, Ballroom Twirl and Blown Kiss unlock at a best run of 5, 10 and 15 waves. Poses are joint keyframes played on the player's own avatar, so they need no uploaded animations, and every player in the server sees them. "Equip" (gear with powers) and "Wear as look" (appearance only) stay separate, so players never choose between strong and pretty. What she wears is what she fights in.

## Between battles and after the win

- **Endless Night:** after the campaign, monsters keep coming and get tougher until the gate falls. The best wave goes on a leaderboard in the courtyard, for friends and worldwide, and looks-only pieces unlock at waves 20, 25 and 30.
- **Royal Fashion Show:** a theme, a minute to dress up, a runway walk and a vote. Pet judges make it work for one princess too, and starter pieces can match every theme, so it rewards taste, not progress or purchases.
- **Royal Boutique:** paid looks for princesses and pets. They change nothing in battle.

## Look, camera, HUD and sound

The target look is a storybook castle at twilight: soft, chunky shapes in pastel pink, lilac and cream, with units that read clearly from far away.

- **Lighting tells the story:** wave 1 starts at sunset, and the sky darkens each wave until the Mirror Witch arrives under a full moon in the final wave.
- **Shapes:** rounded, slightly oversized props, like a toy castle, with soft materials: marble, brick, slate roofs, fabric, metal trim.
- **The grounds:** a terrain meadow with swaying grass, pink cobbled roads, a moon lake with a sandy shore, blossom trees, flower beds, fireflies and drifting clouds. Castle towers have pointed roofs, pennants and glowing windows; banners hang either side of the arched gate.
- **Effects:** arrows, magic orbs, thorn bursts, star strikes, death bursts with floating crown rewards, gate-hit flashes.

**HUD.** Top centre: wave, gate hearts and crowns, plus wave and chapter banners. Bottom: a hotbar with five tower cards (the loadout), the tiara button with its cooldown, and Next wave. In the world: range highlights, health bars and a see-through preview before placing.

**Sound** (phase 5): a gentle harp-and-strings theme, drums as waves get harder, a castle horn for each wave, built on Roblox's AudioPlayer and AudioEmitter.

## What we keep and what we rebuild

The game rules stay server-authoritative and tested; the client was rebuilt.

| Part | File |
| --- | --- |
| Catalogue: towers, enemies, waves, gear, Workshop | `src/shared/Content.luau` |
| Match rules | `src/shared/Match.luau` |
| Profile, rewards and save namespace | `src/shared/Profile.luau` |
| Map geometry | `src/shared/Layout.luau` |
| Victory poses | `src/shared/Poses.luau` |
| Fashion Show rules | `src/shared/Show.luau` |
| Server, world builder, princess outfit | `src/server/` |
| 3D client, models, effects, Dressing Room panels, pose player | `src/client/` |
| Tests | `tests/match.luau`, `tests/profile.luau`, `tests/poses.luau`, `tests/show.luau` |

## Build milestones

Five milestones, each closed by a playable gate:

1. **Graybox castle** (built, not yet playtested). Gate: a full run plays start to finish in 3D.
2. **Make it beautiful** (built, not yet playtested; second graphics pass added terrain, materials and castle detail). Gate: screenshots read clearly at a glance on PC and phone.
3. **Royal Dressing Room** (built, not yet playtested; now with the player's own avatar, the marble hall and victory poses). Gate: an outfit change is visible in the next match.
4. **Deeper tower defense** (built, not yet playtested). Gate: winning wave 15 takes all three tower families.
5. **Co-op and polish** (next): 2 to 4 princesses per match, music and sound, touch and gamepad pass, low-end phone performance. Gate: you play a full run and sign off for launch.

A private test experience (place 121951768917956) was published from Studio for play-testing.

## Decisions for you

| Decision | Options | Recommendation |
| --- | --- | --- |
| Who is the princess? | Decided: the player's own Roblox avatar wearing our outfits. Briar and Lumi became the Rose and Moon Crowns | Done |
| Solo or co-op? | Solo only, or 2 to 4 princesses defending together | Build solo first, keep the code ready for co-op as milestone 5 |
| How free is movement? | Free walking, or tap-to-jump between posts | Free walking; the pad she stands on counts as her post |
| Paid items | Decided: cosmetic-only, never paid power. Two gowns and a set of pet outfits are built; the live passes, names and prices still need the owner's go-ahead | Start with these three and add more only if players like them |
| Where art comes from | Hand-built from parts, AI mesh tools, Creator Store, or an artist | Hand-built from parts now, then an artist pass on the princesses |
| How many maps | One castle, or several | One castle, Moonrose, done well; seasonal reskins after launch |

## Sources

Player and visit counts are as each page stated them and move daily.

- [Tower Defense Is Thriving on Roblox](https://rowatcher.com/news/tower-defense-is-thriving-on-roblox-inside-the-genre-s-renaissance), RoWatcher
- [Best Roblox Tower Defense Games in 2026](https://www.switchbladegaming.com/roblox/best-tower-defense-games/), Switchblade Gaming
- [Tower Defense Simulator towers](https://bloxodes.com/wiki/tower-defense-simulator/towers), Bloxodes (tower roles, unlock costs and upgrade caps, Nov 2026)
- [Dress to Impress](https://en.wikipedia.org/wiki/Dress_to_Impress), Wikipedia
- [List of Roblox games](https://en.wikipedia.org/wiki/List_of_Roblox_games) (Royale High entry), Wikipedia
