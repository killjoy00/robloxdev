-- Permanent, non-random cosmetic collection. No currencies, rolls or purchases.
local P={}
P.Stars={"studio","spotlight","podium","seats","host"}
P.Secrets={backstage="backstagePass",vault="vaultHalo"}
P.Arcades={lightning={total=5,unlock="arcadeHalo"},flags={total=3,unlock="flagMedal"}}
P.Items={
    {id="practiceBuzzer",name="Practice Chime",field="buzzer",description="Get all three answers right in a lobby warm-up."},
    {id="starTrail",name="Starlight Trail",field="trail",description="Find all five hidden lobby stars."},
    {id="quizBot",name="Pocket Quizzy",field="pet",description="Complete three public matches."},
    {id="victoryArch",name="Champion Arch",field="entrance",description="Win a Team Showdown."},
    {id="teamBuzzer",name="Team Signal",field="buzzer",description="Win three Team Showdowns."},
    {id="cometTrail",name="Comet Trail",field="trail",description="Complete ten public matches."},
    {id="crownPodium",name="Golden Podium",field="victory",description="Finish a public match with a perfect ten."},
    {id="starPet",name="Star Sprite",field="pet",description="Win five Team Showdowns."},
    {id="spotlightEntry",name="Spotlight Entrance",field="entrance",description="Complete fifteen public matches."},
    {id="backstagePass",name="Backstage Pass",field="accessory",description="Find Quizzy’s hidden backstage room."},
    {id="vaultHalo",name="Vault Halo",field="accessory",description="Find all five stars and discover the secret vault."},
    {id="arcadeHalo",name="Arcade Halo",field="accessory",description="Perfect five-question Lightning Quiz."},
    {id="flagMedal",name="Flag Quest Medal",field="accessory",description="Perfect three-question Flag Quest."},
}
function P.profile(old)
    old.club=type(old.club)=="table" and old.club or {}
    local c=old.club
    c.unlocks=type(c.unlocks)=="table" and c.unlocks or {}
    c.stars=type(c.stars)=="table" and c.stars or {}
    c.secrets=type(c.secrets)=="table" and c.secrets or {}
    c.teamWins=math.max(0,math.floor(tonumber(c.teamWins) or 0))
    c.teamMatches=math.max(0,math.floor(tonumber(c.teamMatches) or 0))
    return c
end
function P.discover(old,id)
    local c=P.profile(old)
    if not table.find(P.Stars,id) then return false end
    c.stars[id]=true
    for _,star in ipairs(P.Stars) do if not c.stars[star] then return true end end
    c.unlocks.starTrail=true;return true
end
function P.practice(old,correct,attempts)
    local c=P.profile(old)
    if correct==3 and attempts==3 then c.unlocks.practiceBuzzer=true;return true end
    return false
end
function P.secret(old,id)
    local c=P.profile(old);local unlock=P.Secrets[id]
    if not unlock or id=="vault" and P.starCount(c.stars)<#P.Stars then return false end
    c.secrets[id]=true;c.unlocks[unlock]=true;return true
end
function P.arcade(old,id,correct,attempts)
    local spec=P.Arcades[id]
    if not spec or correct~=spec.total or attempts~=spec.total then return false end
    P.profile(old).unlocks[spec.unlock]=true;return true
end
function P.match(old,entry)
    local c=P.profile(old)
    if entry.mode=="team" then
        c.teamMatches+=1
        if entry.won then c.teamWins+=1 end
    end
    local matches=math.max(tonumber(c.matches) or 0,tonumber(old.games) or 0)
    if matches>=3 then c.unlocks.quizBot=true end
    if matches>=10 then c.unlocks.cometTrail=true end
    if matches>=15 then c.unlocks.spotlightEntry=true end
    if c.teamWins>=1 then c.unlocks.victoryArch=true end
    if c.teamWins>=3 then c.unlocks.teamBuzzer=true end
    if c.teamWins>=5 then c.unlocks.starPet=true end
    if entry.score and entry.score.correct==10 or type(old.trophies)=="table" and old.trophies.perfect==true then c.unlocks.crownPodium=true end
    return old
end
function P.starCount(stars)
    local n=0
    for _,id in ipairs(P.Stars) do if stars and stars[id]==true then n+=1 end end
    return n
end
return P
