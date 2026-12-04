local R={}
R.MaxPlayers=12
R.Paces={relaxed=5,normal=0,quick=-3}
function R.settings(event,pace,bots,eventCount)
    if type(event)~="number" or event%1~=0 or event<1 or event>eventCount then return nil end
    if type(pace)~="string" or R.Paces[pace]==nil or type(bots)~="boolean" then return nil end
    return {event=event,pace=pace,bots=bots}
end
function R.member(config,userId)
    return type(config)=="table" and type(config.members)=="table" and config.members[tostring(userId)]==true
end
return R
