-- Pooled, client-only VFX. Never modify authoritative positions.
local FX={}
local Look=require(game:GetService("ReplicatedStorage").Shared.CombatLook)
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
        local slot={left=0,life=1,priority=0,ring={},fragments={}}
        for i=1,segments do slot.ring[i]=part(folder,Vector3.new(.12,.12,.6),Color3.new(1,1,1)) end
        slot.core=part(folder,Vector3.new(1,1,1),Color3.new(1,1,1));slot.core.Shape=Enum.PartType.Ball
        slot.halo=part(folder,Vector3.new(.12,1,1),Color3.new(1,1,1));slot.halo.Shape=Enum.PartType.Cylinder
        slot.echo=part(folder,Vector3.new(.10,1,1),Color3.new(1,1,1));slot.echo.Shape=Enum.PartType.Cylinder
        for i=1,6 do slot.fragments[i]=part(folder,Vector3.new(.14,.14,.65),Color3.new(1,1,1)) end
        table.insert(self.slots,slot)
    end
    return self
end
function FX.emit(self,x,z,tint,style)
    local spec=Look.Styles[style] or Look.Styles.light
    style=Look.Styles[style] and style or "light"
    local index=Look.slot(self.slots,style);if not index then return end
    local slot=self.slots[index]
    slot.life=spec.life;slot.left=spec.life;slot.priority=spec.priority;slot.spec=spec
    slot.x=x;slot.z=z;slot.maxRadius=spec.radius
    slot.tint=tint;slot.style=style
    slot.echo.Color=tint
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
            local spec=v.spec
            local radius=.7+v.maxRadius*(v.style=="arrival" and fade or (1-fade*fade))
            for i,p in ipairs(v.ring) do
                local angle=(i-1)*math.pi*2/spec.segments+(v.style=="shield" and progress*.45 or 0)
                p.Size=Vector3.new(.11+fade*.10,.12,math.max(.15,2*math.pi*radius/spec.segments*.71))
                p.CFrame=CFrame.new(v.x+math.cos(angle)*radius,.66,v.z+math.sin(angle)*radius)*CFrame.Angles(0,-angle,0)
                p.Transparency=i<=spec.segments and 1-.74*fade*(i%2==0 and 1 or .78) or 1
            end
            local coreSize=spec.core*math.max(.1,1-progress*2)
            v.core.Size=Vector3.new(coreSize,coreSize*.75,coreSize)
            v.core.CFrame=CFrame.new(v.x,.6,v.z)
            v.core.Transparency=math.clamp(.13+progress*3.7,0,1)
            v.halo.Size=Vector3.new(.10,radius*1.8,radius*1.8)
            v.halo.CFrame=CFrame.new(v.x,.1,v.z)*CFrame.Angles(0,0,math.pi/2)
            v.halo.Transparency=1-.10*fade
            if v.style=="boss" or v.style=="phase" then
                local secondary=math.clamp((progress-.16)/.84,0,1)
                local er=.7+spec.radius*.68*(1-(1-secondary)^2)
                v.echo.Size=Vector3.new(.10,er*2,er*2);v.echo.CFrame=CFrame.new(v.x,.18,v.z)*CFrame.Angles(0,0,math.pi/2)
                v.echo.Transparency=progress>.16 and 1-.17*(1-secondary) or 1
            else v.echo.Transparency=1 end
            for i,p in ipairs(v.fragments) do
                if i<=spec.fragments then
                    local angle=i*2.39996
                    local distance=1+progress*(5+i*.78)
                    p.CFrame=CFrame.new(v.x+math.cos(angle)*distance,.5+math.sin(progress*math.pi)*2.6,v.z+math.sin(angle)*distance)*CFrame.Angles(progress*4,angle+progress*3,i*.4)
                    p.Size=Vector3.new(.16,.16,.8+fade*.5);p.Transparency=1-.88*fade
                else p.Transparency=1 end
            end
        else
            for _,p in ipairs(v.ring) do p.Transparency=1 end
            v.core.Transparency=1;v.halo.Transparency=1;v.echo.Transparency=1
            for _,p in ipairs(v.fragments) do p.Transparency=1 end
        end
    end
end
function FX.clear(self)
    for _,v in ipairs(self.slots) do v.left=0 end
    FX.tick(self,0)
end
return FX
