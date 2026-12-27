-- Where a player came from, read from Roblox launch data (Share Links with
-- custom LaunchData, deep links, or ExperienceInviteOptions.LaunchData).
-- Pure: accepts "yt_trailer", "src=yt_trailer&x=1" or {"src":"yt_trailer"}.
-- Returns a short lowercase tag, "other" for unrecognised text, nil for none.
local J={}
J.MaxLength=32
local function clean(tag)
    if type(tag)~="string" then return nil end
    tag=string.lower(tag):gsub("^%s+",""):gsub("%s+$","")
    if tag=="" then return nil end
    if #tag>J.MaxLength or not string.match(tag,"^[%w_%-]+$") then return "other" end
    return tag
end
function J.parse(launchData)
    if type(launchData)~="string" then return nil end
    launchData=(string.gsub(string.gsub(launchData,"^%s+",""),"%s+$",""))
    if launchData=="" then return nil end
    if #launchData>200 then return "other" end
    local json=string.match(launchData,'"src"%s*:%s*"([^"]*)"')
    if json then return clean(json) or "other" end
    local query=string.match("&"..launchData,"[&?]src=([^&]*)")
    if query then return clean(query) or "other" end
    if string.find(launchData,"[{=&]") then return "other" end
    return clean(launchData) or "other"
end
return J
