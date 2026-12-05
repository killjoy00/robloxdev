-- Pooled, client-only VFX. Never modify authoritative positions.
local FX={}
local cap=6
local segments=12
local neon=Enum.Material.Neon
local function part(parent,size,color,kind)
    local p=Instance.new(kind or "Part"); p.Size=size; p.Color=color; p.Anchored=true
    p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
    p.Material=neon; p.Transparency=1; p.Parent=parent; return p
end
function FX.new(parent)
    local folder=Instance.new("Folder");folder.Name="Combat shockwaves";folder.Parent=parent
    local self={folder=folder,slots={},clock=0}
    for _=1,cap do
        local slot={left=0,life=1,ring={},fragments={}}
        for i=1,segments do slot.ring[i]=part(folder,Vector3.new(.12,.12,.6),Color3.new(1,1,1)) end
        slot.core=part(folder,Vector3.new(1,1,1),Color3.new(1,1,1));slot.core.Shape=Enum.PartType.Ball
        slot.halo=part(folder,Vector3.new(.12,1,1),Color3.new(1,1,1));slot.halo.Shape=Enum.PartType.Cylinder
        for i=1,6 do slot.fragments[i]=part(folder,Vector3.new(.14,.14,.65),Color3.new(1,1,1)) end
        table.insert(self.slots,slot)
    end
    return self
end
function FX.emit(self,x,z,tint,style)
    local slot=nil
    for _,v in ipairs(self.slots) do
        if v.left<=0 then slot=v;break end
        if not slot or v.left<slot.left then slot=v end
    end
    if not slot then return end
    local large=style=="boss" or style=="phase"
    local shield=style=="shield"
    slot.life=large and 1.05 or (shield and .72 or (style=="impact" and .24 or .40));slot.left=slot.life
    slot.x=x;slot.z=z;slot.maxRadius=large and 13.2 or (shield and 5.4 or (style=="impact" and 2.4 or 3.7))
    slot.tint=tint;slot.style=style
    for _,p in ipairs(slot.ring) do p.Color=tint end
    slot.core.Color=Color3.new(1,.94,.76);slot.halo.Color=tint
    for _,p in ipairs(slot.fragments) do p.Color=tint:Lerp(Color3.new(1,.90,.68),.40) end
end
function FX.tick(self,dt)
    self.clock+=dt
    for _,v in ipairs(self.slots) do
        if v.left>0 then
            v.left=math.max(0,v.left-dt)
            local fade=v.left/v.life;local progress=1-fade
            local radius=.7+v.maxRadius*(1-fade*fade)
            for i,p in ipairs(v.ring) do
                local angle=(i-1)*math.pi*2/segments+(v.style=="shield" and progress*.45 or 0)
                p.Size=Vector3.new(.11+fade*.10,.12,math.max(.15,2*math.pi*radius/segments*.71))
                p.CFrame=CFrame.new(v.x+math.cos(angle)*radius,.66,v.z+math.sin(angle)*radius)*CFrame.Angles(0,-angle,0)
                p.Transparency=1-.74*fade*(i%2==0 and 1 or .78)
            end
            local coreSize=(v.style=="boss" and 6 or (v.style=="phase" and 3.5 or 1.7))*math.max(.1,1-progress*2)
            v.core.Size=Vector3.new(coreSize,coreSize*.75,coreSize)
            v.core.CFrame=CFrame.new(v.x,.6,v.z)
            v.core.Transparency=math.clamp(.13+progress*3.7,0,1)
            v.halo.Size=Vector3.new(.10,radius*1.8,radius*1.8)
            v.halo.CFrame=CFrame.new(v.x,.1,v.z)*CFrame.Angles(0,0,math.pi/2)
            v.halo.Transparency=1-.13*fade
            for i,p in ipairs(v.fragments) do
                if v.style=="boss" or v.style=="phase" then
                    local angle=i*2.39996
                    local distance=1+progress*(5+i*.78)
                    p.CFrame=CFrame.new(v.x+math.cos(angle)*distance,.5+math.sin(progress*math.pi)*2.6,v.z+math.sin(angle)*distance)*CFrame.Angles(progress*4,angle+progress*3,i*.4)
                    p.Size=Vector3.new(.16,.16,.8+fade*.5);p.Transparency=1-.88*fade
                else p.Transparency=1 end
            end
        else
            for _,p in ipairs(v.ring) do p.Transparency=1 end
            v.core.Transparency=1;v.halo.Transparency=1
            for _,p in ipairs(v.fragments) do p.Transparency=1 end
        end
    end
end
function FX.clear(self)
    for _,v in ipairs(self.slots) do v.left=0 end
    FX.tick(self,0)
end
return FX
