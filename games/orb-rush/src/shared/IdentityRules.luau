-- Shared timing, arena personalities, and conservative team transfer rules.
local ModeRegistry=if script then require(script.Parent.ModeRegistry) else require("./ModeRegistry")
local I={}
I.FinalSeconds=15
I.DepositSeconds=10
I.RelayCooldown=3
I.Config={
    stadium={name="SPEED CIRCUIT",final="TRACK FINALE",color={58,231,255},nodes={{-22,0,-16},{21,0,-16},{21,0,16},{-21,0,16}},rings={{-28,-13,1,0},{20,15,0,-1},{-24,18,1,0}},count=3,vertical=56,period=0,open=0,style="lanes",pitch=1.04,relay=8},
    sky={name="SKY FLIGHT",final="SKY SURGE",color={158,194,255},nodes={{-15,0,-25},{24,0,0},{-14,0,25}},rings={{8,-42,0,1,5.2},{23,-13,1,0},{-23,13,-1,0},{-20,-22,0,1}},count=3,vertical=70,period=0,open=0,style="spiral",pitch=1.02,relay=8,hover=1.65},
    temple={name="RUIN GATES",final="ANCIENT AWAKENING",color={123,240,165},nodes={{0,0,-24},{-23,0,12},{23,0,12}},rings={{-23,-16,0,1},{23,16,0,-1}},count=2,vertical=60,period=16,open=9,style="cross",pitch=.98,relay=8},
    reactor={name="REACTOR SURGE",final="CORE OVERLOAD",color={255,122,78},nodes={{22,0,0},{0,0,23},{-22,0,0},{0,0,-23}},rings={{-22,-16,1,0},{22,16,-1,0},{17,-23,0,1}},count=3,vertical=64,period=12,open=6,style="double",pitch=1.05,relay=8},
    frost={name="ICE GLIDE",final="POLAR SURGE",color={151,234,255},nodes={{-26,0,-12},{-26,0,12},{24,0,12}},rings={{-24,-19,0,1},{24,19,0,-1}},count=2,vertical=48,glide=1.9,period=0,open=0,style="trail",pitch=.96,relay=8},
    harbor={name="DOCK RELAY",final="HARBOR SIREN",color={255,188,93},nodes={{-23,0,0},{-13,0,24},{23,0,-12}},rings={{-26,-14,0,1},{26,14,0,-1}},count=2,vertical=58,period=0,open=0,style="lanes",pitch=1,relay=10},
}
function I.ringsOpen(config,elapsed,final)
    if final or config.period==0 then return true,0 end
    local phase=math.max(0,elapsed)%config.period
    local open=phase<config.open
    return open,math.ceil((open and config.open or config.period)-phase)
end
-- Three/four authored stops, continuous motion and a guaranteed return to
-- center by the final ten seconds. One cycle per match, no teleporting.
function I.vaultPhase(elapsed,legs)
    local t=math.clamp(elapsed,0,90)
    if t<7 then return 1,0,false,math.ceil(7-t) end
    if t>=80 then return legs,1,false,math.ceil(90-t) end
    local interval=73/legs
    local segment=math.min(legs,math.floor((t-7)/interval)+1)
    local within=t-7-(segment-1)*interval
    local travel=interval*.76
    local u=math.clamp(within/travel,0,1)
    return segment,u,u<1,math.ceil(u<1 and travel-within or interval-within)
end
function I.relayMode(mode) return ModeRegistry.get(mode).runnerRelay end
function I.sameSide(mode,from,to) return ModeRegistry.get(mode).sameSide(from,to) end
function I.transfer(mode,fromTeam,toTeam,from,to,now,readyFrom,readyTo,distance,range,clear)
    if from==to or not I.sameSide(mode,fromTeam,toTeam) or now<readyFrom or now<readyTo or distance>range or not clear then return 0 end
    local amount=math.min(from.carry,(to.capacity==13 and 13 or 12)-to.carry)
    if amount<=0 then return 0 end
    from.carry-=amount; to.carry+=amount
    return amount
end
function I.musicPressure(seconds,event,traveling)
    if seconds<=15 then return 1 end
    return math.max(math.clamp((30-seconds)/20,0,1),event and .66 or 0,traveling and .32 or 0)
end
return I
