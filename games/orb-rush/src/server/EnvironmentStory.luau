-- A readable, authored setting for each arena, not new interactable gameplay.
local Imported=require(script.Parent.ImportedModels)
local Story={}
local records={
    stadium={module="transit-kiosk",heading="RUSH LEAGUE",sub="SECTOR 01 / TIMING CONTROL",sign="TRACK OPERATIONS",detail="PULSE CIRCUIT • RUNNER TELEMETRY"},
    sky={module="transit-kiosk",heading="SKY TRANSIT",sub="SECTOR 02 / FLIGHT CONTROL",sign="AERIAL TERMINAL",detail="SHUTTLE SERVICE • CLOUD ROUTE"},
    temple={module="temple-relic",heading="THE LOST ARCHIVE",sub="SECTOR 03 / RUIN GATE",sign="RELIC SANCTUARY",detail="ENERGY RESONANCE • ANCIENT CIRCUIT"},
    reactor={module="utility-station",heading="CORE OPERATIONS",sub="SECTOR 04 / HEAT EXCHANGE",sign="COOLANT CONTROL",detail="SYSTEM ONLINE • FLOW CIRCUIT"},
    frost={module="utility-station",heading="POLAR RESEARCH",sub="SECTOR 05 / CRYSTAL LAB",sign="GLACIER OBSERVATORY",detail="ICE SAMPLE • GLIDE CIRCUIT"},
    harbor={module="utility-station",heading="ORBIT LOGISTICS",sub="SECTOR 06 / CARGO TRANSIT",sign="FREIGHT TERMINAL",detail="CARGO SERVICE • SHUTTLE ROUTE"},
}
function Story.decorate(map,id,theme,part,sign)
    local r=records[id]
    local folder=Instance.new("Folder"); folder.Name="Environmental story"; folder.Parent=map
    for side=-1,1,2 do
        local x,z=side*66,30
        local base=part(folder,"Story platform",Vector3.new(9,.48,7),CFrame.new(x,.24,z),theme.ground:Lerp(Color3.new(0,0,0),.14),Enum.Material.Metal,false)
        local fallback=Instance.new("Folder"); fallback.Name="Story architecture fallback"; fallback.Parent=folder
        local function p(name,size,y,color,material)
            return part(fallback,name,size,CFrame.new(x,y,z),color,material,false)
        end
        p("Foundation",Vector3.new(5.8,.5,4.2),.65,theme.ground,Enum.Material.Metal)
        if id=="temple" then
            p("Relic column",Vector3.new(2.4,5,2.4),3.2,Color3.fromRGB(151,139,103),Enum.Material.Sandstone)
            p("Relic crown",Vector3.new(2.7,.55,2.7),6,theme.accent,Enum.Material.Neon)
        else
            p("Service housing",Vector3.new(5,3.3,3.5),2.25,theme.ground:Lerp(Color3.fromRGB(144,166,192),.48),Enum.Material.Metal)
            p("Status display",Vector3.new(3.6,.8,.12),3.9,theme.accent,Enum.Material.Neon).CFrame=CFrame.new(x,3.9,z-1.8)
        end
        if Imported.IDs[r.module] then Imported.whenReady(r.module,folder,function()
            local model=Imported.landmark(r.module,folder,Vector3.new(x,.49,z),6.5,6.4,theme.accent,side*math.pi/2)
            if model then fallback:Destroy() end
        end) end
        sign(folder,"Sector display",Vector3.new(x,8.3,z),r.sign,r.detail,theme.accent,260)
    end
    sign(folder,"Facility identity",Vector3.new(0,11.6,65),r.heading,r.sub,theme.accent,340)
end
return Story
