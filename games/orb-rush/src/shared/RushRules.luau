-- Explicit mode and power rules; classic scoring values remain unchanged.
local R={}
R.Powers={"magnet","jump","dash"}
R.PowerNames={magnet="MAGNET",jump="DOUBLE JUMP",dash="QUICK DASH"}
R.PowerSeconds={magnet=8,jump=12,dash=8}
R.MagnetRadius=10
R.TeamHauls=3
R.TeamContributors=2
R.RailSpeed=34
R.PowerDashCooldown=1.2
function R.coopGoal(seats) return 30*math.max(1,seats) end
function R.coopWon(total,goal) return goal>0 and total>=goal end
function R.powerMode(mode) return mode=="power" or mode=="coop" end
function R.newTeam() return {hauls=0,contributors={},count=0,complete=false} end
function R.teamDeposit(team,id,amount,capacity)
    if team.complete or amount~=(capacity or 12) then return false end
    team.hauls+=1
    if not team.contributors[id] then team.contributors[id]=true; team.count+=1 end
    if team.hauls>=R.TeamHauls and team.count>=R.TeamContributors then team.complete=true; return true end
    return false
end
function R.grant(kind,now)
    if not R.PowerSeconds[kind] then return nil end
    return {kind=kind,untilAt=now+R.PowerSeconds[kind],used=false}
end
function R.active(power,now)
    return power~=nil and now<power.untilAt and not power.used and power.kind or nil
end
function R.consumeJump(power,now,airborne,height,vy)
    if R.active(power,now)~="jump" or not airborne or height<1 or height>18 or vy>22 then return false end
    power.used=true
    return true
end
-- Waiting is part of the journey, not a free acceleration. A ride that
-- starts before closing may finish, and the final rush is always open.
-- The bank scores at its capture radius, not at its exact center.
function R.toCapture(distance,radius)
    return math.max(0,distance-math.max(0,radius or 0))
end
function R.shortcutWait(elapsed,approachSeconds)
    local arrival=math.max(0,elapsed+math.max(0,approachSeconds))
    if arrival>=75 then return 0 end
    local phase=arrival%18
    if phase<8 then return 0 end
    return math.min(18-phase,75-arrival)
end
function R.shortcutJourney(elapsed,approach,travel,exit,speed)
    local wait=R.shortcutWait(elapsed,approach/speed)
    return approach/speed+wait+travel/R.RailSpeed+exit/speed,wait
end
function R.shortcut(elapsed)
    local phase=math.max(0,elapsed)%18
    return phase<8,math.ceil((phase<8 and 8 or 18)-phase)
end
-- Signed axis velocity with gentle centering, never exceeding RailSpeed.
function R.railVelocity(sign,across)
    local lateral=math.clamp(-across*6,-8,8)
    return sign*math.sqrt(R.RailSpeed^2-lateral^2),lateral
end
function R.railExit(along,sign,half,across,height,vy,now,untilAt,dashing)
    if dashing then return "dash" end
    if vy>12 or height>5.1 then return "jump" end
    if height<.6 or math.abs(across)>3.1 then return "left" end
    if along*sign>=half-.35 then return "finish" end
    if now>=untilAt then return "timeout" end
    if along*sign< -half-1 then return "left" end
    return nil
end
function R.onRail(along,across,height,half)
    return math.abs(along)<=half and math.abs(across)<=2.3 and height>.6 and height<=5.1
end
return R
