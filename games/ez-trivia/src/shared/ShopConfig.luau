-- IDs verified off-sale by provisioning run 47432457710. Existing Style Pack is independent.
local S={}
S.Passes={
    {key="neonTrails",id=2107891386,name="Neon Trails",price=29,description="Electric Mint and Pink Pulse trails"},
    {key="celebrations",id=2107939368,name="Celebration Effects",price=49,description="Star Shower and Candy Burst victories"},
    {key="pets",id=2107459479,name="Animated Pet Pack",price=79,description="Pixel Pup and Orbit Bot companions"},
    {key="vip",id=2107765444,name="VIP Contestant Pack",price=149,description="Two outfits, VIP title and golden entrance"},
}
S.Product={id=3740193818,name="Confetti Celebration",price=19} -- verified off-sale in run 47439201024 attempt 2
S.Badges={first=2850717790431586,perfect=2728831870847209,team=3182158351785542,stars=3343281350532911,arcade=2086476594038696} -- verified free native badges, run 47439201024 job 145740918213
S.Keys={}
for _,p in ipairs(S.Passes) do S.Keys[p.key]=p end
function S.attribute(key) return "TriviaOwned_"..key end
function S.badgeEligible(old)
    local c=type(old.club)=="table" and old.club or {}
    local t=type(old.trophies)=="table" and old.trophies or {}
    local u=type(c.unlocks)=="table" and c.unlocks or {}
    local modes=type(c.modes)=="table" and c.modes or {}
    local stars=c.stars or {}
    local first=(tonumber(old.games) or 0)>0 or (tonumber(c.matches) or 0)>0 or (type(modes.rapid)=="table" and (tonumber(modes.rapid.matches) or 0)>0) or (type(modes.survival)=="table" and (tonumber(modes.survival.matches) or 0)>0)
    return {first=first or t.first==true,perfect=t.perfect==true or u.crownPodium==true,team=(tonumber(c.teamWins) or 0)>0,stars=stars.studio==true and stars.spotlight==true and stars.podium==true and stars.seats==true and stars.host==true,arcade=u.arcadeHalo==true and u.flagMedal==true}
end
return S
