local R=require(game:GetService("ReplicatedStorage").Shared.Rules)
local S=require(game:GetService("ReplicatedStorage").Shared.Season)
local B={}
local active={}
local generation=0
local C=Color3.fromRGB
local function block(m,name,size,offset,color)
    local p=Instance.new("Part")
    p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
    p.Size=size;p.CFrame=CFrame.new(offset);p.Color=color;p.Material=Enum.Material.SmoothPlastic
    p.Parent=m;return p
end
function B.clear()
    generation+=1
    for _,m in pairs(active) do m:Destroy() end
    table.clear(active)
end
function B.spawn()
    B.clear()
    for i,bot in ipairs(S.Bots) do
        local m=Instance.new("Model");m.Name=bot.name.." (AI)"
        local col=C(bot.color[1],bot.color[2],bot.color[3])
        local root=block(m,"Torso",Vector3.new(1.8,1.8,1),Vector3.new(0,2.6,0),col)
        m.PrimaryPart=root
        local head=block(m,"Head",Vector3.new(1.65,1.3,1.15),Vector3.new(0,4.2,0),C(35,44,68))
        block(m,"Face",Vector3.new(1.4,.8,.09),Vector3.new(0,4.23,-.61),C(115,236,218)).Material=Enum.Material.Neon
        for _,x in ipairs({-.37,.37}) do block(m,"Eye",Vector3.new(.19,.24,.04),Vector3.new(x,4.3,-.67),C(19,36,57)) end
        for _,x in ipairs({-1.1,1.1}) do block(m,"Arm",Vector3.new(.45,1.45,.55),Vector3.new(x,2.55,0),col) end
        for _,x in ipairs({-.48,.48}) do block(m,"Boot",Vector3.new(.68,1.35,.75),Vector3.new(x,.92,0),C(40,52,79)) end
        local label=Instance.new("BillboardGui");label.Adornee=head;label.Size=UDim2.fromOffset(100,40);label.StudsOffset=Vector3.new(0,1.1,0)
        label.MaxDistance=60;label.LightInfluence=0;label.Parent=head
        local t=Instance.new("TextLabel");t.Size=UDim2.fromScale(1,1);t.BackgroundTransparency=.22;t.BackgroundColor3=C(20,27,43);t.TextColor3=Color3.new(1,1,1);t.TextScaled=true;t.Font=Enum.Font.GothamBold;t.Text=bot.name.." • AI";t.Parent=label
        local h=Instance.new("Highlight");h.Name="Reveal";h.Adornee=m;h.FillTransparency=.85;h.OutlineTransparency=.25;h.Enabled=false;h.Parent=m
        m.Parent=workspace;active[bot.id]=m
        m:PivotTo(CFrame.new((i-2)*2.6,2.6,3))
    end
end
function B.reset(ids)
    generation+=1
    for i,id in ipairs(ids) do
        local m=active[id]
        if m then
            m.Reveal.Enabled=false
            m:PivotTo(CFrame.new((i-2)*2.5,2.6,3))
        end
    end
end
function B.choose(q,ids,rng,duration)
    local token=generation
    local choices={}
    for i,bot in ipairs(S.Bots) do
        if table.find(ids,bot.id) then
            local choice=S.botChoice(bot,q.tier,q.correct,rng);choices[bot.id]=choice
            local target=R.Zones[choice]
            local delay=math.min(duration-2.2,2+rng:NextNumber()*math.max(1,duration-5))
            task.delay(math.max(.2,delay),function()
                local m=active[bot.id]
                if not m or generation~=token then return end
                local start=m:GetPivot().Position
                local dest=Vector3.new(target[1]+(i-2)*2.2,3.15,target[2])
                local elapsed=0
                while generation==token and m.Parent and elapsed<1.3 do
                    local a=math.min(1,elapsed/1.3)
                    local pos=start:Lerp(dest,a)+Vector3.new(0,math.abs(math.sin(a*math.pi*7))*.22,0)
                    local facing=Vector3.new(dest.X,pos.Y,dest.Z)-pos
                    m:PivotTo(facing.Magnitude>.05 and CFrame.lookAt(pos,pos+facing) or CFrame.new(pos))
                    elapsed+=task.wait(.06)
                end
                if generation==token and m.Parent then m:PivotTo(CFrame.new(dest)) end
            end)
        end
    end
    return choices
end
function B.reveal(choices,correct)
    generation+=1
    for id,choice in pairs(choices) do
        local m=active[id]
        if m then m.Reveal.Enabled=true;m.Reveal.FillColor=choice==correct and C(86,244,159) or C(255,119,130);m.Reveal.OutlineColor=m.Reveal.FillColor end
    end
end
return B
