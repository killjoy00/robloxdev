local C=require("../src/shared/Content")
local P=require("../src/shared/Profile")
local p=P.normalize(nil)
assert(C.namespace=="PrincessPowerTDProfiles_v1")
assert(p.hero=="Briar" and p.plans==0 and p.stones==0 and p.equip.tiara=="thorn")
assert(p.equip.dress=="starlight" and p.gear.thorn.level==1)
assert(not P.action(p,"equip","frost","tiara"))
assert(not P.action(p,"look","moon","shoes"))
assert(not P.action(p,"buy","watch",""))
assert(not P.action(p,"equip",{},"tiara"))
assert(not P.action(p,"level","petal"))
p=assert(P.action(p,"look","petal","tiara"))
assert(p.equip.tiara=="thorn" and p.looks.tiara=="petal")
p=assert(P.action(p,"equip","none","tiara"))
assert(p.equip.tiara=="none")
p=assert(P.action(p,"look","none","tiara"))
assert(p.looks.tiara==nil)
p=assert(P.begin(p,"first"))
assert(p.runs==1 and P.begin(p,"first").runs==1)
local has,info
p,has,info=P.reward(p,1,3,false,"Briar")
assert(has and p.stones==3 and p.plans==1 and p.best==3 and info.stones==3 and info.plans==1 and #info.milestones==0)
p,has,info=P.reward(p,1,6,true,"Briar")
assert(not has and info==nil and p.stones==3 and p.best==3)
p=assert(P.action(p,"level","thorn",nil,"op1"))
assert(p.gear.thorn.level==2 and p.stones==0)
local same=assert(P.action(p,"level","thorn",nil,"op1"))
assert(same.gear.thorn.level==2 and same.stones==0)
p=assert(P.begin(p,"second"))
local wrong,applied,wrongInfo=P.reward(p,1,6,true,"Briar")
assert(not applied and wrongInfo==nil and wrong.plans==1)
p,has,info=P.reward(p,2,#C.waves,true,"Briar")
assert(has and p.plans==10 and p.stones==17 and p.best==#C.waves)
assert(info.stones==17 and info.plans==9 and table.find(info.milestones,"First Clear") and table.find(info.milestones,"Untouched Gate"))
assert(not P.action(p,"level","thorn"))
p=assert(P.action(p,"level","thorn","reach"))
assert(p.gear.thorn.level==3 and p.gear.thorn.style=="reach" and p.stones==12)
p=assert(P.action(p,"style","thorn","focus"))
assert(p.stones==12 and p.gear.thorn.style=="focus")
p=assert(P.action(p,"buy","frost"))
assert(p.plans==8 and p.gear.frost.level==1 and p.gear.frost.style==nil)
p=assert(P.action(p,"buy","watch"))
assert(p.nodes.watch and p.gear.frost.level==1 and p.gear.thorn.style=="focus")
p=assert(P.action(p,"equip","frost","tiara"))
assert(p.equip.tiara=="frost" and p.gear.frost.level==1)
p=assert(P.begin(p,"third"))
p,has,info=P.reward(p,3,#C.waves,true,"Lumi")
assert(has and p.plans==14 and p.rewards.both and p.rewards.Briar and p.rewards.Lumi)
assert(info.stones==17 and info.plans==8 and table.find(info.milestones,"Both Crowns"))
p=assert(P.begin(p,"fourth"))
p,has,info=P.reward(p,4,#C.waves,true,"Lumi")
assert(has and p.plans==20 and info.stones==17 and info.plans==6 and #info.milestones==0)
local view=P.view(p)
assert(view.runs==nil and view.settled==nil and view.startToken==nil and view.lastEdit==nil)
local saved=P.normalize(p)
assert(saved.equip.tiara=="frost" and saved.nodes.watch and saved.gear.thorn.style=="focus")
local bad=P.normalize({hero={}, nodes={bastion=true}, equip={tiara="frost"}, gear={thorn={level=0/0}},plans=math.huge})
assert(bad.hero=="Briar" and not bad.nodes.bastion and bad.equip.tiara=="thorn" and bad.gear.thorn.level==1 and bad.plans==0)
-- Gown colour palettes are appearance only and survive normalization.
local tinted=assert(P.action(nil,"tint","midnight"))
assert(tinted.tint=="midnight" and P.normalize(tinted).tint=="midnight" and P.view(tinted).tint=="midnight")
assert(tinted.equip.dress==C.defaults.dress)
local cleared=assert(P.action(tinted,"tint","none"))
assert(cleared.tint==nil)
assert(select(2,P.action(nil,"tint","plaid"))~=nil and P.normalize({tint="plaid"}).tint==nil and P.normalize({tint=3}).tint==nil)
-- Tower loadouts: starters by default, unlocks join while there is room, at most 5.
local fresh=P.normalize(nil)
assert(table.concat(fresh.loadout,",")=="archer,mage,hedge,knight")
local l=assert(P.action(nil,"loadout","knight","remove"))
assert(#l.loadout==3 and not table.find(l.loadout,"knight"))
assert(select(2,P.action(l,"loadout","bell","add"))~=nil)
l=assert(P.action(l,"loadout","knight","add"))
assert(l.loadout[4]=="knight")
l.plans=20
l=assert(P.action(l,"buy","stables"))
assert(table.find(l.loadout,"stables") and #l.loadout==5)
l=assert(P.action(l,"buy","ballista"))
assert(not table.find(l.loadout,"ballista") and #l.loadout==5)
assert(select(2,P.action(l,"loadout","ballista","add"))~=nil)
l=assert(P.action(l,"loadout","hedge","remove"))
l=assert(P.action(l,"loadout","ballista","add"))
assert(#l.loadout==5 and P.normalize(l).loadout[5]=="ballista")
assert(#P.normalize({loadout={"bell","archer","archer","nope"}}).loadout==1)
assert(select(2,P.action(P.normalize({loadout={"archer"}}),"loadout","archer","remove"))~=nil)
-- Victory poses unlock with the best run and survive normalization.
local fresh=P.normalize(nil)
assert(fresh.pose=="curtsy")
assert(not P.action(fresh,"pose","star"))
assert(not P.action(fresh,"pose","dab"))
local cheer=assert(P.action(fresh,"pose","cheer"))
assert(cheer.pose=="cheer" and P.normalize(cheer).pose=="cheer")
assert(P.normalize({best=#C.waves,pose="kiss"}).pose=="kiss")
assert(P.normalize({best=4,pose="star"}).pose=="curtsy")
for _,id in ipairs(C.poseOrder) do assert(C.poses[id] and C.poses[id].best<=#C.waves) end
-- Hairstyles and hair colours: appearance only, styles unlock with the best run.
assert(fresh.hair=="own" and fresh.hairColor=="chestnut")
local bun=assert(P.action(fresh,"hair","bun"))
assert(bun.hair=="bun" and P.normalize(bun).hair=="bun" and P.view(bun).hair=="bun")
assert(not P.action(fresh,"hair","braid") and not P.action(fresh,"hair","mohawk"))
assert(P.normalize({best=#C.waves,hair="braid"}).hair=="braid" and P.normalize({best=2,hair="twintails"}).hair=="own")
local pink=assert(P.action(bun,"hairColor","candy"))
assert(pink.hairColor=="candy" and pink.hair=="bun" and P.normalize(pink).hairColor=="candy")
assert(not P.action(fresh,"hairColor","plaid") and P.normalize({hairColor="plaid"}).hairColor=="chestnut")
for _,id in ipairs(C.hairOrder) do assert(C.hairstyles[id] and C.hairstyles[id].best<=#C.waves) end
for _,id in ipairs(C.hairColorOrder) do assert(C.hairColors[id]) end
-- Daily rewards: once per UTC day, a streak on back-to-back days, day 1 again after a gap.
local d0=P.normalize(nil)
assert(d0.daily.day==0 and d0.daily.streak==0)
local d1,_,r1=P.claimDaily(d0,20000)
assert(d1 and r1.streak==1 and r1.stones==C.daily[1].stones and d1.stones==d0.stones+C.daily[1].stones)
assert(P.claimDaily(d1,20000)==nil and P.claimDaily(d1,19999)==nil)
local d=d1
for day=20001,20007 do
	local r
	d,_,r=P.claimDaily(d,day)
	assert(r.streak==day-19999 and r.stones==C.daily[math.min(r.streak,#C.daily)].stones)
end
assert(d.daily.streak==8 and d.plans>=1 and P.normalize(d).daily.streak==8 and P.view(d).daily.day==20007)
local _,_,top=P.claimDaily(d,20008)
assert(top.stones==C.daily[#C.daily].stones and top.plans==C.daily[#C.daily].plans)
local gap,_,rg=P.claimDaily(d,20010)
assert(rg.streak==1 and gap.daily.streak==1 and gap.daily.day==20010)
assert(P.normalize({daily={day="x",streak=-3}}).daily.day==0 and P.normalize({daily={day="x",streak=-3}}).daily.streak==0)
for _,key in ipairs(C.badgeOrder) do assert(C.badges[key] and type(C.badges[key].id)=="number") end
-- Pets: Hoppy from the start; best-run pets follow the best run; streak pets join on the
-- streak day and stay; level 2 costs Stitchstones; only owned pets can follow her.
local pz=P.normalize(nil)
assert(pz.pet=="bunny" and pz.pets.bunny==1 and not pz.pets.puppy and not pz.pets.sloth)
assert(select(2,P.action(pz,"pet","puppy"))~=nil and select(2,P.action(pz,"pet","unicorn"))~=nil)
local p3=P.normalize({best=3})
assert(p3.pets.puppy==1 and not p3.pets.kitten and assert(P.action(p3,"pet","puppy")).pet=="puppy")
assert(P.normalize({best=#C.waves}).pets.dragon==1 and P.normalize({best=14,pet="dragon"}).pet=="bunny")
local s1=P.normalize({daily={day=500,streak=2}})
local s2,_,rs=P.claimDaily(s1,501)
assert(rs.streak==3 and rs.pet=="sloth" and s2.pets.sloth==1 and not s2.pets.fox)
local s3=P.claimDaily(s2,505) -- the streak breaks; Snooze stays
assert(s3.daily.streak==1 and s3.pets.sloth==1 and P.normalize(s3).pets.sloth==1 and assert(P.action(s3,"pet","sloth")).pet=="sloth")
local _,_,again=P.claimDaily(P.normalize({daily={day=600,streak=6},pets={sloth=1}}),601)
assert(again.pet=="fox")
local rich=P.normalize({stones=10})
local lv=assert(P.action(rich,"petLevel","bunny"))
assert(lv.pets.bunny==2 and lv.stones==10-C.petLevelCost and P.normalize(lv).pets.bunny==2)
assert(select(2,P.action(lv,"petLevel","bunny"))~=nil and select(2,P.action(P.normalize(nil),"petLevel","bunny"))~=nil)
assert(select(2,P.action(rich,"petLevel","puppy"))~=nil)
assert(P.normalize({pets={sloth="x",bunny=9}}).pets.bunny==2 and not P.normalize({pets={sloth="x"}}).pets.sloth)
for _,id in ipairs(C.petOrder) do assert(C.pets[id] and C.petUnlock(id)~="") end
-- Crowns beyond the first two unlock with the best run.
do
	local fresh=P.normalize(nil)
	assert(not P.action(fresh,"hero","Sol") and P.normalize({hero="Star"}).hero=="Briar")
	local vet=P.normalize({best=#C.waves})
	for _,id in ipairs(C.heroOrder) do
		local worn=assert(P.action(vet,"hero",id))
		assert(worn.hero==id and P.normalize(worn).hero==id)
	end
	assert(P.normalize({best=3,hero="Sol"}).hero=="Sol" and P.normalize({best=2,hero="Sol"}).hero=="Briar")
end
-- Endless Night: pays once per run, only after that run's campaign reward; looks unlock by wave.
do
	local e=P.normalize({best=#C.waves,runs=4,settled=3})
	local same,paid=P.rewardEndless(e,4,21)
	assert(not paid and same.endless==0,"the campaign reward settles first")
	e=P.reward(e,4,#C.waves,false,"Briar")
	local stones,plans=e.stones,e.plans
	local info
	e,paid,info=P.rewardEndless(e,4,21)
	assert(paid and e.endless==21 and e.best==#C.waves and info.stones==7 and info.plans==2 and info.record)
	assert(e.stones==stones+7 and e.plans==plans+2 and #info.milestones==1)
	assert(select(2,P.rewardEndless(e,4,30))==false and P.score(e)==21 and P.score(P.normalize({best=9}))==9)
	assert(P.owns(e,"nightstar") and not P.owns(e,"nightfall") and assert(P.action(e,"look","nightstar","tiara")).looks.tiara=="nightstar")
	assert(not P.action(e,"look","nightfall","dress") and P.normalize({looks={dress="aurora"}}).looks.dress==nil)
	e=P.begin(e,"again")
	e=P.reward(e,5,#C.waves,false,"Briar")
	e,paid,info=P.rewardEndless(e,5,#C.waves)
	assert(paid and info.stones==0 and not info.record and e.endless==21)
	assert(P.normalize({endless=1e9}).endless==C.endlessCap and P.normalize({endless=0/0}).endless==0 and P.normalize({endless=9}).endless==0)
	assert(P.view(e).endlessSettled==nil and P.view(e).endless==21)
end
-- Royal Boutique: looks only, seen only while the pass is held; never equipped for power.
do
	local passIds={}
	for key,pass in pairs(C.passes) do
		assert(table.find(C.passOrder,key) and pass.price>0 and pass.id>=0)
		-- Two items must never share one pass: buying one would unlock both.
		assert(pass.id==0 or not passIds[pass.id],"duplicate pass id: "..key)
		passIds[pass.id]=key
		if pass.gear then assert(C.gear[pass.gear].pass==key and C.gear[pass.gear].power==false) end
		for _,id in ipairs(pass.outfits or {}) do assert(C.petOutfits[id].pass==key) end
	end
	assert(not P.owns(P.normalize({best=#C.waves}),"swan") and not P.action(nil,"equip","swan","dress"))
	assert(P.normalize({equip={dress="swan"}}).equip.dress==C.defaults.dress)
	local w=assert(P.action(nil,"look","swan","dress"))
	assert(P.worn(w,{swan=true}).looks.dress=="swan" and P.worn(w,{}).looks.dress==nil and P.worn(w,nil).equip.dress=="starlight")
	assert(P.worn(P.normalize(nil),{},"blossom").looks.dress=="blossom" and P.worn(P.normalize(nil),{},"crown").petOutfit=="crown")
	local o=assert(P.action(nil,"petOutfit","wings"))
	assert(P.worn(o,{petoutfits=true}).petOutfit=="wings" and P.worn(o,{}).petOutfit=="none")
	assert(P.worn(assert(P.action(nil,"petOutfit","bow")),{}).petOutfit=="bow" and not P.action(nil,"petOutfit","tuxedo"))
	assert(P.normalize({petOutfit=7}).petOutfit=="none")
end
-- First visit: new players only, starter pieces only, one battle however often she taps.
do
	local F=require("../src/shared/FirstVisit")
	local new=P.normalize(nil)
	assert(P.isNew(new) and not P.isNew(nil) and not P.isNew(P.normalize({runs=1})) and P.isNew(P.normalize({runs=-4})))
	assert(#C.firstLookOrder==3)
	for _,id in ipairs(C.firstLookOrder) do
		local look=C.firstLooks[id]
		for _,slot in ipairs(C.slots) do
			local item=C.gear[look.looks[slot]]
			assert(item and item.slot==slot and P.owns(new,look.looks[slot]),id.." uses a piece a new player doesn't own")
			assert(not item.pass and not item.unlock and not item.endless)
		end
		assert(C.palettes[look.tint])
		local p=assert(P.begin(nil,"tap",id))
		assert(p.runs==1 and p.tint==look.tint and not P.isNew(p))
		for _,slot in ipairs(C.slots) do
			-- Seen wearing the look; still fighting with the starter powers.
			assert(P.worn(p,{}).looks[slot]==look.looks[slot] and p.equip[slot]==new.equip[slot])
		end
		assert(p.hero==new.hero and p.stones==0 and p.plans==0 and p.hair=="own" and table.concat(p.loadout,",")==table.concat(new.loadout,","))
		-- The save retried, or the same tap sent twice: still one battle, same look.
		local again=assert(P.begin(p,"tap",C.firstLookOrder[1]))
		assert(again.runs==1 and again.tint==look.tint and again.looks.dress==look.looks.dress)
	end
	-- Returning players: a first look never touches their outfit.
	local vet=assert(P.action(P.normalize({runs=7,settled=7,best=9,tint="pearl"}),"look","moon","dress"))
	local next=assert(P.begin(vet,"later","rose"))
	assert(next.runs==8 and next.tint=="pearl" and next.looks.dress=="moon" and next.looks.tiara==nil)
	-- Unknown or missing looks just start the battle in what she has on.
	for _,bad in ipairs({"swan","",7,{},false}) do
		local p=assert(P.begin(nil,"tap",bad))
		assert(p.runs==1 and next~=nil and p.looks.dress==nil and p.tint==nil)
	end
	assert(P.begin(nil,"","rose")==nil)
	-- Two quick taps: the first marks her busy while it saves, so the second is refused.
	local e={p=new}
	assert(F.canBegin(e))
	e.busy=true
	assert(not F.canBegin(e))
	e.busy=false; e.p=P.begin(new,"tap","rose"); e.match={}
	assert(not F.canBegin(e) and not F.canBegin({p=new,saving=true}) and not F.canBegin({}))
	-- The daily card waits for the first battle, then shows once; returning players see it at once.
	local today={day=20000,streak=1}
	assert(not F.showDaily({first=true,daily=today},nil) and F.showDaily({first=false,daily=today},nil))
	assert(not F.showDaily({first=false,daily=today},20000) and not F.showDaily({first=false},nil))
	-- The held reward itself is still paid on the day she joined.
	local paid=assert(P.claimDaily(new,20000))
	assert(P.isNew(paid) and paid.stones==C.daily[1].stones and P.begin(paid,"tap","rose").stones==paid.stones)
end
-- Join source: plain short tags only, one event per session.
do
	local J=require("../src/shared/JoinSource")
	assert(J.parse(nil)==nil and J.parse("")==nil and J.parse("   ")==nil and J.parse(7)==nil and J.parse({})==nil)
	assert(J.parse("yt_trailer")=="yt_trailer" and J.parse(" YT_Trailer ")=="yt_trailer" and J.parse("invite_lobby")=="invite_lobby")
	assert(J.parse("src=short1&v=2")=="short1" and J.parse("v=2&src=discord")=="discord" and J.parse('{"src": "TikTok","room":2}')=="tiktok")
	for _,odd in ipairs({'{"room":2}',"a=1","has space","src=","<b>x</b>",string.rep("a",33),string.rep("a",201),"123456789","user_4025551234",'{"src":"id-1234567"}',"caf\u{e9}"}) do
		assert(J.parse(odd)=="other",odd)
	end
	assert(J.parse("short-2026")=="short-2026" and J.parse(string.rep("a",32))==string.rep("a",32))
	local sent,rests,reads={},0,0
	local function log(tag) table.insert(sent,tag) end
	local function rest() rests+=1 end
	-- Late launch data is still found, logged once, and then nothing more is read.
	assert(J.track(function() reads+=1; return if reads>=4 then "yt_trailer" else "" end,log,rest)=="yt_trailer")
	assert(#sent==1 and sent[1]=="yt_trailer" and reads==4 and rests==3)
	-- No launch data: gives up quietly. She left: stops at once.
	reads,rests=0,0
	assert(J.track(function() reads+=1; return nil end,log,rest)==nil and #sent==1 and reads==J.Tries)
	reads=0
	assert(J.track(function() reads+=1; return false end,log,rest)==nil and #sent==1 and reads==1)
end
-- Invite reward: a new friend's first wave gives both a circlet, once each.
do
	local R=require("../src/server/Referral")
	-- Only a real user ID that isn't her own counts as an invite.
	assert(R.inviter({ReferredByPlayerId=42},7)==42)
	for _,bad in ipairs({0,-1,7,1.5,0/0,math.huge,2^53,"42",true,{}}) do assert(R.inviter({ReferredByPlayerId=bad},7)==nil) end
	assert(R.inviter(nil,7)==nil and R.inviter({},7)==nil and R.inviter("x",7)==nil and R.inviter({LaunchData="42"},7)==nil)
	-- New: no wave ever cleared. Leaving before the first one keeps the invite open.
	local new=P.normalize(nil)
	assert(R.newcomer(new) and R.newcomer(P.claimDaily(new,20000)) and R.newcomer(P.begin(new,"a","rose")))
	local zero=P.reward(P.begin(new,"a"),1,0,false,"Briar")
	assert(zero.settled==1 and R.newcomer(zero))
	local one=P.reward(P.begin(new,"a"),1,1,false,"Briar")
	assert(one.best==1 and not R.newcomer(one) and not R.newcomer(P.normalize({best=9})) and not R.newcomer(P.normalize({circlet=2})))
	assert(not R.newcomer(nil)) -- her save didn't load
	-- Paid at the first wave cleared while she was there, and only once.
	local e={invitedBy=42,newcomer=true}
	assert(R.claim(e,0)==nil and R.claim(e,nil)==nil and e.invitedBy==42)
	assert(R.claim(e,1)==42 and R.claim(e,1)==nil and R.claim(e,2)==nil)
	assert(R.claim({invitedBy=42,newcomer=false},3)==nil and R.claim({newcomer=true},3)==nil and R.claim({invitedBy=42},3)==nil)
	-- Late join data is still found; leaving stops the search.
	local reads,rests=0,0
	local function rest() rests+=1 end
	assert(R.find(function() reads+=1; return if reads>=3 then {ReferredByPlayerId=42} else {} end,7,rest)==42 and reads==3 and rests==2)
	reads=0
	assert(R.find(function() reads+=1; return nil end,7,rest)==nil and reads==R.Tries)
	reads=0
	assert(R.find(function() reads+=1; return false end,7,rest)==nil and reads==1)
	-- Locked until earned, never sold, and never a power.
	local def=C.gear.forgetmenot
	assert(def.invite and not def.power and not def.pass and not def.endless and not def.unlock)
	for _,pass in pairs(C.passes) do assert(pass.gear~="forgetmenot") end
	local rich=P.normalize({best=15,endless=60,plans=999,stones=999,runs=20,settled=20})
	assert(not P.owns(rich,"forgetmenot") and not P.action(rich,"look","forgetmenot","tiara") and not P.action(rich,"equip","forgetmenot","tiara") and not P.action(rich,"seen","circlet"))
	assert(P.normalize({looks={tiara="forgetmenot"},equip={tiara="forgetmenot"}}).looks.tiara==nil and P.normalize({equip={tiara="forgetmenot"}}).equip.tiara=="thorn")
	for _,bad in ipairs({-1,0/0,"1",true,{}}) do assert(P.normalize({circlet=bad}).circlet==0) end
	-- Given once; everything else in the save stays as it was.
	local given,_,meta=P.giveCirclet(rich)
	assert(given.circlet==1 and meta and given.plans==999 and given.stones==999 and given.runs==20 and given.best==15)
	local again,_,twice=P.giveCirclet(given)
	assert(again==nil and twice.alreadySettled and twice.profile.circlet==1)
	-- Someone with no save (or an erased one) isn't given a new save.
	local none,_,gone=P.giveCirclet(P.normalize(nil),true)
	assert(none==nil and gone.missing and not gone.alreadySettled)
	-- The card shows until she closes it or puts the circlet on.
	assert(P.view(given).circlet==1 and assert(P.action(given,"seen","circlet")).circlet==2)
	local worn=assert(P.action(given,"look","forgetmenot","tiara"))
	assert(worn.circlet==2 and worn.looks.tiara=="forgetmenot" and worn.equip.tiara=="thorn")
	assert(P.normalize(P.normalize(worn)).looks.tiara=="forgetmenot" and select(3,P.giveCirclet(worn)).alreadySettled)
	-- It outlasts later battles, daily rewards and shows.
	local later=P.claimDaily(P.reward(P.begin(worn,"b"),21,4,false,"Briar"),20001)
	assert(later.circlet==2 and later.looks.tiara=="forgetmenot" and P.finishShow(later,20001,true).circlet==2)
end
print("PASS PTD wardrobe: ownership, cosmetics, slots, save normalization, capped levels, free specialization, independent tree, reward replay and sequencing, gown palettes, tower loadouts, victory poses, hairstyles and hair colours, daily rewards and streaks, pets, crown unlocks, first visit looks and duplicate taps, join-source tags, invite reward")
