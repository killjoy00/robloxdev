-- Collectible ornament animation lives exclusively on the client.
local Pool=require(script.Parent.EffectPool)
local A={}
function A.create(parent)
    local pool=Pool.new(parent,120)
    local entries={}
    local candidates={}
    local nextScan=0
    local colors={cyan=Color3.fromRGB(53,232,255),gold=Color3.fromRGB(255,205,70),purple=Color3.fromRGB(192,106,255)}
    local self={}
    function self.update(orbs,focus,t,quality,motion)
        local alive={}
        local count=0
        local limit=quality.avatarDistance<=48 and 15 or 36
        if t>=nextScan then
            nextScan=t+.25; table.clear(candidates)
            if focus then
                for _,orb in ipairs(orbs:GetChildren()) do
                    if orb:IsA("BasePart") then
                        local distance=(orb.Position-focus).Magnitude
                        local light=orb:FindFirstChildOfClass("PointLight")
                        local emitter=orb:FindFirstChildWhichIsA("ParticleEmitter",true)
                        local kind=orb:GetAttribute("Kind")
                        if light then light.Enabled=kind~="cyan" and distance<quality.orbDistance*.65 end
                        if emitter then emitter.Enabled=kind~="cyan" and motion and quality.particles>.3 and distance<quality.orbDistance*.65 end
                        if distance<quality.orbDistance then table.insert(candidates,{orb=orb,distance=distance}) end
                    end
                end
                table.sort(candidates,function(a,b) return a.distance<b.distance end)
            end
        end
        for _,candidate in ipairs(candidates) do
            local orb=candidate.orb
            local kind=orb:GetAttribute("Kind")
            if orb.Parent==orbs and kind and colors[kind] and focus and (orb.Position-focus).Magnitude<quality.orbDistance and count<limit then
                count+=1; alive[orb]=true
                local generation=orb:GetAttribute("Generation")
                local e=entries[orb]
                if e and e.generation~=generation then for _,p in ipairs(e.parts) do pool:release(p) end; e=nil end
                if not e then e={generation=generation,parts={}}; entries[orb]=e end
                local n=kind=="cyan" and 1 or (kind=="gold" and 2 or 3)
                if quality.avatarDistance<=48 then n=math.min(n,2) end
                if not motion then n=1 end
                while #e.parts>n do pool:release(table.remove(e.parts)) end
                while #e.parts<n do
                    local p=pool:acquire("Orb ornament",colors[kind],.20,orb.Position)
                    if not p then break end
                    table.insert(e.parts,p)
                end
                local spin=motion and t*(kind=="purple" and 1.8 or 2.6) or 0
                for i,p in ipairs(e.parts) do
                    local a=spin+(i-1)*math.pi*2/n
                    local radius=orb.Size.X*.73
                    local offset=Vector3.new(math.cos(a)*radius,kind=="cyan" and .35 or math.sin(a*2)*.35,math.sin(a)*radius)
                    p.Shape=kind=="cyan" and Enum.PartType.Ball or Enum.PartType.Block
                    p.Size=kind=="cyan" and Vector3.new(.16,.16,.16) or (kind=="gold" and Vector3.new(.12,.30,.12) or Vector3.new(.18,.36,.18))
                    p.CFrame=CFrame.new(orb.Position+offset)*CFrame.Angles(a*.6,a,math.pi/4)
                    p.Transparency=.25
                end
            end
        end
        for orb,e in pairs(entries) do
            if not alive[orb] then for _,p in ipairs(e.parts) do pool:release(p) end; entries[orb]=nil end
        end
    end
    return self
end
return A
