local C={}
C.Outfits={
    {id="classic",name="Varsity",level=1},
    {id="neon",name="Neon League",level=3},
    {id="royal",name="Royal League",level=5},
    {id="gold",name="Golden Legend",level=8},
    {id="astral",name="Astral",level=10},
    {id="reef",name="Reef Explorer",level=12},
    {id="velvet",name="Velvet Champion",premium=true,level=1},
    {id="starlight",name="Starlight",premium=true,level=1},
    {id="sunrise",name="Sunrise Jacket",unlock="sunrise",level=1},
    {id="seasonJacket",name="Season Jacket",unlock="seasonJacket",level=1},
    {id="vipGold",name="VIP Gold",pass="vip",level=1},
    {id="vipMidnight",name="VIP Midnight",pass="vip",level=1},
}
C.Accessories={{id="none",name="None",level=1},{id="medal",name="Medal",level=2},{id="antenna",name="Antenna",level=4},{id="halo",name="Halo",level=7},{id="crown",name="Crown",level=12},{id="starpack",name="Star Backpack",level=1,premium=true},{id="leagueMedal",name="League Medal",level=1,unlock="leagueMedal"},{id="streakHalo",name="Streak Halo",level=1,unlock="streakHalo"},{id="seasonVisor",name="Season Visor",level=1,unlock="seasonVisor"},{id="backstagePass",name="Backstage Pass",level=1,unlock="backstagePass"},{id="vaultHalo",name="Vault Halo",level=1,unlock="vaultHalo"},{id="arcadeHalo",name="Arcade Halo",level=1,unlock="arcadeHalo"},{id="flagMedal",name="Flag Quest Medal",level=1,unlock="flagMedal"}}
C.Victories={{id="sparkles",name="Sparkles",level=1},{id="cheer",name="Cheer",level=3},{id="fountain",name="Star Fountain",level=6},{id="confetti",name="Confetti Burst",level=10},{id="aurora",name="Aurora",level=1,premium=true},{id="seasonBurst",name="Season Burst",level=1,unlock="seasonBurst"},{id="crownPodium",name="Golden Podium",level=1,unlock="crownPodium"},{id="starShower",name="Star Shower",pass="celebrations",level=1},{id="candyBurst",name="Candy Burst",pass="celebrations",level=1}}
C.Trails={{id="none",name="No trail",level=1},{id="starTrail",name="Starlight Trail",level=1,unlock="starTrail"},{id="cometTrail",name="Comet Trail",level=1,unlock="cometTrail"},{id="electricMint",name="Electric Mint",pass="neonTrails",level=1},{id="pinkPulse",name="Pink Pulse",pass="neonTrails",level=1}}
C.Pets={{id="none",name="No companion",level=1},{id="quizBot",name="Pocket Quizzy",level=1,unlock="quizBot"},{id="starPet",name="Star Sprite",level=1,unlock="starPet"},{id="pixelPup",name="Pixel Pup",pass="pets",level=1},{id="orbitBot",name="Orbit Bot",pass="pets",level=1}}
C.Buzzers={{id="classic",name="Classic Buzzer",level=1},{id="practiceBuzzer",name="Practice Chime",level=1,unlock="practiceBuzzer"},{id="teamBuzzer",name="Team Signal",level=1,unlock="teamBuzzer"}}
C.Entrances={{id="none",name="No entrance effect",level=1},{id="victoryArch",name="Champion Arch",level=1,unlock="victoryArch"},{id="spotlightEntry",name="Spotlight Entrance",level=1,unlock="spotlightEntry"},{id="vipEntrance",name="Golden Entrance",pass="vip",level=1}}
C.CosmeticFields={trail={list=C.Trails,default="none",attribute="TriviaTrail"},pet={list=C.Pets,default="none",attribute="TriviaPet"},buzzer={list=C.Buzzers,default="classic",attribute="TriviaBuzzer"},entrance={list=C.Entrances,default="none",attribute="TriviaEntrance"},outfit={list=C.Outfits,default="classic",attribute="TriviaOutfit"},accessory={list=C.Accessories,default="none",attribute="TriviaAccessory"},victory={list=C.Victories,default="sparkles",attribute="TriviaVictory"}}
C.Reactions={{id="wave",name="Wave",level=1},{id="cheer",name="Cheer",level=3},{id="star",name="Star",level=5}}
C.Trophies={{id="first",name="First Show"},{id="streak",name="Five in a Row"},{id="perfect",name="Perfect 10"},{id="champion",name="Champion"},{id="robots",name="Bot Beater"},{id="veteran",name="Veteran"},{id="flags",name="Flag Expert"}}
function C.level(xp)
    return math.min(100,1+math.floor(math.sqrt(math.max(0,tonumber(xp) or 0)/120)))
end
function C.threshold(level) return 120*(math.max(1,level)-1)^2 end
function C.title(level)
    if level>=15 then return "Trivia Legend" elseif level>=8 then return "Quiz Master" elseif level>=5 then return "Quiz Ace" elseif level>=3 then return "Challenger" end
    return "Rookie"
end
function C.allowed(list,id,level,premium,unlocks,passes)
    for _,entry in ipairs(list) do if entry.id==id and level>=entry.level and (not entry.premium or premium==true) and (not entry.pass or type(passes)=="table" and passes[entry.pass]==true) and (not entry.unlock or (type(unlocks)=="table" and unlocks[entry.unlock]==true)) then return true end end
    return false
end
function C.profile(old)
    old=type(old)=="table" and old or {}
    old.xp=math.max(0,math.floor(tonumber(old.xp) or 0))
    old.botWins=math.max(0,math.floor(tonumber(old.botWins) or 0))
    old.flagsCorrect=math.max(0,math.floor(tonumber(old.flagsCorrect) or 0))
    old.trophies=type(old.trophies)=="table" and old.trophies or {}
    -- Persist structurally valid purchased selections through ownership outages.
    -- The server separately checks verified live ownership before equipping.
    local structural={neonTrails=true,celebrations=true,pets=true,vip=true}
    for field,spec in pairs(C.CosmeticFields) do
        if not C.allowed(spec.list,old[field],C.level(old.xp),true,type(old.club)=="table" and old.club.unlocks,structural) then old[field]=spec.default end
    end
    return old
end
function C.award(old,s,won,solo,flagCorrect)
    old=C.profile(old)
    local gain=30+10*s.correct+5*s.bestStreak+(won and 35 or 0)
    old.xp+=gain
    old.flagsCorrect+=flagCorrect or 0
    if won and solo then old.botWins+=1 end
    local t=old.trophies
    t.first=true
    if s.bestStreak>=5 then t.streak=true end
    if s.correct==10 then t.perfect=true end
    if won and not solo then t.champion=true end
    if won and solo then t.robots=true end
    if (tonumber(old.games) or 0)>=10 then t.veteran=true end
    if old.flagsCorrect>=10 then t.flags=true end
    return old,gain
end
return C
