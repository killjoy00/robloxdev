-- Bounded visual-only event choreography. One pool, fixed lifetimes,
-- no Tween callback races and no damage, movement, or scoring authority.
local Pool=require(script.Parent.EffectPool)
local FX={}
local TAU=2*math.pi
local cyan=Color3.fromRGB(66,230,255)
local gold=Color3.fromRGB(255,208,84)
local violet=Color3.fromRGB(198,124,255)
local white=Color3.fromRGB(244,249,255)
local function line(part,a,b,width,alpha)
    local delta=b-a
    if delta.Magnitude<.001 then part.Transparency=1; return end
    part.Size=Vector3.new(width,width,delta.Magnitude)
    part.CFrame=CFrame.lookAt((a+b)/2,b)
    part.Transparency=math.clamp(alpha,0,1)
end
function FX.create(parent)
    local pool=Pool.new(parent,84)
    local events={}
    local cap=12
    local function release(e)
        for _,part in ipairs(e.parts) do pool:release(part) end
        table.clear(e.parts)
    end
    local function start(kind,position,dir,color,count,duration,t,motion)
        if #events>=cap then release(table.remove(events,1)) end
        local e={kind=kind,position=position,dir=dir,color=color,count=count,duration=duration,t=t,motion=motion,parts={}}
        for i=1,count do
            local p=pool:acquire("Signature "..kind,i%4==0 and white or color,.15,position)
            if not p then break end
            p.Shape=Enum.PartType.Block; p.Transparency=1
            table.insert(e.parts,p)
        end
        if #e.parts>0 then table.insert(events,e) end
    end
    local self={}
    function self.dash(pos,direction,t,budget,motion)
        local flat=Vector3.new(direction.X,0,direction.Z)
        if flat.Magnitude<.05 then return end
        start("dash",pos,flat.Unit,cyan,motion and math.max(3,math.floor(16*budget)) or 3,.36,t,motion)
    end
    function self.bank(pos,amount,t,budget,motion)
        start("bank",pos,Vector3.zero,gold,motion and math.max(4,math.floor((amount>=12 and 22 or 14)*budget)) or 4,.62,t,motion)
    end
    function self.rare(pos,t,budget,motion)
        start("rare",pos,Vector3.zero,violet,motion and math.max(4,math.floor(18*budget)) or 4,.48,t,motion)
    end
    function self.victory(pos,t,budget,motion)
        start("victory",pos,Vector3.zero,gold,motion and math.max(5,math.floor(22*budget)) or 5,1.10,t,motion)
    end
    function self.clear()
        for i=#events,1,-1 do release(table.remove(events,i)) end
    end
    function self.update(t,motion)
        for i=#events,1,-1 do
            local e=events[i]
            local u=math.clamp((t-e.t)/e.duration,0,1)
            if u>=1 then release(e); table.remove(events,i) else
                local activeMotion=motion and e.motion
                local progress=activeMotion and (1-(1-u)^2) or .55
                local alpha=.12+.88*u*u
                local age=activeMotion and u or .55
                local n=#e.parts
                for j,p in ipairs(e.parts) do
                    local a,b,width
                    local angle=(j-1)/n*TAU
                    if e.kind=="dash" then
                        local side=Vector3.new(-e.dir.Z,0,e.dir.X)
                        local lane=(j%2==0 and -1 or 1)
                        local z=(math.ceil(j/2)-1)*1.25
                        local offset=side*lane*(.7+progress*.38)+Vector3.new(0,.25+(.13*(j%3)),0)
                        a=e.position-e.dir*(z+1.2*progress)+offset
                        b=a-e.dir*(3.2*(1-age)+.35)
                        width=.17*(1-age)+.045
                    elseif e.kind=="bank" then
                        local radius=1.1+5.5*progress
                        local y=.3+math.sin(progress*math.pi)*(1.5+(j%3)*.6)
                        local center=e.position+Vector3.new(0,-2.8,0)
                        local aa=angle+progress*.7
                        a=center+Vector3.new(math.cos(aa)*radius,y,math.sin(aa)*radius)
                        b=center+Vector3.new(math.cos(aa+TAU/n*.68)*radius,y+.08,math.sin(aa+TAU/n*.68)*radius)
                        width=.16*(1-age)+.05
                    elseif e.kind=="rare" then
                        local spin=angle+progress*.7
                        local radius=.85+progress*3.2
                        local offset=Vector3.new(math.cos(spin),math.sin(angle*3)*.4,math.sin(spin))
                        a=e.position+offset*radius
                        b=a+offset*(.85*(1-age)+.20)+Vector3.new(0,.45*(1-age),0)
                        width=.18*(1-age)+.06
                    else
                        local radius=2+progress*8
                        local y=1+math.sin(progress*math.pi)*(4+(j%4)*1.4)
                        a=e.position+Vector3.new(math.cos(angle)*radius,y,math.sin(angle)*radius)
                        b=a+Vector3.new(math.cos(angle)*.85,1.2*(1-age)+.2,math.sin(angle)*.85)
                        width=.2*(1-age)+.07
                    end
                    line(p,a,b,width,alpha)
                end
            end
        end
    end
    return self
end
return FX
