-- All cosmetics are server-owned and non-interactive. Never replace a player's
-- Roblox head, body, clothing, accessories, movement, or animation controller.
local Players=game:GetService("Players")
local Style=require(game:GetService("ReplicatedStorage").Shared.ContestantStyle)
local C={}
local sessions={}
local green=Color3.fromRGB(99,255,166)
local gold=Color3.fromRGB(255,221,120)
local muted=Color3.fromRGB(202,210,228)
local white=Color3.fromRGB(245,247,255)
local function rgb(v) return Color3.fromRGB(v[1],v[2],v[3]) end
local function corner(parent,r)
    local x=Instance.new("UICorner");x.CornerRadius=UDim.new(0,r);x.Parent=parent
end
local function label(parent,name,text,size,pos,font,color)
    local l=Instance.new("TextLabel")
    l.Name=name;l.BackgroundTransparency=1;l.Text=text;l.Size=size;l.Position=pos
    l.TextColor3=color;l.Font=font;l.TextScaled=true;l.TextWrapped=true
    l.Parent=parent
    return l
end
local function ornament(folder,body,name,size,offset,color,material)
    local p=Instance.new("Part")
    p.Name=name;p.Size=size;p.CFrame=body.CFrame*offset
    p.Color=color;p.Material=material or Enum.Material.SmoothPlastic
    p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Massless=true
    p.CastShadow=false;p.RootPriority=-127;p.Anchored=false
    -- Weld before parenting the assembly, so loose parts never enter the world.
    local weld=Instance.new("WeldConstraint");weld.Part0=body;weld.Part1=p;weld.Parent=p
    p.Parent=folder
    return p
end
local function makeBib(folder,torso,front,base,accent)
    local d=torso.Size
    local z=(d.Z/2+.085)*(front and -1 or 1)
    local bib=ornament(folder,torso,front and "Front jersey" or "Back jersey",
        Vector3.new(d.X*.83,d.Y*.68,.15),CFrame.new(0,d.Y*.02,z),base)
    local gui=Instance.new("SurfaceGui")
    gui.Name="Broadcast badge";gui.Face=front and Enum.NormalId.Front or Enum.NormalId.Back
    gui.CanvasSize=Vector2.new(240,190);gui.LightInfluence=0;gui.Parent=bib
    local face=Instance.new("Frame")
    face.Size=UDim2.fromScale(1,1);face.BackgroundColor3=base;face.BorderSizePixel=0;face.Parent=gui;corner(face,18)
    local edge=Instance.new("UIStroke");edge.Color=accent;edge.Thickness=8;edge.Parent=face
    local top=Instance.new("Frame");top.Size=UDim2.fromScale(.82,.075);top.Position=UDim2.fromScale(.09,.08)
    top.BackgroundColor3=accent;top.BorderSizePixel=0;top.Parent=face;corner(top,8)
    label(face,"Logo","EZ",UDim2.fromScale(.9,.52),UDim2.fromScale(.05,.17),Enum.Font.GothamBlack,white)
    label(face,"Subtitle",front and "TRIVIA" or "SHOWDOWN",UDim2.fromScale(.92,.19),UDim2.fromScale(.04,.72),Enum.Font.GothamBold,accent)
end
local function apply(session)
    local kit=session.kit
    if not kit or not kit.folder.Parent then return end
    local text,tone=Style.badge(session.kind,session.score,session.earned)
    if session.kind=="idle" and (not session.score or session.score.streak<3) then
        text="LV "..tostring(session.player:GetAttribute("TriviaLevel") or 1).." / "..string.upper(session.player:GetAttribute("TriviaTitle") or "Rookie")
        if session.player:GetAttribute("TriviaOwned_vip")==true then text="VIP  •  "..text end
    end
    local color=({gold=gold,green=green,muted=muted,accent=kit.accent})[tone]
    kit.status.Text=text;kit.status.TextColor3=color
    kit.edge.Color=color
    kit.highlight.Enabled=session.kind=="correct" or session.kind=="tieCorrect" or session.kind=="champion"
    kit.highlight.FillColor=color;kit.highlight.OutlineColor=color
    kit.highlight.FillTransparency=session.kind=="champion" and .8 or .91
    kit.sparkles.Color=ColorSequence.new(color)
    kit.sparkles.Speed=NumberRange.new(2,5)
    kit.sparkles.Enabled=kit.highlight.Enabled
    kit.crown.Visible=session.kind=="champion"
end
local function teamColor(team)
    return team==1 and Color3.fromRGB(246,87,109) or team==2 and Color3.fromRGB(67,160,255) or nil
end
local function addPrizes(folder,player,head,torso,char)
    local root=char:FindFirstChild("HumanoidRootPart")
    local style=player:GetAttribute("TriviaTrail")
    if root then
        for _,n in ipairs({"TriviaTrailStart","TriviaTrailEnd"}) do
            local old=root:FindFirstChild(n);if old then old:Destroy() end
        end
        if style=="starTrail" or style=="cometTrail" or style=="electricMint" or style=="pinkPulse" then
            local a=Instance.new("Attachment");a.Name="TriviaTrailStart";a.Position=Vector3.new(0,-.55,.32);a.Parent=root
            local b=Instance.new("Attachment");b.Name="TriviaTrailEnd";b.Position=Vector3.new(0,-1.05,.32);b.Parent=root
            local trail=Instance.new("Trail");trail.Name="Prize trail";trail.Attachment0=a;trail.Attachment1=b
            trail.Color=style=="starTrail" and ColorSequence.new(gold,Color3.fromRGB(189,135,255)) or ColorSequence.new(Color3.fromRGB(82,229,255),Color3.fromRGB(70,103,255))
            if style=="electricMint" then trail.Color=ColorSequence.new(Color3.fromRGB(82,255,184),Color3.fromRGB(232,255,242))
            elseif style=="pinkPulse" then trail.Color=ColorSequence.new(Color3.fromRGB(255,89,185),Color3.fromRGB(209,127,255)) end
            trail.Lifetime=.30;trail.MinLength=.16;trail.LightEmission=.7;trail.FaceCamera=true
            trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.22),NumberSequenceKeypoint.new(1,1)})
            trail.WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,.8),NumberSequenceKeypoint.new(1,0)})
            trail.Parent=folder
        end
    end
    local pet=player:GetAttribute("TriviaPet")
    if pet=="pixelPup" or pet=="orbitBot" then
        local offset=CFrame.new(torso.Size.X*.5+1.02,torso.Size.Y*.4,.22)
        local color=pet=="pixelPup" and Color3.fromRGB(250,157,116) or Color3.fromRGB(96,195,244)
        local body=ornament(folder,torso,"Animated companion",Vector3.new(.78,.78,.67),offset,color);body.Shape=Enum.PartType.Ball
        local anim={}
        local function feature(name,size,cf,hue)
            local part=ornament(folder,body,name,size,cf,hue,Enum.Material.SmoothPlastic)
            return part
        end
        for _,dx in ipairs({-.16,.16}) do
            local eye=feature("Companion eye",Vector3.new(.10,.16,.08),CFrame.new(dx,.06,-.33),Color3.fromRGB(24,30,52));table.insert(anim,eye)
        end
        if pet=="pixelPup" then
            for _,dx in ipairs({-.30,.30}) do feature("Pup ear",Vector3.new(.25,.42,.22),CFrame.new(dx,.36,0)*CFrame.Angles(0,0,dx),Color3.fromRGB(135,73,67)) end
            feature("Pup nose",Vector3.new(.17,.12,.13),CFrame.new(0,-.11,-.38),Color3.fromRGB(65,35,52))
        else
            feature("Orbit antenna",Vector3.new(.10,.28,.10),CFrame.new(0,.48,0),gold)
            feature("Orbit signal",Vector3.new(.22,.22,.22),CFrame.new(0,.64,0),Color3.fromRGB(95,255,196))
            for _,dx in ipairs({-.49,.49}) do feature("Orbit wing",Vector3.new(.35,.14,.35),CFrame.new(dx,-.05,0),gold) end
        end
        task.spawn(function()
            while folder.Parent and body.Parent do
                task.wait(3.1)
                if not folder.Parent or not body.Parent then break end
                for _,eye in ipairs(anim) do if eye.Parent then eye.Size=Vector3.new(.10,.025,.08) end end
                task.wait(.13)
                for _,eye in ipairs(anim) do if eye.Parent then eye.Size=Vector3.new(.10,.16,.08) end end
                -- Rotate the entire welded companion about its torso attachment without changing collision.
                local weld=body:FindFirstChildOfClass("WeldConstraint")
                if weld then
                    local joint=Instance.new("Weld");joint.Part0=torso;joint.Part1=body;joint.C0=offset;joint.Parent=body;weld:Destroy()
                    local Tween=game:GetService("TweenService")
                    Tween:Create(joint,TweenInfo.new(.6,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,1,true),{C0=offset*CFrame.new(0,.15,0)*CFrame.Angles(0,.22,0)}):Play()
                else
                    local joint=body:FindFirstChildOfClass("Weld")
                    if joint then game:GetService("TweenService"):Create(joint,TweenInfo.new(.6,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,1,true),{C0=offset*CFrame.new(0,.15,0)*CFrame.Angles(0,-.22,0)}):Play() end
                end
            end
        end)
    elseif pet=="quizBot" or pet=="starPet" then
        local x=torso.Size.X*.5+1.05
        local bodyColor=pet=="quizBot" and Color3.fromRGB(122,83,177) or gold
        local offset=CFrame.new(x,torso.Size.Y*.4,.25)
        local p=ornament(folder,torso,"Prize companion",Vector3.new(.78,.78,.63),offset,bodyColor)
        p.Shape=Enum.PartType.Ball
        if pet=="quizBot" then
            ornament(folder,torso,"Companion face",Vector3.new(.58,.42,.10),offset*CFrame.new(0,.035,-.31),Color3.fromRGB(23,37,63))
            for _,dx in ipairs({-.15,.15}) do ornament(folder,torso,"Companion eye",Vector3.new(.10,.13,.06),offset*CFrame.new(dx,.08,-.38),Color3.fromRGB(107,239,210),Enum.Material.Neon) end
            ornament(folder,torso,"Companion antenna",Vector3.new(.10,.29,.10),offset*CFrame.new(0,.48,0),gold)
        else
            for i=1,5 do
                local a=i*math.pi*2/5
                ornament(folder,torso,"Sprite ray",Vector3.new(.20,.40,.20),offset*CFrame.new(math.sin(a)*.42,math.cos(a)*.42,0)*CFrame.Angles(0,0,-a),gold,Enum.Material.Neon)
            end
            for _,dx in ipairs({-.14,.14}) do ornament(folder,torso,"Sprite eye",Vector3.new(.09,.13,.06),offset*CFrame.new(dx,.06,-.32),Color3.fromRGB(47,33,59)) end
        end
    end
end
local function attach(session,char)
    if session.player.Character~=char then return end
    local hum=char:FindFirstChildOfClass("Humanoid")
    local head=char:FindFirstChild("Head")
    local torso=char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    if not hum or not head or not head:IsA("BasePart") or not torso or not torso:IsA("BasePart") then return end
    local previous=char:FindFirstChild("EZTriviaContestant")
    if previous then previous:Destroy() end
    local folder=Instance.new("Folder");folder.Name="EZTriviaContestant";folder.Parent=char
    local palette=Style.palette(session.player.UserId,session.player:GetAttribute("TriviaOutfit"))
    local base,accent=rgb(palette.base),rgb(palette.accent)
    local team=session.player:GetAttribute("TriviaTeam")
    local teamTint=teamColor(team)
    if teamTint then accent=teamTint end
    -- The R6 and R15 torso panels scale to actual body geometry. No asset uploads.
    makeBib(folder,torso,true,base,accent)
    makeBib(folder,torso,false,base,accent)
    local accessory=session.player:GetAttribute("TriviaAccessory")
    if accessory=="medal" or accessory=="leagueMedal" or accessory=="backstagePass" or accessory=="flagMedal" then
        ornament(folder,torso,"Medal",Vector3.new(.38,accessory=="backstagePass" and .64 or .44,.12),CFrame.new(0,torso.Size.Y*.25,-torso.Size.Z/2-.2),accessory=="backstagePass" and Color3.fromRGB(95,230,197) or accessory=="flagMedal" and Color3.fromRGB(100,165,255) or gold,Enum.Material.Metal)
    elseif accessory=="antenna" then
        ornament(folder,head,"Antenna",Vector3.new(.12,.65,.12),CFrame.new(0,head.Size.Y/2+.32,0),accent)
        ornament(folder,head,"Antenna light",Vector3.new(.3,.3,.3),CFrame.new(0,head.Size.Y/2+.72,0),accent,Enum.Material.Neon)
    elseif accessory=="halo" or accessory=="crown" or accessory=="streakHalo" or accessory=="vaultHalo" or accessory=="arcadeHalo" then
        for i=1,8 do
            local a=i*math.pi/4;local radius=head.Size.X*.58
            ornament(folder,head,"Crown trim",Vector3.new(.28,accessory=="crown" and .35 or .12,.28),CFrame.new(math.cos(a)*radius,head.Size.Y/2+.22,math.sin(a)*radius),accessory=="arcadeHalo" and (i%2==0 and Color3.fromRGB(101,169,255) or Color3.fromRGB(245,113,166)) or gold,Enum.Material.Neon)
        end
    elseif accessory=="seasonVisor" then
        ornament(folder,head,"Season visor",Vector3.new(head.Size.X*.83,head.Size.Y*.30,.12),CFrame.new(0,head.Size.Y*.16,-head.Size.Z/2-.09),Color3.fromRGB(107,232,211),Enum.Material.Neon)
    elseif accessory=="starpack" then
        ornament(folder,torso,"Star pack",Vector3.new(torso.Size.X*.70,torso.Size.Y*.75,.45),CFrame.new(0,0,torso.Size.Z/2+.4),accent)
        ornament(folder,torso,"Star core",Vector3.new(.48,.48,.13),CFrame.new(0,0,torso.Size.Z/2+.68),gold,Enum.Material.Neon)
    end
    for _,names in ipairs({{"LeftUpperArm","Left Arm"},{"RightUpperArm","Right Arm"}}) do
        local arm=char:FindFirstChild(names[1]) or char:FindFirstChild(names[2])
        if arm and arm:IsA("BasePart") then
            local d=arm.Size
            ornament(folder,arm,"Varsity sleeve band",Vector3.new(d.X+.1,d.Y*.25,d.Z+.1),CFrame.new(0,d.Y*.18,0),base)
            ornament(folder,arm,"Sleeve piping",Vector3.new(d.X+.13,d.Y*.065,d.Z+.13),CFrame.new(0,d.Y*.09,0),accent)
        end
    end
    addPrizes(folder,session.player,head,torso,char)
    local nameplate=Instance.new("BillboardGui")
    nameplate.Name="Contestant nameplate";nameplate.Adornee=head
    nameplate.Size=UDim2.fromOffset(168,48);nameplate.StudsOffset=Vector3.new(0,head.Size.Y*.5+1.0,0)
    nameplate.MaxDistance=55;nameplate.AlwaysOnTop=false;nameplate.LightInfluence=0;nameplate.Parent=folder
    local panel=Instance.new("Frame")
    panel.Size=UDim2.fromScale(.96,.9);panel.Position=UDim2.fromScale(.02,.05)
    panel.BackgroundColor3=Color3.fromRGB(21,25,44);panel.BackgroundTransparency=.1
    panel.BorderSizePixel=0;panel.Parent=nameplate;corner(panel,10)
    local edge=Instance.new("UIStroke");edge.Color=accent;edge.Thickness=2;edge.Parent=panel
    label(panel,"Player",(teamTint and (team==1 and "RED  /  " or "BLUE  /  ") or "")..session.player.DisplayName,UDim2.fromScale(.92,.48),UDim2.fromScale(.04,.03),Enum.Font.GothamBold,white)
    local status=label(panel,"Status","CONTESTANT",UDim2.fromScale(.92,.39),UDim2.fromScale(.04,.53),Enum.Font.GothamBold,accent)
    local crownGui=Instance.new("BillboardGui")
    crownGui.Name="Champion crown";crownGui.Adornee=head;crownGui.Size=UDim2.fromOffset(54,44)
    crownGui.StudsOffset=Vector3.new(0,head.Size.Y*.5+2.45,0);crownGui.MaxDistance=75
    crownGui.LightInfluence=0;crownGui.Parent=folder
    local crown=label(crownGui,"Crown","★",UDim2.fromScale(1,1),UDim2.fromScale(0,0),Enum.Font.GothamBlack,gold)
    crown.TextStrokeTransparency=.35;crown.Visible=false
    local highlight=Instance.new("Highlight")
    highlight.Name="Reveal glow";highlight.Adornee=char;highlight.DepthMode=Enum.HighlightDepthMode.Occluded
    highlight.OutlineTransparency=.18;highlight.Enabled=false;highlight.Parent=folder
    local sparkles=Instance.new("ParticleEmitter")
    sparkles.Name="Celebration";sparkles.Enabled=false;sparkles.Rate=12
    sparkles.Lifetime=NumberRange.new(.35,.85);sparkles.Speed=NumberRange.new(2,5)
    sparkles.SpreadAngle=Vector2.new(180,180);sparkles.LightEmission=.75
    sparkles.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.24),NumberSequenceKeypoint.new(1,0)})
    -- Attachment is on the head, but particles never change collision or scoring.
    local emitterPoint=Instance.new("Attachment");emitterPoint.Name="ShowdownSparkles"
    emitterPoint.Position=Vector3.new(0,head.Size.Y*.5,0)
    local old=head:FindFirstChild(emitterPoint.Name);if old then old:Destroy() end
    emitterPoint.Parent=head;sparkles.Parent=emitterPoint
    hum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
    session.kit={folder=folder,status=status,edge=edge,highlight=highlight,sparkles=sparkles,crown=crown,accent=accent}
    apply(session)
end
function C.bind(player)
    if sessions[player] then return end
    local session={player=player,kind="idle",connections={}}
    sessions[player]=session
    local function onCharacter(char)
        session.kit=nil
        task.spawn(function()
            char:WaitForChild("Humanoid",10);char:WaitForChild("Head",10)
            if sessions[player]~=session or player.Character~=char then return end
            attach(session,char)
        end)
    end
    table.insert(session.connections,player.CharacterAdded:Connect(onCharacter))
    table.insert(session.connections,player.CharacterAppearanceLoaded:Connect(function(char)
        if sessions[player]==session and player.Character==char then attach(session,char) end
    end))
    table.insert(session.connections,player:GetAttributeChangedSignal("TriviaOutfit"):Connect(function()
        if player.Character then attach(session,player.Character) end
    end))
    for _,attr in ipairs({"TriviaAccessory","TriviaTeam","TriviaTrail","TriviaPet"}) do
        table.insert(session.connections,player:GetAttributeChangedSignal(attr):Connect(function() if player.Character then attach(session,player.Character) end end))
    end
    table.insert(session.connections,player:GetAttributeChangedSignal("TriviaLevel"):Connect(function() apply(session) end))
    table.insert(session.connections,player:GetAttributeChangedSignal("TriviaTitle"):Connect(function() apply(session) end))
    table.insert(session.connections,player:GetAttributeChangedSignal("TriviaOwned_vip"):Connect(function() apply(session) end))
    if player.Character then onCharacter(player.Character) end
end
function C.update(player,kind,score,earned)
    local session=sessions[player]
    if not session then return end
    session.kind=kind;session.score=score;session.earned=earned
    apply(session)
    -- Emotes occur after server answer lock, never during active movement/scoring.
    if (kind=="correct" or kind=="tieCorrect") and session.kit then
        session.kit.sparkles:Emit(kind=="tieCorrect" and 16 or 9)
        if kind=="tieCorrect" or (score and score.streak>=3) then
            local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            if hum then task.spawn(function() pcall(function() hum:PlayEmote("cheer") end) end) end
        end
    elseif kind=="miss" and session.kit then
        local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if hum then task.spawn(function() pcall(function() hum:PlayEmote("shrug") end) end) end
    end
end
function C.react(player,id)
    local char=player.Character
    local head=char and char:FindFirstChild("Head")
    if not head then return end
    local old=head:FindFirstChild("TriviaReaction");if old then old:Destroy() end
    local words={wave="HELLO!",cheer="LET’S GO!",star="★"}
    local b=Instance.new("BillboardGui");b.Name="TriviaReaction";b.Adornee=head;b.Size=UDim2.fromOffset(100,40)
    b.StudsOffset=Vector3.new(0,head.Size.Y/2+2.7,0);b.MaxDistance=65;b.LightInfluence=0;b.Parent=head
    local t=label(b,"Reaction",words[id] or "★",UDim2.fromScale(1,1),UDim2.fromScale(0,0),Enum.Font.GothamBlack,gold)
    t.TextStrokeTransparency=.25
    local h=char:FindFirstChildOfClass("Humanoid")
    if h and (id=="wave" or id=="cheer") then pcall(function() h:PlayEmote(id) end) end
    if id=="star" then
        local point=head:FindFirstChild("ShowdownSparkles")
        local emitter=point and point:FindFirstChild("Celebration")
        if emitter then emitter:Emit(18) end
    end
    task.delay(2,function() if b.Parent then b:Destroy() end end)
end
function C.victory(player)
    local session=sessions[player]
    local kit=session and session.kit
    if not kit then return end
    local mode=player:GetAttribute("TriviaVictory") or "sparkles"
    local emitter=kit.sparkles
    if mode=="aurora" then
        emitter.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(95,255,214)),ColorSequenceKeypoint.new(.5,Color3.fromRGB(152,133,255)),ColorSequenceKeypoint.new(1,gold)})
        emitter:Emit(45)
    elseif mode=="fountain" then emitter.Speed=NumberRange.new(7,12);emitter:Emit(40)
    elseif mode=="seasonBurst" then emitter.Color=ColorSequence.new(Color3.fromRGB(95,238,210),gold);emitter.Speed=NumberRange.new(5,9);emitter:Emit(55)
    elseif mode=="crownPodium" then emitter.Color=ColorSequence.new(gold,Color3.fromRGB(255,245,190));emitter.Speed=NumberRange.new(6,10);emitter:Emit(80)
    elseif mode=="confetti" then emitter.Color=ColorSequence.new(gold,Color3.fromRGB(255,111,182));emitter:Emit(65)
    elseif mode=="starShower" then emitter.Color=ColorSequence.new(gold,Color3.fromRGB(255,249,205));emitter.Speed=NumberRange.new(6,12);emitter:Emit(72)
    elseif mode=="candyBurst" then emitter.Color=ColorSequence.new(Color3.fromRGB(255,99,177),Color3.fromRGB(112,237,255));emitter.Speed=NumberRange.new(5,10);emitter:Emit(72)
    else emitter:Emit(20) end
    if mode=="cheer" or mode=="seasonBurst" then
        local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if hum then pcall(function() hum:PlayEmote("cheer") end) end
    end
end
function C.entrance(player)
    local session=sessions[player];local kit=session and session.kit
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local effect=player:GetAttribute("TriviaEntrance")
    if not kit or not root or (effect~="victoryArch" and effect~="spotlightEntry" and effect~="vipEntrance") then return end
    local origin=root.Position
    local folder=Instance.new("Folder");folder.Name="Contestant entrance effect";folder.Parent=workspace
    local color=(effect=="victoryArch" or effect=="vipEntrance") and gold or Color3.fromRGB(121,225,255)
    local count=effect=="vipEntrance" and 16 or 9
    for i=1,count do
        local a=i*math.pi*2/count
        local p=Instance.new("Part");p.Name="Entrance spark";p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
        p.Material=Enum.Material.Neon;p.Color=color;p.Size=Vector3.new(.22,.8,.22);p.CFrame=CFrame.new(origin+Vector3.new(math.cos(a)*2.3,-1,math.sin(a)*2.3));p.Parent=folder
        local tween=game:GetService("TweenService"):Create(p,TweenInfo.new(.9,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Position=p.Position+Vector3.new(0,effect=="victoryArch" and 3.8 or 5,0),Transparency=1})
        tween:Play()
    end
    task.delay(1,function() if folder.Parent then folder:Destroy() end end)
end
function C.unbind(player)
    local session=sessions[player]
    if not session then return end
    for _,connection in ipairs(session.connections) do connection:Disconnect() end
    sessions[player]=nil
end
return C
