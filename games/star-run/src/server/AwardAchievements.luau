-- Server-only, best-effort Roblox badge projection after durable profile writes.
-- Badge service failures must never block gameplay or profile settlement.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local BadgeService=game:GetService("BadgeService")
local A=require(game:GetService("ReplicatedStorage").Shared.Achievements)
local B={}
local sessions={}
local function connected(player,state)
    return player.Parent==Players and sessions[player]==state
end
local function award(player,id)
    local ok,has=pcall(BadgeService.UserHasBadgeAsync,BadgeService,player.UserId,id)
    if not ok then return false end
    if has then return true end
    local infoOK,info=pcall(BadgeService.GetBadgeInfoAsync,BadgeService,id)
    if not infoOK or not info or not info.IsEnabled then return false end
    local awarded,result=pcall(BadgeService.AwardBadgeAsync,BadgeService,player.UserId,id)
    return awarded and result==true
end
function B.sync(player,profile)
    if RunService:IsStudio() or player.Parent~=Players or game.GameId~=10780526228 then return end
    local state=sessions[player]
    if not state then state={done={},pending={},running=false,attempts={}};sessions[player]=state end
    local eligible=A.eligible(profile)
    for _,key in ipairs(A.Order) do
        if eligible[key] and not state.done[key] and (state.attempts[key] or 0)<3 then state.pending[key]=true end
    end
    if state.running or not next(state.pending) then return end
    state.running=true
    task.spawn(function()
        while connected(player,state) and next(state.pending) do
            local key=next(state.pending);state.pending[key]=nil
            if not state.done[key] and (state.attempts[key] or 0)<3 then
                state.attempts[key]=(state.attempts[key] or 0)+1
                if award(player,A.Specs[key].id) then state.done[key]=true;state.pending[key]=nil
                elseif state.attempts[key]<3 and connected(player,state) then state.pending[key]=true;task.wait(2*state.attempts[key]) end
            end
            task.wait(.2)
        end
        state.running=false
    end)
end
function B.remove(player) sessions[player]=nil end
return B
