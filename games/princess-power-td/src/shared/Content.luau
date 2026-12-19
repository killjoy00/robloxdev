--!strict
-- Shared catalog. Client text and server effects use the same stable IDs.
local C = {}
C.namespace = "PrincessPowerTDProfiles_v1"
C.slots = {"tiara", "dress", "shoes", "charm"}
C.heroes = {
	Briar = {name = "Briar", detail = "Hold a lane. Your tiara lasts 1 second longer, and towers near your post attack 12% faster.", cast = 1, move = 7, aura = .89, color = "#A24E72"},
	Lumi = {name = "Lumi", detail = "Answer both lanes. Your tiara recharges 3 seconds faster, and you can change posts sooner.", cast = 0, move = 4, aura = 1, color = "#7465C7"},
}
C.heroOrder = {"Briar", "Lumi"}
C.gear = {
	thorn = {name="Thorn Tiara", slot="tiara", power=true, text="Roots foes near your post for 3 seconds.", next="Level 2: root lasts 0.6 seconds longer.", third="Wider cast: reach more of the lane. Quick cast: recharge 5 seconds faster.", color="#BEE890"},
	frost = {name="Frost Tiara", slot="tiara", power=true, text="Slows foes near your post for 5 seconds.", next="Level 2: frost lasts 1 second longer.", third="Wider cast: reach more of the lane. Quick cast: recharge 5 seconds faster.", color="#91E6FF", unlock="frost"},
	starlight = {name="Starlight Gown", slot="dress", power=true, text="Nearby Lantern Mages splash a wider area.", next="Level 2: extend the splash bonus.", third="Reach: larger aura. Focus: greater splash.", color="#5967BB"},
	roseguard = {name="Roseguard Dress", slot="dress", power=true, text="Hedges and Guards near your post stall longer.", next="Level 2: stalling lasts longer.", third="Reach: larger aura. Focus: longer stall.", color="#B3537F", unlock="roseguard"},
	wanderweave = {name="Wanderweave Dress", slot="dress", power=true, text="Leave a lingering stall aura at the post you just left.", next="Level 2: add 2 seconds to the lingering aura.", third="Reach: larger aura. Focus: longer stall.", color="#7558A3", unlock="wanderweave"},
	glass = {name="Glass Slippers", slot="shoes", power=true, text="Cut 2 seconds off post movement.", next="Level 2: cut an extra second.", third="Reach: quicker moves. Focus: casting clears move cooldown.", color="#9EE6EE"},
	boots = {name="Briar Boots", slot="shoes", power=true, text="After 3 seconds at one post, the tower there attacks 20% faster.", next="Level 2: nearby tower attacks faster still.", third="Reach: affects adjacent post. Focus: settle sooner.", color="#783D60"},
	lantern = {name="Little Lantern", slot="charm", power=true, text="Reveal disguised foes near your post.", next="Level 2: reveal over a longer stretch.", third="Reach: reveals farther. Focus: revealed foes take extra damage.", color="#FFD47B"},
	mirror = {name="Pocket Mirror", slot="charm", power=true, text="Earn 10 extra crowns each wave the gate goes untouched.", next="Level 2: earn 5 more crowns.", third="Reach: one breach still qualifies. Focus: more crowns.", color="#F1ABDE"},
	petal = {name="Petal Circlet", slot="tiara", power=false, text="A circlet of petals. No power when worn as gear.", color="#FFADD5"},
	moon = {name="Moonlit Dress", slot="dress", power=false, text="Moonlit silk. No power when worn as gear.", color="#AD95DF"},
	ribbon = {name="Ribbon Shoes", slot="shoes", power=false, text="Dancing ribbons. No power when worn as gear.", color="#F9A3B4"},
	brooch = {name="Pearl Brooch", slot="charm", power=false, text="A bright pearl. No power when worn as gear.", color="#F5F2E4"},
}
C.gearOrder = {"thorn", "frost", "petal", "starlight", "roseguard", "wanderweave", "moon", "glass", "boots", "ribbon", "lantern", "mirror", "brooch"}
C.defaults = {tiara="thorn", dress="starlight", shoes="glass", charm="lantern"}
C.tree = {
	frost = {name="Frost Forge", branch="Crowncraft", cost=2, text="Unlocks the Frost Tiara recipe."},
	watch = {name="Mirror Watch", branch="Crowncraft", cost=2, need="frost", text="Your scouts give 4 more seconds to react before the Witch copies. Works with any outfit."},
	roseguard = {name="Roseguard Pattern", branch="Royal Tailoring", cost=2, text="Unlocks a stationary dress that extends stalls near your post."},
	wanderweave = {name="Wanderweave", branch="Royal Tailoring", cost=2, need="roseguard", text="Unlocks a new dress that lets a stall aura linger after leaving a post."},
	guard = {name="Glassworks", branch="Castlecraft", cost=2, text="Unlocks Glass Guard, which stalls a single strong enemy."},
	bastion = {name="Gate Bastion", branch="Castlecraft", cost=2, need="guard", text="Adds 3 gate hearts in every run, with any tower lineup."},
}
C.nodeOrder = {"frost", "watch", "roseguard", "wanderweave", "guard", "bastion"}
C.towers = {
	archer = {name="Rose Archer", cost=34, upgradeCost=28, range=.28, interval=1, damage=8, armorMult=.48,
		tier2={range=.30, interval=.88, damage=12, armorMult=.62, note="T2: faster shots, +4 damage, pierces more armor."},
		text="Steady shots. Armor cuts their damage.", color="#F79EBF"},
	hedge = {name="Thorn Hedge", cost=25, upgradeCost=22, range=.22, interval=1.35, damage=2, slowFactor=.68, slowBase=1.5, targets=1,
		tier2={range=.25, interval=1.25, damage=3, slowFactor=.56, slowBase=2.0, targets=2, note="T2: slows up to 2 foes deeper and longer."},
		text="Slows the leading foe. Pair with an attacker.", color="#92DCAD"},
	mage = {name="Lantern Mage", cost=48, upgradeCost=38, range=.26, interval=2.05, damage=10, splashBase=.11,
		tier2={range=.28, interval=1.95, damage=15, splashBase=.14, note="T2: stronger +5 splash damage over a wider radius."},
		text="Splash damages clustered enemies and pierces armor.", color="#F2C077"},
	guard = {name="Glass Guard", cost=42, upgradeCost=34, range=.2, interval=2.6, damage=9, rootBase=1.3,
		tier2={range=.24, interval=2.4, damage=14, rootBase=1.7, note="T2: longer stall, wider reach, +5 damage."},
		text="Briefly stalls one leading foe. Pressure the other lane while it holds.", color="#A3DAF0", unlock="guard"},
}
C.towerOrder = {"archer", "hedge", "mage", "guard"}
function C.towerStats(id: string, tier: number?)
	local def = C.towers[id]
	if not def then return nil end
	local t2 = if (tier or 1) >= 2 then def.tier2 else nil
	return {
		range = if t2 then t2.range else def.range,
		interval = if t2 then t2.interval else def.interval,
		damage = if t2 then t2.damage else def.damage,
		armorMult = if t2 and t2.armorMult then t2.armorMult else (def.armorMult or 1),
		slowFactor = if t2 and t2.slowFactor then t2.slowFactor else (def.slowFactor or .68),
		slowBase = if t2 and t2.slowBase then t2.slowBase else (def.slowBase or 1.5),
		targets = if t2 and t2.targets then t2.targets else (def.targets or 1),
		splashBase = if t2 and t2.splashBase then t2.splashBase else (def.splashBase or .11),
		rootBase = if t2 and t2.rootBase then t2.rootBase else (def.rootBase or 1.3),
	}
end
function C.sellRefund(id: string, tier: number?): number
	local def = C.towers[id]
	if not def then return 0 end
	local invested = def.cost + (if (tier or 1) >= 2 then def.upgradeCost else 0)
	return math.floor(invested * .75)
end
C.enemy = {
	foot = {name="Thistle Foe", hp=24, speed=.034, bounty=5, color="#B683C5"},
	runner = {name="Briar Runner", hp=19, speed=.052, bounty=5, color="#E9929D"},
	armor = {name="Mirror Knight", hp=48, speed=.028, bounty=9, color="#9AAAC8", armored=true},
	shade = {name="Mirror Shade", hp=44, speed=.038, bounty=8, color="#A08EDB", concealed=true},
	witch = {name="Mirror Witch", hp=180, speed=.017, bounty=30, color="#F09EEF"},
	echo = {name="Witch Echo", hp=65, speed=.03, bounty=15, color="#E4B3F8"},
}
C.padPositions = {.17, .40, .63, .83}
C.padCount = #C.padPositions * 2
C.waves = {
	{n=7, gap=4.3, mix={"foot"}, note="A small wave on both lanes."},
	{n=8, gap=4.2, mix={"foot","runner","foot"}, note="Runners slip through gaps. Cover the other lane before starting."},
	{n=10, gap=4.0, mix={"foot","armor","foot","runner"}, note="Mirror Knights shrug off arrows. Try a Lantern Mage."},
	{n=10, gap=3.8, mix={"armor","foot","shade","runner"}, note="Shades hide until close. A Little Lantern can reveal them sooner."},
	{n=11, gap=3.6, mix={"shade","armor","runner","foot"}, note="Fast clusters arrive together. Place a Mage near a Hedge."},
	{n=12, gap=3.4, mix={"armor","runner","shade","foot","runner"}, note="Mirror Witch winds up a cast that sends an echo down the other lane."},
}
function C.pad(pad: number): (number, number)
	return if pad <= #C.padPositions then 1 else 2, C.padPositions[(pad-1) % #C.padPositions + 1]
end
return C
