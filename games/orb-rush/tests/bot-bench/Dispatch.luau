-- Benchmark-only Bots facade. Seats marked `proxy` run the frozen baseline
-- decision code with a player-strategy profile; every other seat runs the
-- implementation under test. Never shipped in the game's Rojo project.
local Candidate=require(script.Parent:WaitForChild("CandidateBots"))
local Baseline=require(script.Parent:WaitForChild("BaselineBots"):WaitForChild("Bots"))
local D={}
for key,value in pairs(Candidate) do D[key]=value end
function D.createProxy(folder,index,pos,headless,profile)
    local bot=Baseline.create(folder,index,pos,headless)
    bot.profile=profile; bot.proxy=true
    return bot
end
function D.step(bot,...)
    if bot.proxy then return Baseline.step(bot,...) end
    return Candidate.step(bot,...)
end
function D.pose(bot,...)
    if bot.proxy then return Baseline.pose(bot,...) end
    return Candidate.pose(bot,...)
end
function D.animateIdle(bot,...)
    if bot.proxy then return Baseline.animateIdle(bot,...) end
    return Candidate.animateIdle(bot,...)
end
return D
