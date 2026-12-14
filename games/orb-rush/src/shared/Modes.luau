-- Solo is the default. Teams share a score but retain individual stats.
local ModeRegistry=if script then require(script.Parent.ModeRegistry) else require("./ModeRegistry")
local Modes={}
local Arcade=if script then require(script.Parent.Arcade) else require("./Arcade")
Modes.Names={}
for id,spec in pairs(Arcade.ModeInfo) do Modes.Names[id]=spec.name end
Modes.choose=Arcade.choose
Modes.team=ModeRegistry.get("teams").team
Modes.totals=ModeRegistry.get("teams").totals
Modes.winners=ModeRegistry.get("teams").winners
function Modes.canBank(distance,vertical,relayDistance,relayVertical,relayOpen)
    return (distance<=9 and vertical<8 and vertical> -1)
        or (relayOpen and relayDistance~=nil and relayDistance<=6 and relayVertical<8 and relayVertical> -1)
end
-- Pure sequential checkpoint state. No competitive score or XP is awarded.
function Modes.checkpoint(run,index,total,now)
    if index==1 then return {next=2,start=now,best=run.best or 0,finished=0},false end
    if not run.start or run.next~=index or now<run.start or now-run.start>120 then return run,false end
    if index==total then
        local duration=now-run.start
        return {next=1,best=run.best>0 and math.min(run.best,duration) or duration,finished=duration},true
    end
    return {next=index+1,start=run.start,best=run.best or 0,finished=0},false
end
return Modes
