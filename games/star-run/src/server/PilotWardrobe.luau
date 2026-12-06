-- Avatar-safe, server-replicated identity. No edits to the user's Roblox
-- avatar inventory, clothing, body scale or collision. Only our own welded trim.
local RS=game:GetService("ReplicatedStorage")
local I=require(RS:WaitForChild("Shared"):WaitForChild("PilotIdentity"))
local W={}
local function tint(slot,id)
    local spec=I.BySlot[slot][id]
    return spec and spec.color and Color3.fromRGB(table.unpack(spec.color))
end
local function accessory(folder,base,name,size,offset,c,material,transparency)
    local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=base.CFrame*offset;p.Color=c;p.Material=material or Enum.Material.SmoothPlastic
    p.Transparency=transparency or 0;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Massless=true;p.CastShadow=false;p.Parent=folder
    local weld=Instance.new("WeldConstraint");weld.Part0=base;weld.Part1=p;weld.Parent=p
    return p
end
local function sign(parent,head,title,subtitle)
    local g=Instance.new("BillboardGui");g.Name="StarportIdentity";g.Adornee=head;g.Size=UDim2.fromOffset(206,48);g.StudsOffsetWorldSpace=Vector3.new(0,2.6,0);g.MaxDistance=14;g.AlwaysOnTop=false;g.LightInfluence=0;g.Parent=parent
    local plate=Instance.new("Frame");plate.Size=UDim2.fromScale(1,1);plate.BackgroundColor3=Color3.fromRGB(12,22,37);plate.BackgroundTransparency=.08;plate.BorderSizePixel=0;plate.Parent=g
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,6);corner.Parent=plate
    for i,line in ipairs({title,subtitle}) do
        local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,.48);l.Position=UDim2.fromScale(0,(i-1)*.49);l.Text=line;l.BackgroundTransparency=1;l.TextColor3=i==1 and Color3.fromRGB(192,236,255) or Color3.fromRGB(224,235,246);l.TextStrokeTransparency=1;l.Font=i==1 and Enum.Font.SourceSansBold or Enum.Font.SourceSans;l.TextScaled=false;l.TextSize=i==1 and 17 or 15;l.TextTruncate=Enum.TextTruncate.AtEnd;l.TextWrapped=false;l.Parent=plate
    end
    return g
end
function W.apply(player,identity)
    local char=player.Character;if not char or not char.Parent or not identity then return end
    local head=char:FindFirstChild("Head");local torso=char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    if not head or not head:IsA("BasePart") or not torso or not torso:IsA("BasePart") then return end
    local parts={}
    for _,k in ipairs({"callsign","title","uniform","helmet","badge"}) do table.insert(parts,identity[k]) end
    local key=table.concat(parts,":")
    local old=char:FindFirstChild("StarportWardrobe")
    if old and old:GetAttribute("Selection")==key then return end
    if old then old:Destroy() end
    local folder=Instance.new("Folder");folder.Name="StarportWardrobe";folder:SetAttribute("Selection",key);folder.Parent=char
    local uniform=tint("uniform",identity.uniform)
    local visor=tint("helmet",identity.helmet)
    local badge=tint("badge",identity.badge)
    local scale=math.clamp(torso.Size.X/2,.5,1.5)
    if uniform then
        accessory(folder,torso,"Flight harness",Vector3.new(1.2,1.08,.28)*scale,CFrame.new(0,-.05*scale,torso.Size.Z/2+.12*scale),uniform,Enum.Material.Metal)
        accessory(folder,torso,"Harness light",Vector3.new(.85,.14,.08)*scale,CFrame.new(0,.24*scale,torso.Size.Z/2+.27*scale),uniform:Lerp(Color3.new(1,1,1),.45),Enum.Material.Neon)
        for _,side in ipairs({-1,1}) do
            accessory(folder,torso,"Flight shoulder strap",Vector3.new(.18,.8,.10)*scale,CFrame.new(side*.38*scale,0,-torso.Size.Z/2-.045*scale)*CFrame.Angles(0,0,side*.13),uniform,Enum.Material.SmoothPlastic)
        end
    end
    if visor then
        local sx=math.clamp(head.Size.X,1,3)
        local sy=math.clamp(head.Size.Y,1,3)
        local mask=accessory(folder,head,"Flight visor",Vector3.new(sx*.82,sy*.28,.17),CFrame.new(0,sy*.07,-head.Size.Z/2-.09),visor,Enum.Material.Glass,.39);mask.Reflectance=.1
        for _,side in ipairs({-1,1}) do accessory(folder,head,"Visor comms",Vector3.new(.17,sy*.34,.38),CFrame.new(side*(sx*.5+.04),sy*.07,-head.Size.Z*.23),visor,Enum.Material.Metal) end
    end
    if badge then accessory(folder,torso,"Flight insignia",Vector3.new(.36,.30,.07)*scale,CFrame.new(-.27*scale,.22*scale,-torso.Size.Z/2-.085),badge,Enum.Material.Neon) end
    local call=I.BySlot.callsign[identity.callsign]
    local title=I.BySlot.title[identity.title]
    local label=identity.callsign~="none" and call.name or player.DisplayName
    sign(folder,head,label,title.name)
end
function W.emote(player,identity)
    local char=player.Character;local head=char and char:FindFirstChild("Head")
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local spec=identity and I.BySlot.emote[identity.emote]
    if not head or not hum or hum.Health<=0 or not spec then return false end
    local previous=char:FindFirstChild("StarportEmote")
    if previous then previous:Destroy() end
    local holder=Instance.new("Folder");holder.Name="StarportEmote";holder.Parent=char
    local g=sign(holder,head,spec.symbol,"");g.StudsOffsetWorldSpace=Vector3.new(0,4.4,0);g.MaxDistance=45
    task.spawn(function() pcall(function() hum:PlayEmote(spec.animation) end) end)
    task.delay(2.7,function() if holder.Parent then holder:Destroy() end end)
    return true
end
return W
