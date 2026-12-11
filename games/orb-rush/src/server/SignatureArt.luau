-- Art-directed field inlays: a restrained common design language with
-- map-specific materials and motifs. All additions are decorative.
local Tags=game:GetService("CollectionService")
local S={}
local palettes={
    stadium={base=Color3.fromRGB(26,38,57),mark=Color3.fromRGB(84,121,152),material=Enum.Material.SmoothPlastic},
    sky={base=Color3.fromRGB(54,73,104),mark=Color3.fromRGB(148,180,217),material=Enum.Material.Metal},
    temple={base=Color3.fromRGB(61,65,53),mark=Color3.fromRGB(151,132,92),material=Enum.Material.Sandstone},
    reactor={base=Color3.fromRGB(53,48,54),mark=Color3.fromRGB(150,112,88),material=Enum.Material.Metal},
    frost={base=Color3.fromRGB(58,82,99),mark=Color3.fromRGB(150,191,209),material=Enum.Material.Ice},
    harbor={base=Color3.fromRGB(57,53,67),mark=Color3.fromRGB(158,127,100),material=Enum.Material.WoodPlanks},
}
function S.field(map,id,theme,part)
    local palette=palettes[id]
    local folder=Instance.new("Folder"); folder.Name="Signature field inlays"; folder.Parent=map
    local function line(name,x,z,w,d,a,color,opacity)
        local p=part(folder,name,Vector3.new(w,.032,d),CFrame.new(x,.027,z)*CFrame.Angles(0,a or 0,0),color or palette.mark,Enum.Material.SmoothPlastic,false)
        p.Transparency=opacity or .38; p:SetAttribute("DetailDistance",95); Tags:AddTag(p,"OrbRushSceneDetail")
        return p
    end
    for sx=-1,1,2 do
        for sz=-1,1,2 do
            local x,z=sx*23,sz*28
            if id=="stadium" then
                for i=1,3 do line("Track race stripe",sx*(18+i*2),z,.28,17,0,nil,.30) end
                line("Sector hash",x,sz*37,9,.22,0,theme.accent,.43)
            elseif id=="sky" then
                for i=1,3 do
                    line("Flight deck chevron",x-2.1,z+(i-2)*3,5,.35,math.rad(25),nil,.28)
                    line("Flight deck chevron",x+2.1,z+(i-2)*3,5,.35,math.rad(-25),nil,.28)
                end
            elseif id=="temple" then
                for i=1,3 do
                    line("Stone mosaic diamond",x,z,4+i*2.5,.28,math.pi/4,palette.mark,.2)
                    line("Stone mosaic diamond",x,z,4+i*2.5,.28,-math.pi/4,palette.mark,.2)
                end
                line("Stone mosaic medallion",x,z,2.2,2.2,math.pi/4,theme.accent,.65)
            elseif id=="reactor" then
                for i=1,3 do
                    line("Coolant circuit",x+(i-2)*2.2,z,.42,15,0,nil,.28)
                    line("Circuit junction",x+(i-2)*2.2,z+sz*7,2.2,.40,0,theme.accent,.50)
                end
            elseif id=="frost" then
                for i=1,3 do line("Crystal inlay",x,z,.24,10,(i-1)*math.pi/3,nil,.28) end
                line("Research marker",x,z,3,3,math.pi/4,theme.accent,.62)
            else
                for i=1,3 do
                    line("Dock plank divider",x,z+(i-2)*3.4,11,.18,0,nil,.25)
                    line("Dock stencil",x+sx*4,z+(i-2)*3.4,2,.42,math.rad(35),theme.accent,.52)
                end
            end
        end
    end
    for i=1,8 do
        local a=i*math.pi/4
        line("Vault approach marker",math.cos(a)*13.2,math.sin(a)*13.2,1.2,.38,-a,Color3.fromRGB(255,205,70),.50)
    end
end
function S.palette(id) return palettes[id].base,palettes[id].mark end
return S
