-- The exact same elapsed-time event scheduler serves live rounds and
-- accelerated full-match acceptance. No client or clock side effects.
local RS=game:GetService("ReplicatedStorage")
local ModeRegistry=require(RS.Shared.ModeRegistry)
local Rules=require(RS.Shared.Rules)
local Match=require(RS.Shared.Match)
local Arcade=require(RS.Shared.Arcade)
local Experience=require(RS.Shared.Experience)
local Identity=require(RS.Shared.IdentityRules)
local Rush=require(RS.Shared.RushRules)
local E={}
function E.new(mode,seed)
    local plan=Experience.eventPlan(seed)
    if Rush.powerMode(mode) then
        plan[65]={name="ORB STORM",pattern="storm"}; plan[30]={name="ORB STORM",pattern="storm"}
    end
    return {mode=mode,plan=plan,triggered={},preview=nil,final=false}
end
function E.step(state,remaining,round,map,rng,emit)
    if remaining<=0 then state.preview=nil; return end
    local modeTick=ModeRegistry.get(state.mode).onTick(Rules.RoundSeconds-remaining,remaining)
    if modeTick.finalRush and not state.final then
        state.final=true
        local spec=map.identity.config
        local pos=map.hotspots[(round-1)%#map.hotspots+1]
        emit("final",spec,pos,remaining>Identity.DepositSeconds and 8 or 0,round%4)
    end
    local upcoming=not state.final and Match.previewEvent(state.triggered,remaining)
    if upcoming and (not state.preview or state.preview.at~=upcoming.at) then
        local spec=state.plan[upcoming.at] or Arcade.Events[upcoming.at]
        state.preview={at=upcoming.at,name=spec.name,pattern=spec.pattern,count=upcoming.count,pos=map.hotspots[rng:NextInteger(1,#map.hotspots)],turn=rng:NextInteger(0,3)}
        emit("preview",state.preview)
    end
    local e=Match.nextEvent(state.triggered,remaining)
    if e and not state.final then
        local preview=state.preview and state.preview.at==e.at and state.preview or nil
        local pos=preview and preview.pos or map.hotspots[rng:NextInteger(1,#map.hotspots)]
        emit("wave",state.plan[e.at] or Arcade.Events[e.at],pos,e.count,preview and preview.turn)
        state.preview=nil
        if modeTick.chargeStations and (e.at==65 or e.at==20) then emit("charge",map.plan.charge,10) end
        if e.at==43 and modeTick.relayVault then emit("relay",map.plan.relay,12) end
    end
    if state.preview and state.triggered[state.preview.at] then state.preview=nil end
end
return E
