-- First Flight coaching lines, shown while the training ship flies itself.
local Assist={}
function Assist.lesson(r)
    if not r.firstFlight or r.phase~="combat" or r.beam>0 then return nil end
    local t=r.worldT
    if t<5 then return "Auto-pilot flies and fires for you" end
    if t<10 then return "Your job: time abilities and pick upgrades" end
    if t<15.5 then return "Sniper ahead · save Aegis for the beam" end
    if t>=27 and t<30 then return "Your turn · wait for the beam warning" end
end
return Assist
