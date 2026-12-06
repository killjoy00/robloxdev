local R=require(game:GetService("ReplicatedStorage").Shared.Rules)
local S=require(game:GetService("ReplicatedStorage").Shared.Season)
local B={}
local active={}
local generation=0
local C=Color3.fromRGB
local poses={}
local function rest(m)
    local offsets=poses[m]
    if not offsets then return end
    for n,cf in pairs(offsets) do m[n].CFrame=m:GetPivot()*cf end
end
local function gesture(m,success,amount)
    local offsets=poses[m];if not offsets then return end
    rest(m)
    for i=1,2 do
        local name="Arm"..i
        m[name].CFrame=m:GetPivot()*offsets[name]*CFrame.Angles(success and -.75*amount or .28*amount,0,(i==1 and 1 or -1)*(success and 1.25 or .35)*amount)
    end
end
local function block(m,name,size,offset,color)
    local p=Instance.new("Part")
    p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
    p.Size=size;p.CFrame=CFrame.new(offset);p.Color=color;p.Material=Enum.Material.SmoothPlastic
    p.Parent=m;return p
end
function B.clear()
    generation+=1
    for _,m in pairs(active) do m:Destroy() end
    table.clear(active);table.clear(poses)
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
        for j,x in ipairs({-1.1,1.1}) do block(m,"Arm"..j,Vector3.new(.45,1.45,.55),Vector3.new(x,2.55,0),col) end
        for j,x in ipairs({-.48,.48}) do block(m,"Boot"..j,Vector3.new(.68,1.35,.75),Vector3.new(x,.92,0),C(40,52,79)) end
        block(m,"Badge",Vector3.new(.8,.38,.10),Vector3.new(0,2.8,-.56),C(255,220,110))
        local label=Instance.new("BillboardGui");label.Adornee=head;label.Size=UDim2.fromOffset(126,45);label.StudsOffset=Vector3.new(0,1.1,0)
        label.MaxDistance=60;label.LightInfluence=0;label.Parent=head
        local t=Instance.new("TextLabel");t.Size=UDim2.fromScale(1,1);t.BackgroundTransparency=.22;t.BackgroundColor3=C(20,27,43);t.TextColor3=Color3.new(1,1,1);t.TextScaled=true;t.Font=Enum.Font.GothamBold;t.Text=bot.name.." • AI\n"..bot.personality;t.Parent=label
        local h=Instance.new("Highlight");h.Name="Reveal";h.Adornee=m;h.FillTransparency=.85;h.OutlineTransparency=.25;h.Enabled=false;h.Parent=m
        m.Parent=workspace;active[bot.id]=m
        poses[m]={}
        for _,n in ipairs({"Arm1","Arm2","Boot1","Boot2"}) do poses[m][n]=m:GetPivot():ToObjectSpace(m[n].CFrame) end
        m:PivotTo(CFrame.new((i-2)*2.6,2.6,3))
    end
end
function B.reset(ids)
    generation+=1
    local slot=0
    for _,id in ipairs(ids) do
        local m=active[id]
        if m then
            slot+=1;m.Reveal.Enabled=false;rest(m)
            m:PivotTo(CFrame.new((slot-2)*2.5,2.6,3))
        end
    end
end
local function destination(i,choice)
    local target=R.Zones[choice]
    return Vector3.new(target[1]+(i-2)*2.2,3.15,target[2])
end
function B.choose(q,ids,rng,duration)
    local token=generation
    local choices=S.botChoices(ids,q.tier,q.correct,rng)
    for i,bot in ipairs(S.Bots) do
        local choice=choices[bot.id]
        if choice then
            local delay,travel=S.botTiming(bot,duration,rng)
            local dest=destination(i,choice)
            task.delay(math.max(.2,delay),function()
                local m=active[bot.id]
                if not m or generation~=token then return end
                local start=m:GetPivot().Position
                local elapsed=0
                local base={}
                for _,n in ipairs({"Arm1","Arm2","Boot1","Boot2"}) do base[n]=m:GetPivot():ToObjectSpace(m[n].CFrame) end
                while generation==token and m.Parent and elapsed<travel do
                    local a=math.min(1,elapsed/travel)
                    local pos=start:Lerp(dest,a)+Vector3.new(0,math.abs(math.sin(a*math.pi*7))*.22,0)
                    local facing=Vector3.new(dest.X,pos.Y,dest.Z)-pos
                    m:PivotTo(facing.Magnitude>.05 and CFrame.lookAt(pos,pos+facing) or CFrame.new(pos))
                    for j,n in ipairs({"Arm1","Arm2","Boot1","Boot2"}) do
                        m[n].CFrame=m:GetPivot()*base[n]*CFrame.Angles(math.sin(a*math.pi*9)*(j%2==0 and .45 or -.45),0,0)
                    end
                    elapsed+=task.wait(.06)
                end
                if generation==token and m.Parent then
                    m:PivotTo(CFrame.new(dest))
                    for n,cf in pairs(base) do m[n].CFrame=m:GetPivot()*cf end
                end
            end)
        end
    end
    return choices
end
function B.reveal(choices,correct)
    generation+=1
    local serial=generation
    for i,bot in ipairs(S.Bots) do
        local choice=choices[bot.id]
        local m=active[bot.id]
        if m and choice then
            -- Even a stalled movement task must display the actual locked choice.
            local dest=destination(i,choice)
            if (m:GetPivot().Position-dest).Magnitude>.05 then m:PivotTo(CFrame.new(dest));rest(m) end
            m.Reveal.Enabled=true;m.Reveal.FillColor=choice==correct and C(86,244,159) or C(255,119,130);m.Reveal.OutlineColor=m.Reveal.FillColor
            task.spawn(function()
                local origin=m:GetPivot()
                local good=choice==correct
                for t=1,18 do
                    if generation~=serial or not m.Parent then return end
                    local a=math.sin(t/18*math.pi)
                    m:PivotTo(origin+Vector3.new(0,good and math.abs(math.sin(t/18*math.pi*3))*.65 or 0,0))
                    gesture(m,good,a);task.wait(.055)
                end
                if generation==serial and m.Parent then m:PivotTo(origin);rest(m) end
            end)
        end
    end
end
function B.eliminate(id)
    local m=active[id];if m then m:PivotTo(CFrame.new(36,3,34));m.Reveal.Enabled=false end
end
function B.podium(id,pos,won)
    local m=active[id]
    if m then
        m:PivotTo(CFrame.lookAt(pos,pos+Vector3.new(0,0,-1)))
        m.Reveal.Enabled=won;m.Reveal.FillColor=C(255,220,110);m.Reveal.OutlineColor=C(255,220,110)
        gesture(m,won,won and 1 or .35)
    end
end
return B
