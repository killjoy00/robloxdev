-- A consistent futuristic arcade architectural kit around the existing lobby.
-- Every addition is decorative; training, kiosk prompts and parkour remain clear.
local Tags=game:GetService("CollectionService")
local L={}
local Imported=require(script.Parent.ImportedModels)
function L.decorate(folder,z,part,sign,colors)
    local art=Instance.new("Folder"); art.Name="Arcade architecture"; art.Parent=folder
    local midnight=Color3.fromRGB(19,34,57); local metal=Color3.fromRGB(43,65,90)
    local fallback=Instance.new("Folder"); fallback.Name="Gateway fallback"; fallback.Parent=art
    local pale=Color3.fromRGB(214,234,249)
    local function p(name,x,y,zz,sx,sy,sz,c,m,parent)
        return part(parent or art,name,Vector3.new(sx,sy,sz),CFrame.new(x,y,z+zz),c,m or Enum.Material.Metal,false)
    end
    -- Separate training, celebration and social arcade districts using a shared
    -- material kit, legible wayfinding and uninterrupted floor routes.
    for side=-1,1,2 do
        for _,offset in ipairs({-17,7,34,57}) do
            p("Arcade wall panel",side*45.1,5.6,offset,.65,7.2,16,midnight)
            p("Arcade panel inset",side*44.72,5.9,offset,.15,4.8,13,metal)
            p("Arcade panel light",side*44.58,8.3,offset,.16,.24,13,offset<15 and colors.cyan or colors.purple,Enum.Material.Neon)
            for j=1,3 do
                local trim=p("Wall data stripe",side*44.59,4.1+j*.8,offset-4,.14,.12,3.2,colors.cyan,Enum.Material.Neon)
                trim.Transparency=.25; trim:SetAttribute("DetailDistance",85); Tags:AddTag(trim,"OrbRushSceneDetail")
            end
        end
        for _,offset in ipairs({-8,10,31,55,68}) do
            p("Arcade promenade edge",side*6,.046,offset,1.2,.08,7.8,offset<16 and colors.cyan or colors.purple,Enum.Material.Neon).Transparency=.52
        end
        p("Podium stage wing",side*17,2.7,24,7,5.4,1.2,metal)
        p("Podium wing inset",side*17,3.2,23.35,5.4,3.4,.12,colors.gold,Enum.Material.Neon).Transparency=.65
        -- Open arch frames above camera height, no collision or roof covering gameplay.
        p("Arcade portal pillar",side*10.2,6.8,30,1.7,13.6,1.7,metal,nil,fallback)
        p("Arcade portal light",side*10.2,7.4,29.08,.48,8.4,.16,colors.cyan,Enum.Material.Neon,fallback)
        p("Arcade portal cap",side*10.2,13.8,30,2.6,.8,2.6,pale,nil,fallback)
    end
    p("Arcade portal crossbar",0,14.0,30,22.4,1.1,1.7,metal,nil,fallback)
    p("Arcade portal luminous edge",0,13.6,29.08,21,.25,.16,colors.purple,Enum.Material.Neon,fallback)
    Imported.whenReady("arcade-gateway",art,function()
        -- The central sculpted aperture is an architectural feature, not a gate.
        local gateway=Imported.clone("arcade-gateway",art,Vector3.new(0,0,z+30),24,16,colors.cyan)
        if gateway then fallback:Destroy() end
    end)
    sign(art,"Arcade hall identity",Vector3.new(0,15.8,z+28),"ORBIT ARCADE","SPRINT   •   REFLEX   •   LOUNGE",colors.cyan,370)
    sign(art,"Training district",Vector3.new(0,10,z-7),"TRAINING BAY","COLLECT   /   BANK   /   DASH",colors.cyan,320)
    sign(art,"Locker district",Vector3.new(34,8.5,z+12),"CUSTOMIZE","TRAILS   •   TITLES   •   AURAS",colors.purple,260)
    -- Raised visual lounge perimeter, leaving seats and targets untouched.
    for side=-1,1,2 do
        p("Lounge backdrop",side*8,3,70,7,6,.65,midnight)
        p("Lounge display",side*8,3.5,69.6,5.5,3.6,.12,colors.purple,Enum.Material.Neon).Transparency=.75
    end
    p("Arcade brand fascia",0,6.7,71,25,.75,1.1,metal)
    sign(art,"Lounge identity",Vector3.new(0,7.7,z+69),"ORB RUSH","YOUR NEXT RUN STARTS HERE",colors.gold,300)
end
return L
