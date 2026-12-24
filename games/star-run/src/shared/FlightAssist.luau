-- First Flight coaching lines, shown while the training ship flies itself.
local Assist={}
function Assist.lesson(r)
    if not r.firstFlight or r.phase~="combat" or r.beam>0 then return nil end
    local t=r.worldT
    if t<5 then return "Your ship flies and shoots by itself" end
    if t<10 then return "Tap an ability when it says Ready" end
    if t>=10 and t<15.5 then return "Sniper ahead. Save Aegis for its beam" end
    if t>=27 and t<30 then return "Your turn. Wait for the red beam" end
end
return Assist
