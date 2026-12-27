--!strict
-- Shared catalog. Client text and server effects use the same stable IDs.
local C = {}
C.namespace = "PrincessPowerTDProfiles_v1"
C.slots = {"tiara", "dress", "shoes", "charm"}
-- You play as your own avatar, dressed as a princess. A crown sets your play style.
-- The first two IDs ("Briar", "Lumi") stay as they are so existing saves keep their choice.
-- Fields: cast (extra tiara seconds), move (seconds between post changes), aura (attack
-- interval near your post), recharge (seconds off the tiara's recharge), walk (walk
-- speed), damage (damage near your post), startCrowns, waveCrowns (after each wave),
-- troops (knight health and damage), reach (extra tiara reach), best (best run needed).
C.heroes = {
	Briar = {name = "Rose Crown", detail = "Hold one road. Your tiara lasts 1 second longer, and towers near you attack 12% faster.", cast = 1, move = 7, aura = .89, color = "#A24E72"},
	Lumi = {name = "Moon Crown", detail = "Cover both roads. Your tiara recharges 3 seconds faster, and you walk faster.", cast = 0, move = 4, aura = 1, recharge = 3, walk = 19, color = "#7465C7"},
	Sol = {name = "Sun Crown", detail = "Towers near you hit 15% harder.", cast = 0, move = 6, aura = 1, damage = 1.15, color = "#E8A33C", best = 3},
	Pearl = {name = "Pearl Crown", detail = "Start with 40 extra crowns, and earn 8 more after every wave.", cast = 0, move = 6, aura = 1, startCrowns = 40, waveCrowns = 8, color = "#9FB8C8", best = 6},
	Thorn = {name = "Thorn Crown", detail = "Your knights have 25% more health and hit 25% harder.", cast = 0, move = 6, aura = 1, troops = 1.25, color = "#5E8A55", best = 9},
	Star = {name = "Star Crown", detail = "Your tiara covers more road and recharges 2 seconds faster.", cast = 0, move = 6, aura = 1, reach = .05, recharge = 2, color = "#6F86E0", best = 12},
}
C.heroOrder = {"Briar", "Lumi", "Sol", "Pearl", "Thorn", "Star"}
-- Victory poses: struck when the gate holds, and on the Dressing Room runway.
-- `best` is the best run (waves cleared) needed to unlock the pose.
C.poses = {
	curtsy = {name = "Royal Curtsy", best = 0, text = "A deep, graceful curtsy."},
	cheer = {name = "Crown Cheer", best = 0, text = "Both arms up and a happy hop."},
	star = {name = "Star Reach", best = 5, text = "One hand to the stars, one on the hip."},
	twirl = {name = "Ballroom Twirl", best = 10, text = "A full spin with arms held wide."},
	kiss = {name = "Blown Kiss", best = 15, text = "A blown kiss to the cheering castle."},
}
C.poseOrder = {"curtsy", "cheer", "star", "twirl", "kiss"}
C.gear = {
	thorn = {name="Thorn Tiara", slot="tiara", power=true, text="Roots foes near you in place for 3 seconds.", next="Level 2: root lasts 0.6 seconds longer.", third="Wider cast: covers more of the road. Quick cast: recharges 5 seconds faster.", color="#BEE890"},
	frost = {name="Frost Tiara", slot="tiara", power=true, text="Slows foes near you for 5 seconds.", next="Level 2: frost lasts 1 second longer.", third="Wider cast: covers more of the road. Quick cast: recharges 5 seconds faster.", color="#91E6FF", unlock="frost"},
	-- The invite reward (see Referral.luau): both friends get one. Never sold.
	forgetmenot = {name="Forget-Me-Not Circlet", slot="tiara", power=false, invite=true, text="Little blue flowers and a gold heart. You and a friend each get one. Just for looks.", color="#7FB2F5"},
	starlight = {name="Starlight Gown", slot="dress", power=true, text="Nearby Lantern Owls splash a wider area.", next="Level 2: an even wider splash.", third="Reach: works farther from you. Focus: an even bigger splash.", color="#5967BB"},
	roseguard = {name="Roseguard Dress", slot="dress", power=true, text="Thorn Hedges and Glass Guards near you hold foes longer.", next="Level 2: holds foes even longer.", third="Reach: works farther from you. Focus: holds foes longer.", color="#B3537F", unlock="roseguard"},
	wanderweave = {name="Wanderweave Dress", slot="dress", power=true, text="When you move, the rose pad you left keeps slowing foes for a few seconds.", next="Level 2: the rose pad you leave slows foes for 2 more seconds.", third="Reach: works farther from you. Focus: holds foes longer.", color="#7558A3", unlock="wanderweave"},
	glass = {name="Glass Slippers", slot="shoes", power=true, text="You walk faster and switch rose pads sooner.", next="Level 2: switch rose pads even sooner.", third="Reach: even quicker moves. Focus: casting your tiara lets you move again right away.", color="#9EE6EE"},
	boots = {name="Briar Boots", slot="shoes", power=true, text="Stand on one rose pad for 3 seconds and the tower there attacks 20% faster.", next="Level 2: nearby tower attacks faster still.", third="Reach: also speeds up the next rose pad along. Focus: works after 1 second instead of 3.", color="#783D60"},
	lantern = {name="Little Lantern", slot="charm", power=true, text="Reveals disguised foes near you.", next="Level 2: reveal over a longer stretch.", third="Reach: reveals farther. Focus: revealed foes take extra damage.", color="#FFD47B"},
	mirror = {name="Pocket Mirror", slot="charm", power=true, text="Earn 10 extra crowns after every wave where the gate takes no hits.", next="Level 2: earn 5 more crowns.", third="Reach: still pays if the gate takes one hit. Focus: more crowns.", color="#F1ABDE"},
	petal = {name="Petal Circlet", slot="tiara", power=false, text="A circlet of petals. Just for looks.", color="#FFADD5"},
	moon = {name="Moonlit Dress", slot="dress", power=false, text="A moonlit mermaid gown. Just for looks.", color="#AD95DF"},
	ribbon = {name="Ribbon Shoes", slot="shoes", power=false, text="Shoes tied with ribbons. Just for looks.", color="#F9A3B4"},
	brooch = {name="Pearl Brooch", slot="charm", power=false, text="A bright pearl. Just for looks.", color="#F5F2E4"},
	starburst = {name="Starburst Tiara", slot="tiara", power=true, text="Rains stars on foes near you, striking each one hard.", next="Level 2: stars strike 40% harder.", third="Wider cast: covers more of the road. Quick cast: recharges 5 seconds faster.", color="#FFD95C"},
	butterfly = {name="Butterfly Tiara", slot="tiara", power=false, text="Fluttering butterfly wings. Just for looks.", color="#B9A3FF"},
	bluebell = {name="Bluebell Gown", slot="dress", power=true, text="Bunny Knights from Knight Halls near you hit 25% harder and heal over time.", next="Level 2: they hit 40% harder.", third="Reach: works farther from you. Focus: they heal much faster.", color="#8FB2F2"},
	cloud = {name="Cloud Slippers", slot="shoes", power=true, text="Your tiara recharges 3 seconds faster.", next="Level 2: 2 seconds faster still.", third="Reach: your tiara covers more road. Focus: recharges 2 more seconds faster.", color="#DDE7FF"},
	ruby = {name="Ruby Heels", slot="shoes", power=false, text="Sparkling ruby heels. Just for looks.", color="#E2526E"},
	wish = {name="Wishing Star", slot="charm", power=true, text="Earn 1 extra crown for every foe defeated.", next="Level 2: 2 extra crowns per foe.", third="Reach: also 10 crowns after every wave. Focus: 3 extra crowns per foe.", color="#FFE48A"},
	locket = {name="Heart Locket", slot="charm", power=false, text="A golden heart locket. Just for looks.", color="#FF8DB5"},
	-- Endless Night looks: `endless` is the wave to clear in one run.
	nightstar = {name="Night Star Tiara", slot="tiara", power=false, endless=20, text="A crescent moon and glowing stars. Just for looks.", color="#BFC8FF"},
	nightfall = {name="Nightfall Gown", slot="dress", power=false, endless=25, text="A midnight ball gown lit by constellations. Just for looks.", color="#3E3A86"},
	aurora = {name="Aurora Gown", slot="dress", power=false, endless=30, text="Northern lights ripple down the skirt. Just for looks.", color="#5CCFC0"},
	-- Royal Boutique looks: `pass` is a key of C.passes. Never a power.
	swan = {name="Swan Princess Gown", slot="dress", power=false, pass="swan", text="A pale feather gown with folded wings. Just for looks.", color="#AEB2DA"},
	blossom = {name="Cherry Blossom Gown", slot="dress", power=false, pass="blossom", text="Layers of pink petals under a blossom branch. Just for looks.", color="#EE8DB4"},
}
C.gearOrder = {"thorn", "frost", "starburst", "petal", "butterfly", "nightstar", "forgetmenot", "starlight", "roseguard", "wanderweave", "bluebell", "moon", "nightfall", "aurora", "swan", "blossom",
	"glass", "boots", "cloud", "ribbon", "ruby", "lantern", "mirror", "wish", "brooch", "locket"}
C.defaults = {tiara="thorn", dress="starlight", shoes="glass", charm="lantern"}
-- Gown colour palettes: appearance only, never power.
C.palettes = {
	rose={name="Rose", color="#F29CC4"}, lilac={name="Lilac", color="#B9A2EC"}, moon={name="Moonlit Blue", color="#8FB4F0"},
	mint={name="Mint", color="#9FE0C2"}, sunrise={name="Sunrise", color="#F7B98A"}, pearl={name="Pearl", color="#F5EEF2"},
	midnight={name="Midnight", color="#4B3F8F"}, berry={name="Berry", color="#B44B7E"},
}
C.paletteOrder = {"rose", "lilac", "moon", "mint", "sunrise", "pearl", "midnight", "berry"}
-- First visit: ready-made looks, one tap from the first battle. Appearance only (her powers
-- stay the starter set's), and every piece is one she already owns.
C.firstLooks = {
	court = {name="Midnight Court", text="A sleek gown in midnight blue", tint="midnight", looks={tiara="butterfly", dress="moon", shoes="ribbon", charm="brooch"}},
	rose = {name="Rose Ball", text="A full ball gown and a petal circlet", tint="berry", looks={tiara="petal", dress="starlight", shoes="ruby", charm="locket"}},
	wild = {name="Wildflower", text="Bell-flower skirts and a star tiara", tint="mint", looks={tiara="starburst", dress="bluebell", shoes="cloud", charm="wish"}},
}
C.firstLookOrder = {"court", "rose", "wild"}
-- Hairstyles: appearance only, built on her head (see Princess.hair). "own" keeps the
-- avatar's own hair. `best` is the best run (waves cleared) needed to unlock the style.
C.hairstyles = {
	own = {name = "My Own Hair", best = 0, text = "Your avatar's own hair."},
	waves = {name = "Long Waves", best = 0, text = "Long, soft waves down your back."},
	bun = {name = "Royal Bun", best = 0, text = "A high bun with a ribbon and two side curls."},
	pony = {name = "High Ponytail", best = 0, text = "A swishy ponytail tied with a bow."},
	twintails = {name = "Twin Tails", best = 3, text = "Two long tails tied up high."},
	bob = {name = "Curly Bob", best = 6, text = "Short, bouncy curls."},
	braid = {name = "Side Braid", best = 9, text = "A long braid over one shoulder."},
}
C.hairOrder = {"own", "waves", "bun", "pony", "twintails", "bob", "braid"}
C.hairColors = {
	chestnut = {name = "Chestnut", color = "#7A4A2E"}, ebony = {name = "Ebony", color = "#2E2431"}, honey = {name = "Honey Blonde", color = "#EAC47E"},
	strawberry = {name = "Strawberry", color = "#E79E78"}, auburn = {name = "Auburn", color = "#9C3F2B"}, silver = {name = "Silver", color = "#DADDE8"},
	candy = {name = "Candy Pink", color = "#F59BCA"}, lavender = {name = "Lavender", color = "#B99CEA"}, sky = {name = "Sky Blue", color = "#8FC6F3"},
	mint = {name = "Mint", color = "#9FE3C6"},
}
C.hairColorOrder = {"chestnut", "ebony", "honey", "strawberry", "auburn", "silver", "candy", "lavender", "sky", "mint"}
C.tree = {
	-- Outfit recipes.
	frost = {name="Frost Forge", branch="Crowncraft", cost=2, text="Unlocks the Frost Tiara recipe."},
	watch = {name="Mirror Watch", branch="Crowncraft", cost=2, need="frost", text="You get 4 more seconds of warning before the Mirror Witch copies herself."},
	roseguard = {name="Roseguard Pattern", branch="Royal Tailoring", cost=2, text="Unlocks the Roseguard Dress: Thorn Hedges and Glass Guards near you hold foes longer."},
	wanderweave = {name="Wanderweave", branch="Royal Tailoring", cost=2, need="roseguard", text="Unlocks the Wanderweave Dress: the rose pad you leave keeps slowing foes."},
	-- Tower families: Arms (damage), Court (utility), Barracks (troops).
	ballista = {name="Crossbow Works", branch="Arms", cost=2, text="Unlocks the Puppy Ballista: very long range, bolts pierce a line of foes."},
	rosesteel = {name="Rose Steel", branch="Arms", cost=3, need="ballista", text="Damage towers hit 10% harder."},
	starfall = {name="Star Observatory", branch="Arms", cost=4, need="rosesteel", text="Unlocks the Starfall Spire: huge star strikes that also hit hidden Shades."},
	guard = {name="Glassworks", branch="Court", cost=2, text="Unlocks the Glass Guard: it stops a strong foe in its tracks."},
	sloth = {name="Sloth Sanctuary", branch="Court", cost=2, need="guard", text="Unlocks the Sleepy Sloth: a lullaby that slows foes, then puts them to sleep."},
	bell = {name="Bell Foundry", branch="Court", cost=2, need="guard", text="Unlocks the Bell Tower: nearby towers attack faster."},
	fountain = {name="Fairy Spring", branch="Court", cost=3, need="bell", text="Unlocks the Fairy Fountain: extra crowns every wave, and it heals nearby troops."},
	bastion = {name="Gate Bastion", branch="Court", cost=2, need="guard", text="Your gate gets 3 more hearts in every battle."},
	stables = {name="Unicorn Stables", branch="Barracks", cost=2, text="Unlocks the Unicorn Stables: a unicorn charge rides down the road."},
	captains = {name="Knight Captains", branch="Barracks", cost=3, need="stables", text="Each Knight Hall sends out one more knight."},
	griffin = {name="Griffin Eyrie", branch="Barracks", cost=4, need="captains", text="Unlocks the Griffin Roost: flying riders that strike foes knights can't block."},
}
C.nodeOrder = {"ballista", "rosesteel", "starfall", "guard", "sloth", "bell", "fountain", "bastion", "stables", "captains", "griffin", "frost", "watch", "roseguard", "wanderweave"}

-- Towers come in three families. Every tower upgrades to Tier 2, then picks one of two
-- Tier 3 paths ("a" or "b"). `limit` caps copies of one tower in a run.
C.families = {
	damage = {name="Damage", color="#F79EBF"},
	utility = {name="Utility", color="#92DCAD"},
	troops = {name="Troops", color="#A9BDF5"},
}
C.familyOrder = {"damage", "utility", "troops"}
C.loadoutSize = 5
-- Pets: a companion who follows the princess everywhere and adds a small power from her
-- post. Pets are earned by playing, never bought: `best` is the best run (waves cleared)
-- that unlocks one, `streak` the daily-visit streak that does. Level 2 costs Stitchstones.
-- `mesh` is the pet's plush model (a Model asset made with Studio's mesh generator, owned by
-- the game's creator; the server loads it, see PetMeshes), `height` its size in studs and
-- `fly` how far above her hips a floating pet hovers.
C.pets = {
	bunny = {name = "Hoppy", kind = "Bunny", text = "You walk faster.", next = "Level 2: faster still.", color = "#FFF0F6", mesh = 94823925701006, height = 2.2},
	puppy = {name = "Biscuit", kind = "Puppy", best = 3, text = "Your knights and unicorns are 10% stronger.", next = "Level 2: 18% stronger.", color = "#E8C29A", mesh = 139554403043556, height = 2.1},
	kitten = {name = "Mittens", kind = "Kitten", best = 6, text = "Towers near you reach 8% farther.", next = "Level 2: 12% farther.", color = "#F4B98C", mesh = 124605933037802, height = 2.1},
	sloth = {name = "Snooze", kind = "Sloth", streak = 3, text = "Foes on the road beside you get drowsy and slow down.", next = "Level 2: they get drowsier.", color = "#8E7A6B", mesh = 92952028317025, height = 2, fly = .7},
	fox = {name = "Pip", kind = "Fox", streak = 7, text = "Your tiara recharges 2 seconds faster, and you spot hidden foes near you.", next = "Level 2: 3 seconds faster.", color = "#F2A16B", mesh = 96832046200762, height = 2.1},
	dragon = {name = "Ember", kind = "Baby Dragon", best = 15, text = "Towers near you set foes alight: they burn for 3 seconds.", next = "Level 2: a hotter burn.", color = "#9ADFB0", mesh = 74855404742029, height = 2.3, fly = 1.1},
}
-- Plush figures: the foes, troops and tower animals, made and loaded the same way as the
-- pets (see PetMeshes). `height` is in studs; Models draws the built-in stand-ins until
-- they load.
C.plush = {
	foot = {mesh = 91825144537677, height = 3.3}, runner = {mesh = 113052651965405, height = 3.3},
	armor = {mesh = 92846890467242, height = 4.1}, shade = {mesh = 81598819758258, height = 3.2},
	witch = {mesh = 91643365735252, height = 10}, moth = {mesh = 89093014431949, height = 2.3},
	ogre = {mesh = 110340392712426, height = 7}, healer = {mesh = 98843941406091, height = 4.4},
	gumdrop = {mesh = 111277113406669, height = 3.2}, gumbaby = {mesh = 92022901474282, height = 1.8},
	knight = {mesh = 106632490380042, height = 4.4}, unicorn = {mesh = 107333975925939, height = 5},
	kitty = {mesh = 103084530773948, height = 3}, owl = {mesh = 131106975046375, height = 3.7},
	corgi = {mesh = 96062161095727, height = 2.8}, bear = {mesh = 96241376243175, height = 4},
	griffin = {mesh = 129657141104315, height = 2.6}, hedgehog = {mesh = 94211200275545, height = 1.9},
	frog = {mesh = 74905032157987, height = 1.9}, chick = {mesh = 81577116938198, height = 1.8},
}
C.petOrder = {"bunny", "puppy", "kitten", "sloth", "fox", "dragon"}
C.petLevelCost = 4
-- How a pet is earned, in words.
function C.petUnlock(id: string): string
	local def = C.pets[id]
	if def.best then return if def.best >= #C.waves then "Win the campaign" else "Clear " .. def.best .. " waves in one run" end
	if def.streak then return "Visit " .. def.streak .. " days in a row" end
	return "Free"
end
-- Pet outfits: appearance only. `pass` outfits come with the Royal Pet Outfits pass.
C.petOutfits = {
	none = {name = "No outfit", color = "#D3C2E0"},
	bow = {name = "Ribbon Bow", color = "#F28BB8"},
	crown = {name = "Tiny Crown", color = "#F3CC89", pass = "petoutfits"},
	wizard = {name = "Wizard Hat", color = "#8C78D8", pass = "petoutfits"},
	wings = {name = "Fairy Wings", color = "#BFEBFF", pass = "petoutfits"},
}
C.petOutfitOrder = {"none", "bow", "crown", "wizard", "wings"}
-- Royal Fashion Show (see Show): the first shows each UTC day pay Stitchstones.
C.showsPerDay = 3
C.showStones = 2
C.showCrownStones = 1
-- Royal Boutique: one-time game passes for looks, never power. `id` is the game pass on
-- the experience; 0 means it hasn't been created, and the item stays out of the shop.
-- `price` is the planned price in Robux: the shop always shows Roblox's live price.
C.passes = {
	swan = {id = 2130806057, price = 149, name = "Swan Princess Gown", gear = "swan", text = "A pale feather gown with folded wings. Wear it with any power."},
	blossom = {id = 2132323382, price = 149, name = "Cherry Blossom Gown", gear = "blossom", text = "Layers of pink petals under a blossom branch. Wear it with any power."},
	petoutfits = {id = 2128957795, price = 99, name = "Royal Pet Outfits", outfits = {"crown", "wizard", "wings"}, text = "A Tiny Crown, a Wizard Hat and Fairy Wings, for every pet you meet."},
}
C.passOrder = {"swan", "blossom", "petoutfits"}
-- Daily rewards: the first visit each UTC day. Visiting on back-to-back days builds a
-- streak; day 7 and every day after it pay the top reward. Missing a day starts over at 1.
C.daily = {{stones = 3}, {stones = 3}, {stones = 4}, {stones = 4}, {stones = 5}, {stones = 5}, {stones = 6, plans = 1}}
-- Roblox badges, created on the experience on 2026-12-22. A badge with id 0 would be one
-- not created yet, and is never awarded.
C.badges = {
	welcome = {id = 3758944049757613, name = "Welcome, Princess!", text = "Visit Princess Power Tower Defense."},
	stylist = {id = 1663342135563830, name = "Royal Stylist", text = "Try a new hairstyle or hair color in the Royal Dressing Room."},
	halfway = {id = 3709461242256783, name = "Halfway Hero", text = "Clear 8 waves in one battle."},
	victory = {id = 1264082080400160, name = "Castle Saved", text = "Clear all 15 waves and defeat the Mirror Witch."},
	streak = {id = 3775797408519831, name = "Week of Wonder", text = "Visit 7 days in a row."},
}
C.badgeOrder = {"welcome", "stylist", "halfway", "victory", "streak"}
-- Co-op: up to teamSize princesses share a battle. Foes gain teamHp of their health for
-- each princess past the first; a princess who joins late starts with lateCrowns extra
-- for every wave already cleared. starburst is the Starburst Tiara's damage per strike
-- (scaled like foe health).
C.teamSize = 4
C.teamHp = .2 -- tuned with the co-op campaign bot (tests/match.luau): 2-4 princesses win about as solo does
C.lateCrowns = 30
C.starburst = 24
C.towers = {
	archer = {name="Kitty Archer", family="damage", cost=34, upgrade={28, 45}, limit=6, air=true,
		range=.28, interval=1, damage=8, armorMult=.48,
		tier2={range=.30, interval=.88, damage=12, armorMult=.62, note="faster shots, +4 damage, pierces more armor."},
		paths={a={name="Volley Kitties", targets=3, note="Each volley hits 3 foes."},
			b={name="Longbow Kitty", range=.40, damage=24, armorMult=.9, note="Long range, heavy armor-piercing shots."}},
		text="Steady shots that also hit flying foes. Armor cuts their damage.", color="#F79EBF"},
	mage = {name="Lantern Owl", family="damage", cost=48, upgrade={38, 55}, limit=4, air=true,
		range=.26, interval=2.05, damage=10, splashBase=.11,
		tier2={range=.28, interval=1.95, damage=15, splashBase=.14, note="stronger +5 splash damage over a wider radius."},
		paths={a={name="Nova Owl", damage=20, splashBase=.2, note="Huge blasts over a wide area."},
			b={name="Frostfire Owl", damage=18, chill=2, note="Blasts also slow foes for 2 seconds."}},
		text="Blasts groups of foes and gets through armor.", color="#F2C077"},
	ballista = {name="Puppy Ballista", family="damage", cost=60, upgrade={45, 70}, limit=3, unlock="ballista", air=true,
		range=.45, interval=2.4, damage=26, pierce=.08,
		tier2={range=.5, damage=36, note="longer range, +10 damage."},
		paths={a={name="Siege Ballista", damage=64, interval=2.6, note="Huge bolts that crack ogres."},
			b={name="Repeater Ballista", interval=1.2, damage=30, note="Fires twice as fast."}},
		text="Very long range. Each bolt goes through a line of foes.", color="#E7A3C9"},
	starfall = {name="Starfall Spire", family="damage", cost=90, upgrade={70, 100}, limit=2, unlock="starfall", air=true, reveal=true,
		range=.6, interval=4.5, damage=40, splashBase=.16,
		tier2={damage=60, note="+20 damage per strike."},
		paths={a={name="Comet Spire", damage=110, splashBase=.2, note="Rare, massive strikes."},
			b={name="Meteor Shower", interval=2.6, damage=48, note="Strikes far more often."}},
		text="Slow, huge star strikes that also hit hidden Shades.", color="#B9A6F2"},
	hedge = {name="Thorn Hedge", family="utility", cost=25, upgrade={22, 35}, limit=4,
		range=.22, interval=1.35, damage=2, slowFactor=.68, slowBase=1.5, targets=1,
		tier2={range=.25, interval=1.25, damage=3, slowFactor=.56, slowBase=2.0, targets=2, note="slows up to 2 foes deeper and longer."},
		paths={a={name="Briar Wall", targets=3, slowFactor=.5, slowBase=2.4, damage=4, note="Slows 3 foes hard."},
			b={name="Rootwall", rootHit=1, damage=4, note="Every hit also roots the leading foe for 1 second."}},
		text="Slows the leading ground foe. Pair with an attacker.", color="#92DCAD"},
	guard = {name="Glass Guard", family="utility", cost=42, upgrade={34, 50}, limit=3, unlock="guard",
		range=.2, interval=2.6, damage=9, rootBase=1.3,
		tier2={range=.24, interval=2.4, damage=14, rootBase=1.7, note="holds foes longer, wider reach, +5 damage."},
		paths={a={name="Crystal Fortress", rootBase=2.6, damage=16, note="Stalls one foe for much longer."},
			b={name="Prism Guard", targets=2, damage=20, note="Stalls two foes at once."}},
		text="Stops the leading ground foe for a moment.", color="#A3DAF0"},
	sloth = {name="Sleepy Sloth", family="utility", cost=50, upgrade={40, 55}, limit=2, unlock="sloth",
		range=.2, lull=.3, sleep=1.5,
		tier2={range=.23, lull=.38, sleep=1.8, note="a wider, faster lullaby, and foes sleep longer."},
		paths={a={name="Dream Weaver", sleep=2, dream=1.25, note="Sleeping foes take 25% more damage from everything."},
			b={name="Hammock Sloth", range=.32, lullAir=true, note="A much wider lullaby that also reaches flying foes."}},
		text="Sings a lullaby: foes nearby get drowsy and slow down, then fall asleep for a moment.", color="#C9A27E"},
	bell = {name="Bell Tower", family="utility", cost=55, upgrade={40, 55}, limit=2, unlock="bell",
		range=.22, buff=.85,
		tier2={range=.26, buff=.8, note="nearby towers attack 20% faster over a wider area."},
		paths={a={name="Chime Tower", buff=.72, note="Nearby towers attack 28% faster."},
			b={name="War Bell", buff=.8, might=1.2, note="Nearby towers also hit 20% harder."}},
		text="Nearby towers on its road attack 15% faster.", color="#F3D98A"},
	fountain = {name="Fairy Fountain", family="utility", cost=70, upgrade={45, 60}, limit=2, unlock="fountain",
		range=.2, income=12, heal=3,
		tier2={income=18, heal=5, note="18 crowns a wave, faster healing."},
		paths={a={name="Golden Spring", income=30, note="30 crowns every wave."},
			b={name="Healing Spring", heal=12, range=.3, note="Heals troops fast over a wide area."}},
		text="Extra crowns every wave; heals nearby troops.", color="#9FE0E8"},
	knight = {name="Knight Hall", family="troops", cost=40, upgrade={35, 60}, limit=4,
		range=.12, knights=3, knightHp=90, knightDamage=11, block=2, respawn=10,
		tier2={knightHp=140, knightDamage=16, note="tougher knights, +5 damage."},
		paths={a={name="Paladin Hall", knightHp=220, knightDamage=18, knightHeal=8, note="Tough knights who heal each other."},
			b={name="Lancer Hall", knightHp=160, knightDamage=30, note="Knights hit far harder."}},
		text="Three Bunny Knights hold the road beside the hall and fight. Fliers pass over them.", color="#A9BDF5"},
	stables = {name="Unicorn Stables", family="troops", cost=70, upgrade={50, 70}, limit=2, unlock="stables",
		range=.04, charge=20, chargeDamage=30, chargeHits=6,
		tier2={charge=16, chargeDamage=45, chargeHits=8, note="charges every 16 seconds, hits harder."},
		paths={a={name="Winged Unicorns", charge=10, note="A charge every 10 seconds."},
			b={name="Rainbow Lancers", chargeDamage=90, chargeHits=10, pierceArmor=true, note="Rainbow unicorns pierce armor and hit twice as hard."}},
		text="A unicorn charge rides from the gate down its road every 20 seconds.", color="#C9B6F0"},
	griffin = {name="Griffin Roost", family="troops", cost=85, upgrade={60, 80}, limit=2, unlock="griffin", air=true, airFirst=true,
		range=.5, interval=1.6, damage=14,
		tier2={damage=22, note="+8 damage."},
		paths={a={name="Storm Griffins", interval=.9, damage=22, note="Riders dive almost twice as often."},
			b={name="Royal Griffins", damage=50, note="Huge dives that crush bosses."}},
		text="Flying riders dive on foes knights can't block, even the Witch.", color="#F2B98A"},
}
C.towerOrder = {"archer", "mage", "ballista", "starfall", "hedge", "guard", "sloth", "bell", "fountain", "knight", "stables", "griffin"}
local statKeys = {"range", "interval", "damage", "armorMult", "slowFactor", "slowBase", "targets", "splashBase", "rootBase", "pierce",
	"buff", "might", "income", "heal", "knights", "knightHp", "knightDamage", "block", "respawn", "knightHeal",
	"charge", "chargeDamage", "chargeHits", "pierceArmor", "chill", "rootHit", "lull", "sleep", "dream", "lullAir"}
local statDefaults = {armorMult=1, slowFactor=.68, slowBase=1.5, targets=1, splashBase=.11, rootBase=1.3}
function C.towerStats(id: string, tier: number?, path: string?)
	local def = C.towers[id]
	if not def then return nil end
	local out = {}
	for _, k in ipairs(statKeys) do out[k] = def[k] end
	local function over(t)
		if t then for _, k in ipairs(statKeys) do if t[k] ~= nil then out[k] = t[k] end end end
	end
	if (tier or 1) >= 2 then over(def.tier2) end
	if (tier or 1) >= 3 and def.paths and path then over(def.paths[path]) end
	for k, v in pairs(statDefaults) do if out[k] == nil then out[k] = v end end
	return out
end
function C.invested(id: string, tier: number?): number
	local def = C.towers[id]
	if not def then return 0 end
	local total = def.cost
	for i = 2, math.min(tier or 1, 3) do total += def.upgrade[i - 1] end
	return total
end
function C.sellRefund(id: string, tier: number?): number
	return math.floor(C.invested(id, tier) * .75)
end
-- `atk` is damage per second against knights; flying foes ignore knights, hedges and guards;
-- `unblockable` foes float past knights but can still be slowed.
-- Foes arrive in packs: each slot in a wave's mix sends `pack` of that foe, close
-- together (bosses come alone). Pack foes are weaker one by one, so waves are hordes.
C.packGap = .8 -- seconds between foes in one pack
C.enemy = {
	foot = {name="Thistle Foe", hp=22, speed=.034, bounty=2, color="#B683C5", atk=3, pack=3},
	runner = {name="Briar Runner", hp=17, speed=.07, bounty=2, color="#E9929D", atk=2, pack=3},
	armor = {name="Mirror Knight", hp=56, speed=.028, bounty=5, color="#9AAAC8", armored=true, atk=6, pack=2},
	shade = {name="Mirror Shade", hp=48, speed=.038, bounty=4, color="#A08EDB", concealed=true, atk=4, pack=2},
	witch = {name="Mirror Witch", hp=180, speed=.017, bounty=30, color="#F09EEF", unblockable=true, sleepless=true},
	echo = {name="Witch Echo", hp=65, speed=.03, bounty=15, color="#E4B3F8", unblockable=true, sleepless=true},
	moth = {name="Moth Swarm", hp=11, speed=.05, bounty=1, color="#E6D7A8", flying=true, pack=4},
	ogre = {name="Thorn Ogre", hp=260, speed=.018, bounty=26, color="#8FA36B", atk=24, smash=true},
	healer = {name="Mirror Healer", hp=60, speed=.03, bounty=12, color="#F2B5D4", atk=3, healer=true},
	-- A big wobbly gumdrop who pops into three Gumdrop Babies when defeated.
	gumdrop = {name="Gumdrop Mama", hp=64, speed=.03, bounty=3, color="#FF9EC9", atk=4, split={kind="gumbaby", n=3}},
	gumbaby = {name="Gumdrop Baby", hp=12, speed=.044, bounty=1, color="#FFC9E2", atk=1},
}
-- Pads 1-8 sit between the roads (1-4 upper, 5-8 lower); 9-16 sit on the outer side
-- (9-12 upper, 13-16 lower) at the same points along each road.
C.padPositions = {.17, .40, .63, .83}
C.padCount = #C.padPositions * 4
-- Daylight, shared by the world build (server) and the battle view (client). The castle
-- (hall) sits in afternoon sun, a touch softer than the battlefield so its pale marble
-- doesn't wash out; a battle starts in bright afternoon (field), eases toward golden
-- sunset by the final wave, and returns to the hall's light afterwards. Colours are
-- 0-255 RGB.
C.sky = {
	hall = {ClockTime = 14.6, Brightness = 2.3, ExposureCompensation = -.15, OutdoorAmbient = {136, 124, 146}, Ambient = {86, 77, 98}},
	field = {ClockTime = 14.6, Brightness = 2.6, ExposureCompensation = 0, OutdoorAmbient = {150, 138, 160}, Ambient = {96, 86, 108}},
	dusk = {ClockTime = 17.2, Brightness = 2.2, ExposureCompensation = .1, OutdoorAmbient = {164, 130, 150}, Ambient = {100, 82, 104}},
	-- Endless Night: a moonlit sky, still bright enough to read every foe.
	night = {ClockTime = 20.5, Brightness = 2.6, ExposureCompensation = .55, OutdoorAmbient = {168, 158, 214}, Ambient = {128, 120, 172}},
}

C.chapters = {
	{name="Thornwood Dusk", first=1, last=5},
	{name="Moonlake Night", first=6, last=10},
	{name="The Mirror Witch", first=11, last=15},
}
C.waves = {
	{n=7, gap=3.44, mix={"foot"}, note="A small wave on both lanes."},
	{n=8, gap=3.36, mix={"foot","runner","foot"}, note="Runners slip through gaps. Cover the other lane before starting."},
	{n=10, gap=3.2, mix={"foot","armor","foot","runner"}, note="Mirror Knights shrug off arrows. Try a Lantern Owl."},
	{n=10, gap=3.04, mix={"armor","foot","shade","runner"}, note="Shades hide until close. A Little Lantern can reveal them sooner."},
	{n=12, gap=2.72, mix={"moth","foot","moth","runner"}, note="Moth Swarms fly over knights and hedges. Archers and mages can hit them."},
	{n=11, gap=2.88, mix={"shade","armor","runner","gumdrop"}, note="Gumdrop Mamas pop into three Gumdrop Babies. Splash towers love a crowd."},
	{n=12, gap=2.72, mix={"foot","healer","armor","foot"}, note="Mirror Healers mend nearby foes. Pick them off from range."},
	{n=8, gap=4, mix={"ogre","foot","foot"}, note="Thorn Ogres smash knights. Slow and stall them first."},
	{n=14, gap=2.4, mix={"moth","runner","moth","armor","healer"}, note="Air and ground together. Balance your towers."},
	{n=13, gap=2.56, mix={"armor","ogre","shade","healer","runner"}, note="Chapter finale: two roads of heavy foes."},
	{n=26, gap=1.28, mix={"runner","runner","moth","runner","shade"}, note="Night falls: a runner rush. Knights hold the crowd that slips past slows."},
	{n=14, gap=2.4, mix={"armor","healer","ogre","gumdrop"}, note="An armored march, with healers and gumdrops behind."},
	{n=26, gap=1.28, mix={"runner","moth","runner","healer","runner"}, note="Wings above, runners below."},
	{n=22, gap=1.6, mix={"ogre","runner","armor","runner","healer","runner"}, note="The last stand before the Witch."},
	{n=24, gap=1.52, mix={"runner","armor","runner","shade","healer"}, note="Mirror Witch winds up a cast that sends an echo down the other lane."},
}
-- Endless Night: after the campaign is won, a princess can keep going. Waves 16 and up
-- repeat five kinds of night; every fifth wave brings back the Mirror Witch, and later on
-- she brings company. Foes' health also grows by endlessGrowth each wave.
C.endlessGrowth = 1.03
C.endlessCap = 999 -- the highest wave a save or leaderboard records
C.endlessNights = {
	{n=26, gap=1.2, mix={"runner","runner","moth","shade","runner"}, note="A midnight rush. Slow them before they spread out."},
	{n=18, gap=1.9, mix={"armor","healer","gumdrop","armor","ogre"}, note="A moonlit march of armor and gumdrops."},
	{n=26, gap=1.2, mix={"moth","runner","moth","healer","moth"}, note="Wings in the dark. Towers that hit fliers matter most."},
	{n=16, gap=2.2, mix={"ogre","shade","ogre","healer","armor"}, note="Heavy footsteps. Hold the ogres where your towers can reach."},
	{n=22, gap=1.6, mix={"runner","armor","gumdrop","shade","healer"}, boss=true, note="The Mirror Witch is back!"},
}
function C.waveRow(wave: number): any
	if wave <= #C.waves then return C.waves[wave] end
	return C.endlessNights[(wave - #C.waves - 1) % #C.endlessNights + 1]
end
-- How many Mirror Witches a wave brings, and whether slot `i` of a wave is one of them.
local witchSlots = {4, 6, 12, 14}
function C.witches(wave: number): number
	if wave == #C.waves then return 1 end
	if wave < #C.waves or not C.waveRow(wave).boss then return 0 end
	return math.min(#witchSlots, 1 + (wave - #C.waves) // 10)
end
function C.isWitch(wave: number, i: number): boolean
	for k = 1, C.witches(wave) do if witchSlots[k] == i then return true end end
	return false
end

-- Foes grow tougher each wave.
-- Game speeds a player can pick, and the targeting orders an attacking tower can use.
C.speeds = {1, 2, 3}
C.targetModes = {"first", "last", "strong", "close"}
C.targetNames = {first = "First", last = "Last", strong = "Strongest", close = "Closest"}
C.earlyCallBonus = 15 -- crowns for calling the next wave while foes are still on the road
C.autoBreak = 4 -- seconds between waves with auto-start on (16 otherwise)

-- Foe counts in a wave: {kind, count} pairs in first-seen order, for the wave preview.
function C.waveCounts(wave: number): {{any}}
	local row = C.waveRow(wave)
	local out, index = {}, {}
	if not row then return out end
	for i = 1, row.n do
		local kind = row.mix[(i - 1) % #row.mix + 1]
		if C.isWitch(wave, i) then kind = "witch" end
		local n = if kind == "witch" then 1 else (C.enemy[kind].pack or 1)
		if not index[kind] then table.insert(out, {kind, 0}); index[kind] = #out end
		out[index[kind]][2] += n
	end
	return out
end

function C.hpScale(wave: number): number
	return (1 + math.max(0, wave - 2) * .65) * C.endlessGrowth ^ math.max(0, wave - #C.waves)
end
function C.chapterOf(wave: number): number
	for i, ch in ipairs(C.chapters) do if wave <= ch.last then return i end end
	return #C.chapters
end
-- Lane, progress along the lane, and whether the pad is on the outer side.
-- The two inner plots nearest the castle (pads 4 and 8) sit where the roads converge
-- before the gate: towers there cover both roads with their full range.
C.dualPads = {[4] = true, [8] = true}
function C.coversBoth(pad: number): boolean
	return C.dualPads[pad] == true
end
function C.pad(pad: number): (number, number, boolean)
	local n = #C.padPositions
	local outer = pad > n * 2
	local i = if outer then pad - n * 2 else pad
	return if i <= n then 1 else 2, C.padPositions[(i - 1) % n + 1], outer
end
return C
