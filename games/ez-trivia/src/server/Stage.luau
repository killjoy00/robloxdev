-- Broadcast studio, built from native geometry. No external assets.
local Stage={}
local Lighting=game:GetService("Lighting")
local Tween=game:GetService("TweenService")
local R=require(game:GetService("ReplicatedStorage").Shared.Rules)
local Modes=require(game:GetService("ReplicatedStorage").Shared.Modes)
local Show=require(game:GetService("ReplicatedStorage").Shared.ShowFlow)
local Season=require(game:GetService("ReplicatedStorage").Shared.Season)
local FlagView=require(game:GetService("ReplicatedStorage").Shared.FlagView)
local Themes=require(script.Parent.Themes)
local LobbyDecor=require(script.Parent.LobbyDecor)
local LobbyLayout=require(game:GetService("ReplicatedStorage").Shared.LobbyLayout)
local C=Color3.fromRGB
local dark=C(15,22,41)
local navy=C(24,36,63)
local steel=C(45,59,88)
local gold=C(255,220,119)
local ice=C(230,242,255)
local green=C(86,244,159)
local palette={C(57,151,255),C(247,91,155),C(39,210,181),C(255,174,67)}
Stage.colors=palette
local function part(parent,name,size,pos,color,material,collide)
    local p=Instance.new("Part")
    p.Name=name;p.Anchored=true;p.Size=size;p.Position=pos;p.Color=color
    p.Material=material or Enum.Material.SmoothPlastic;p.CanCollide=collide~=false
    p.CanTouch=false;p.CanQuery=collide~=false;p.TopSurface=Enum.SurfaceType.Smooth
    p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent;return p
end
local function text(parent,name,pos,size,content,color,font)
    local l=Instance.new("TextLabel");l.Name=name;l.BackgroundTransparency=1;l.Position=pos;l.Size=size
    l.Text=content;l.TextColor3=color;l.Font=font or Enum.Font.GothamBold
    l.TextScaled=true;l.TextWrapped=true;l.Parent=parent;return l
end
local function face(p,side,w,h)
    local g=Instance.new("SurfaceGui");g.Face=side;g.CanvasSize=Vector2.new(w,h)
    g.LightInfluence=0;g.Parent=p;return g
end
local function panel(parent,name,pos,size,color)
    local f=Instance.new("Frame");f.Name=name;f.Position=pos;f.Size=size
    f.BackgroundColor3=color;f.BorderSizePixel=0;f.Parent=parent
    local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,18);c.Parent=f
    return f
end
local function strip(parent,name,size,pos,color)
    return part(parent,name,size,pos,color,Enum.Material.Neon,false)
end
function Stage.new()
    local self={pads={},rails={},letters={},captions={},lights={},tweens={}}
    local a=Instance.new("Model");a.Name="TriviaShowdown";a.Parent=workspace;self.model=a
    local polish=Instance.new("Folder");polish.Name="Broadcast set dressing";polish.Parent=a
    Lighting.ClockTime=19;Lighting.Brightness=2.7;Lighting.ShadowSoftness=.35;Lighting.Ambient=C(105,123,158)
    Lighting.OutdoorAmbient=C(105,123,158);Lighting.EnvironmentDiffuseScale=.4
    local bloom=Instance.new("BloomEffect");bloom.Intensity=.22;bloom.Size=28;bloom.Threshold=1.35;bloom.Parent=Lighting
    local grade=Instance.new("ColorCorrectionEffect");grade.Contrast=.08;grade.Saturation=.08;grade.Parent=Lighting
    part(a,"Foundation",Vector3.new(88,2,88),Vector3.new(0,-1.15,0),dark)
    part(a,"Studio floor",Vector3.new(80,0.4,80),Vector3.new(0,-.15,0),navy,Enum.Material.SmoothPlastic)
    -- Flush decorative runway segments, not new collision surfaces.
    for i=-4,4 do
        local v=i*7.5
        strip(polish,"Runway inlay",Vector3.new(.26,.025,2.25),Vector3.new(0,.20,v),C(111,159,218)).CastShadow=false
        strip(polish,"Runway inlay",Vector3.new(2.25,.025,.26),Vector3.new(v,.20,0),C(111,159,218)).CastShadow=false
    end
    -- Central cross remains unobstructed; the raised decks are one short step up.
    part(a,"North runway",Vector3.new(8,.12,78),Vector3.new(0,.12,0),steel)
    part(a,"East runway",Vector3.new(78,.12,8),Vector3.new(0,.12,0),steel)
    for _,x in ipairs({-4.1,4.1}) do strip(a,"Runway guide",Vector3.new(.13,.06,76),Vector3.new(x,.2,0),C(110,151,211)) end
    for _,z in ipairs({-4.1,4.1}) do strip(a,"Runway guide",Vector3.new(76,.06,.13),Vector3.new(0,.2,z),C(110,151,211)) end
    for i,c in ipairs(R.Zones) do
        local x,z=c[1],c[2];local hue=palette[i]
        part(a,"Answer deck "..i,Vector3.new(24.8,.44,24.8),Vector3.new(x,.27,z),steel)
        local pad=part(a,"Answer "..R.Letters[i],Vector3.new(24,.16,24),Vector3.new(x,.57,z),hue:Lerp(navy,.62))
        -- Roblox Top SurfaceGui canvas right is local -Z and canvas down is
        -- local +X. Rotate the square pad -90 degrees around Y so text is
        -- upright to the default camera on the +Z side. The pad footprint,
        -- world-space answer zones, runway and collision remain unchanged.
        pad.CFrame=CFrame.new(x,.57,z)*CFrame.Angles(0,-math.pi/2,0)
        self.pads[i]=pad;self.rails[i]={}
        for _,dz in ipairs({-12.15,12.15}) do
            table.insert(self.rails[i],strip(a,"Answer edge",Vector3.new(24.5,.14,.24),Vector3.new(x,.7,z+dz),hue))
        end
        for _,dx in ipairs({-12.15,12.15}) do
            table.insert(self.rails[i],strip(a,"Answer edge",Vector3.new(.24,.14,24.5),Vector3.new(x+dx,.7,z),hue))
        end
        -- Flat floor graphics replace large floating signs in the running lanes.
        local g=face(pad,Enum.NormalId.Top,600,600)
        self.letters[i]=text(g,"Letter",UDim2.fromScale(.05,.035),UDim2.fromScale(.9,.54),R.answerLabel(i),hue,Enum.Font.GothamBlack)
        self.letters[i].TextTransparency=.06
        local letterStroke=Instance.new("UIStroke");letterStroke.Color=dark;letterStroke.Thickness=4;letterStroke.Transparency=.15;letterStroke.Parent=self.letters[i]
        local accent=panel(g,"Deck accent",UDim2.fromScale(.10,.575),UDim2.fromScale(.80,.018),hue)
        accent.BackgroundTransparency=.14
        local bg=panel(g,"Answer inlay",UDim2.fromScale(.045,.61),UDim2.fromScale(.91,.34),dark)
        bg.BackgroundTransparency=.06
        local gloss=Instance.new("UIGradient");gloss.Color=ColorSequence.new(C(46,59,90),dark);gloss.Rotation=90;gloss.Parent=bg
        local edge=Instance.new("UIStroke");edge.Color=hue;edge.Thickness=2;edge.Parent=bg
        self.captions[i]=text(bg,"Answer",UDim2.fromScale(.04,.05),UDim2.fromScale(.92,.9),R.Letters[i],ice,Enum.Font.GothamBold)
        -- A low sign at the outside edge faces the runway, never floating over
        -- the pad or the central cross. Two faces make it readable in either direction.
        local outerZ=z>0 and 30.4 or -30.4
        local sign=part(a,"Perimeter answer placard "..i,Vector3.new(9,1.9,.2),Vector3.new(x,1.3,outerZ),dark,nil,false)
        self.edgeCaptions=self.edgeCaptions or {}
        self.edgeCaptions[i]={}
        for _,side in ipairs({Enum.NormalId.Front,Enum.NormalId.Back}) do
            local sg=face(sign,side,480,105)
            local label=text(sg,"Answer",UDim2.fromScale(.025,.04),UDim2.fromScale(.95,.92),R.Letters[i],ice,Enum.Font.GothamBold)
            table.insert(self.edgeCaptions[i],label)
        end
    end
    -- Layered scenic walls and terraced audience seating outside the play field.
    for _,side in ipairs({-1,1}) do
        local z=side*40
        part(a,"End wall",Vector3.new(80,4.5,1),Vector3.new(0,2.25,z),navy)
        strip(a,"End wall ribbon",Vector3.new(80,.3,.35),Vector3.new(0,4.42,z-side*.6),gold)
        local x=side*40
        part(a,"Side wall",Vector3.new(1,4.5,80),Vector3.new(x,2.25,0),navy)
        strip(a,"Side ribbon",Vector3.new(.3,.25,80),Vector3.new(x-side*.6,4.42,0),C(112,141,235))
        for row=1,3 do
            part(a,"Audience tier",Vector3.new(3.1,.55,62),Vector3.new(side*(33+row*2),row*1.1,0),steel)
            for j=-5,5 do
                local chair=part(a,"Seat",Vector3.new(1.8,1.25,2.2),Vector3.new(side*(33+row*2),row*1.1+.85,j*5.6),row%2==0 and C(52,77,125) or C(43,59,97),nil,false)
                chair.CastShadow=false
            end
        end
    end
    for _,x in ipairs({-32,32}) do
        for _,z in ipairs({-34,34}) do
            part(a,"Lighting tower",Vector3.new(1.1,17,1.1),Vector3.new(x,8.5,z),steel)
            strip(a,"Tower light",Vector3.new(.28,13,.28),Vector3.new(x,8,z+.63),C(138,153,255))
            local light=part(a,"Studio lamp",Vector3.new(3.2,.7,3.2),Vector3.new(x,17,z),ice,Enum.Material.Neon,false)
            local l=Instance.new("SurfaceLight");l.Face=Enum.NormalId.Bottom;l.Angle=115;l.Range=38;l.Brightness=1.6;l.Color=ice;l.Parent=light
            table.insert(self.lights,l)
        end
    end
    -- Lightweight broadcast architecture and audience silhouettes outside the lanes.
    for _,side in ipairs({-1,1}) do
        for i=1,7 do
            local z=(i-4)*9
            local back=part(a,"Audience accent",Vector3.new(.25,.34,5.5),Vector3.new(side*38,3.4,z),i%2==0 and C(78,148,242) or C(167,104,235),Enum.Material.Neon,false);back.CastShadow=false
            local body=part(a,"Audience silhouette",Vector3.new(1.0,1.1,1.0),Vector3.new(side*38,4.05,z),C(62+i*7,72+i*5,112+i*5),nil,false);body.CastShadow=false
            local head=part(a,"Audience head",Vector3.new(.85,.85,.85),Vector3.new(side*38,5.0,z),C(150+i*8,149+i*5,183+i*3),nil,false);head.Shape=Enum.PartType.Ball;head.CastShadow=false
        end
    end
    for _,x in ipairs({-21,21}) do
        local base=part(a,"Screen frame pillar",Vector3.new(.7,9,.7),Vector3.new(x,7.6,-40.6),steel,nil,false)
        base.CastShadow=false
        strip(a,"Screen frame neon",Vector3.new(.22,8,.22),Vector3.new(x,7.6,-40.14),gold)
    end
    -- Layered broadcast fascia and marquees stay behind the perimeter, away from running lanes.
    for _,side in ipairs({-1,1}) do
        for i=-4,4 do
            local z=i*8.4
            local rib=part(polish,"Audience fascia",Vector3.new(.25,2.25,6.7),Vector3.new(side*40.85,6.5,z),C(35,46,78),Enum.Material.Metal,false);rib.CastShadow=false
            strip(polish,"Fascia accent",Vector3.new(.30,.13,6.45),Vector3.new(side*40.70,7.56,z),i%2==0 and C(107,172,255) or C(176,126,249)).CastShadow=false
        end
    end
    for _,x in ipairs({-24,24}) do
        part(polish,"Screen side casing",Vector3.new(3.6,10.2,.75),Vector3.new(x,15,-41),steel,Enum.Material.Metal,false).CastShadow=false
        for i=1,5 do strip(polish,"Screen side accent",Vector3.new(2.6,.26,.12),Vector3.new(x,11.4+i*1.25,-40.56),palette[(i-1)%4+1]).CastShadow=false end
    end
    part(polish,"Header fascia",Vector3.new(50,2.8,.65),Vector3.new(0,21.2,-41),navy,Enum.Material.Metal,false).CastShadow=false
    local header=part(polish,"Studio marquee",Vector3.new(45,2.0,.14),Vector3.new(0,21.2,-40.57),dark,nil,false)
    header.CastShadow=false
    local marquee=face(header,Enum.NormalId.Back,1100,90)
    text(marquee,"Brand",UDim2.fromScale(.03,.06),UDim2.fromScale(.94,.88),"★   E Z   T R I V I A    /    S H O W D O W N   ★",gold,Enum.Font.GothamBlack)
    strip(polish,"Header ribbon",Vector3.new(49,.16,.13),Vector3.new(0,22.58,-40.57),gold).CastShadow=false
    -- A high, shallow, non-colliding perimeter display keeps eye-level sightlines clear.
    local screen=part(a,"Main broadcast screen",Vector3.new(38,8,.45),Vector3.new(0,15,-40.5),dark,nil,false)
    strip(a,"Screen crown",Vector3.new(38.7,.3,.65),Vector3.new(0,19.1,-40.5),gold)
    strip(a,"Screen base",Vector3.new(38.7,.25,.65),Vector3.new(0,10.9,-40.5),C(92,145,255))
    local sg=face(screen,Enum.NormalId.Back,1100,340)
    local bg=panel(sg,"Broadcast",UDim2.fromScale(0,0),UDim2.fromScale(1,1),dark)
    local gradient=Instance.new("UIGradient");gradient.Color=ColorSequence.new(C(57,72,113),dark);gradient.Rotation=90;gradient.Parent=bg
    panel(bg,"Title divider",UDim2.fromScale(.035,.195),UDim2.fromScale(.93,.009),C(92,145,255))
    self.title=text(bg,"Show title",UDim2.fromScale(.035,.025),UDim2.fromScale(.73,.16),"EZ TRIVIA / SHOWDOWN",gold,Enum.Font.GothamBlack)
    self.title.TextXAlignment=Enum.TextXAlignment.Left
    self.timer=text(bg,"Timer",UDim2.fromScale(.79,.025),UDim2.fromScale(.17,.16),"",ice,Enum.Font.GothamBlack)
    self.prompt=text(bg,"Main question",UDim2.fromScale(.04,.22),UDim2.fromScale(.92,.46),"THE QUIZ IS ABOUT TO BEGIN",ice,Enum.Font.GothamBlack)
    self.subtitle=text(bg,"Subtitle",UDim2.fromScale(.04,.71),UDim2.fromScale(.92,.23),"10 QUESTIONS • ONE SHOWDOWN",C(169,190,231))
    self.flag=panel(bg,"Question flag",UDim2.fromScale(.04,.225),UDim2.fromScale(.25,.44),ice)
    self.flag.ClipsDescendants=true;self.flag.Visible=false
    -- Separate back-wall scoreboard: no giant UI panels obscuring the arena.
    local score=part(a,"Live scoreboard",Vector3.new(24,7,.45),Vector3.new(0,13,40.5),dark,nil,false)
    local board=face(score,Enum.NormalId.Front,720,280)
    text(board,"Title",UDim2.fromScale(.04,.03),UDim2.fromScale(.92,.17),"LIVE STANDINGS",gold,Enum.Font.GothamBlack)
    self.board=text(board,"Top five",UDim2.fromScale(.04,.23),UDim2.fromScale(.92,.73),"GET READY",ice)
    -- Podium display is safely outside the answer zones and has no scoring role.
    self.podiums={};self.podiumRankLabels={};self.podiumLips={}
    for i,place in ipairs(Show.PodiumSlots) do
        local x,y=place.x,place.height
        local p=part(a,"Podium "..i,Vector3.new(5,y,4),Vector3.new(x,y/2,33),steel)
        local lip=strip(polish,"Podium illuminated edge",Vector3.new(4.8,.09,.12),Vector3.new(x,y-.08,30.96),C(107,172,255));lip.CastShadow=false
        self.podiumLips[i]=lip
        local g=face(p,Enum.NormalId.Front,450,110)
        self.podiumRankLabels[i]=text(g,"Rank",UDim2.fromScale(.04,.06),UDim2.fromScale(.92,.88),"SHOWTIME",ice,Enum.Font.GothamBlack)
        -- Label above heads rather than across their faces.
        local m=part(a,"Podium label anchor",Vector3.new(.2,.2,.2),Vector3.new(x,7.65,33),gold,nil,false)
        m.Transparency=1
        local b=Instance.new("BillboardGui");b.Adornee=m;b.Size=UDim2.fromScale(5.6,1.05);b.MaxDistance=110;b.LightInfluence=0;b.Parent=m
        self.podiums[i]=text(b,"Winner",UDim2.fromScale(0,0),UDim2.fromScale(1,1),"",gold)
        for _,z in ipairs({30.82,35.18}) do
            strip(polish,"Podium floor trim",Vector3.new(5.4,.045,.12),Vector3.new(x,.205,z),C(94,135,193)).CastShadow=false
        end
    end
    self.lobby=LobbyDecor.build(a)
    local spawn=Instance.new("SpawnLocation")
    spawn.Name="Studio arrival";spawn.Size=Vector3.new(8,.3,6);spawn.Position=Vector3.new(LobbyLayout.Spawn.x,.18,LobbyLayout.Spawn.z)
    spawn.CFrame=CFrame.lookAt(spawn.Position,spawn.Position+Vector3.new(0,0,-1));spawn.CanCollide=false
    spawn.Anchored=true;spawn.Neutral=true;spawn.Duration=0;spawn.Transparency=1;spawn.Parent=a
    return setmetatable(self,{__index=Stage})
end
function Stage:stopPulse()
    for _,t in ipairs(self.tweens) do t:Cancel() end
    table.clear(self.tweens)
end
function Stage:theme(key) Themes.apply(self,key) end
function Stage:phase(phase,q,index,mode)
    self.lobbyPhase=phase
    self:stopPulse()
    if self.celebration and phase~="results" then
        for _,t in ipairs(self.celebrationTweens or {}) do t:Cancel() end;self.celebrationTweens={}
        self.celebration:Destroy();self.celebration=nil
    end
    local visual=q and (phase=="question" or phase=="reveal") and q.visual or nil
    FlagView.draw(self.flag,visual)
    if visual then
        local scale=math.min(275/visual.w,149.6/visual.h)
        local w,h=visual.w*scale/1100,visual.h*scale/340
        self.flag.Size=UDim2.fromScale(w,h)
        self.flag.Position=UDim2.fromScale(.04+(.25-w)/2,.225+(.44-h)/2)
    end
    self.prompt.Position=UDim2.fromScale(visual and .32 or .04,.22)
    self.prompt.Size=UDim2.fromScale(visual and .64 or .92,.46)
    for i,pad in ipairs(self.pads) do
        local tint=palette[i]
        if phase=="reveal" and q then tint=i==q.correct and green or C(85,63,84) end
        pad.Color=tint:Lerp(navy,phase=="reveal" and i==q.correct and .18 or .58)
        self.letters[i].TextColor3=tint
        self.captions[i].Text=(phase=="question" or phase=="reveal") and q and (R.answerLabel(i).."  /  "..q.answers[i]) or R.answerLabel(i)
        self.captions[i].TextColor3=phase=="reveal" and i==q.correct and green or ice
        for _,caption in ipairs(self.edgeCaptions[i]) do
            caption.Text=self.captions[i].Text;caption.TextColor3=self.captions[i].TextColor3
        end
        for _,rail in ipairs(self.rails[i]) do
            rail.Color=tint
            if phase=="question" then
                local t=Tween:Create(rail,TweenInfo.new(.85,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Color=tint:Lerp(dark,.45)})
                t:Play();table.insert(self.tweens,t)
            end
        end
    end
    local spec=Modes.spec(mode,index or 1,R.roundSpec(index or 1))
    self.title.Text="EZ TRIVIA / "..((index or 0)>0 and spec.name or "SHOWDOWN")
    if phase~="results" then for i,p in ipairs(self.podiums) do p.Text="";self.podiumRankLabels[i].Text="SHOWTIME";self.podiumLips[i].Color=C(107,172,255) end end
    for _,l in ipairs(self.lights) do
        l.Color=phase=="results" and gold or (phase=="reveal" and green or ice)
        local tween=Tween:Create(l,TweenInfo.new(.45,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Brightness=phase=="results" and 2.8 or phase=="reveal" and 2.2 or 1.6});tween:Play();table.insert(self.tweens,tween)
    end
    if phase=="intro" then
        self.prompt.Text=string.upper(q.category);self.subtitle.Text=spec.name.."  •  "..string.upper(q.tier)
    elseif phase=="question" then
        self.prompt.Text=q.prompt;self.subtitle.Text=spec.tiebreak and "TIED LEADERS ONLY" or ("WORTH "..spec.multiplier.."× POINTS  •  CHOOSE A PLATFORM")
    elseif phase=="reveal" then
        self.prompt.Text=R.answerLabel(q.correct).."  /  "..q.answers[q.correct];self.subtitle.Text=q.explanation
    elseif phase=="results" then self.prompt.Text="SHOWDOWN COMPLETE";self.subtitle.Text="NEXT MATCH SOON"
    else self.prompt.Text="THE QUIZ IS ABOUT TO BEGIN";self.subtitle.Text="10 QUESTIONS • FOUR ANSWERS • ONE SHOWDOWN" end
end
function Stage:standings(rows,winners,mode,played)
    local lines={}
    for i,row in ipairs(rows) do
        if i>5 then break end
        table.insert(lines,mode=="survival" and string.format("%s   %d lives / %d",row.name,row.lives or 0,row.points) or string.format("%d   %s   %d",i,row.name,row.points))
    end
    self.board.Text=#lines>0 and table.concat(lines,"\n") or "GET READY"
    if winners then
        local places={}
        for _,id in ipairs(winners) do
            for _,r in ipairs(rows) do if r.id==id then table.insert(places,r.name) end end
        end
        self.prompt.Text=#places>3 and ("SHARED VICTORY  /  "..#places.." WINNERS") or #places>0 and ("CHAMPION  /  "..table.concat(places," & ")) or "SHOWDOWN COMPLETE"
        local ranked=Season.podium(rows,winners,mode,played)
        for i=1,3 do
            local row=ranked[i]
            local won=row and table.find(winners,row.id)~=nil
            self.podiums[i].Text=row and row.name or ""
            self.podiums[i].TextColor3=won and gold or ice
            self.podiumRankLabels[i].Text=row and Show.podiumLabel(row,winners,mode) or "SHOWTIME"
            self.podiumLips[i].Color=won and gold or C(107,172,255)
        end
    end
end
function Stage:distribution(counts,skipped,correct)
    for i,count in ipairs(counts) do
        local label=self.captions[i]
        label.Text=label.Text.."  •  "..count.." PICK"..(count==1 and "" or "S")
        for _,caption in ipairs(self.edgeCaptions[i]) do caption.Text=label.Text end
        local pad=self.pads[i]
        if i==correct then
            local t=Tween:Create(pad,TweenInfo.new(.35,Enum.EasingStyle.Quad,Enum.EasingDirection.Out,4,true),{Color=Color3.fromRGB(93,242,160)})
            t:Play();table.insert(self.tweens,t)
        end
    end
    self.title.Text="ANSWER REVEAL  /  "..counts[correct].." CORRECT"..(skipped>0 and "  •  "..skipped.." NO PICK" or "")
end
function Stage:teamScore(summary,phase,winner,result,swing)
    local a,b=summary[1],summary[2]
    self.board.Text=string.format("TEAM SHOWDOWN\nRED  %.2f  /  %d seats\nBLUE  %.2f  /  %d seats\nPoints per starting teammate",a.average,a.size,b.average,b.size)
    if swing then
        self.board.Text=self.board.Text.."\n"..(swing==1 and "RED" or "BLUE").." TAKES THE LEAD!"
    end
    if phase=="results" then
        self.prompt.Text=winner>0 and ((winner==1 and "RED" or "BLUE").." TEAM WINS!") or result=="incomplete" and "TEAM MATCH INCOMPLETE" or "TEAM DRAW!"
    end
end
function Stage:ceremony(won,teamWinner,podiumStyle,ranked,winners,mode)
    for _,t in ipairs(self.celebrationTweens or {}) do t:Cancel() end;self.celebrationTweens={}
    if self.celebration then self.celebration:Destroy() end
    local folder=Instance.new("Folder");folder.Name="Podium celebration";folder.Parent=self.model;self.celebration=folder
    local celebrationColor=teamWinner==1 and C(246,87,109) or teamWinner==2 and C(67,160,255) or gold
    local function valid() return folder.Parent~=nil and self.celebration==folder end
    -- Illuminate finalists in reverse order, then give actual winners a
    -- distinct gold/team-color spotlight. Draws get neutral finalist lights.
    for i,slot in ipairs(Show.PodiumSlots) do
        local row=ranked and ranked[i]
        if row then
            local champion=table.find(winners or {},row.id)~=nil
            local anchor=part(folder,"Finalist light "..i,Vector3.new(.2,.2,.2),Vector3.new(slot.x,5.6,31.7),ice,nil,false)
            anchor.Transparency=1
            local light=Instance.new("PointLight");light.Range=12;light.Color=champion and celebrationColor or ice;light.Brightness=0;light.Parent=anchor
            task.delay(Show.Ceremony.reveal+(3-i)*.20,function()
                if not valid() then return end
                local t=Tween:Create(light,TweenInfo.new(.32,Enum.EasingStyle.Sine),{Brightness=champion and 3.5 or 1.35});t:Play();table.insert(self.celebrationTweens,t)
            end)
        end
    end
    if not won then return end
    for i,x in ipairs({-10,10}) do
        local p=part(folder,"Celebration fountain",Vector3.new(.2,.2,.2),Vector3.new(x,1,33),gold,nil,false)
        p.Transparency=1
        local e=Instance.new("ParticleEmitter");e.Color=ColorSequence.new(celebrationColor,ice);e.Lifetime=NumberRange.new(1.2,2.5);e.Speed=NumberRange.new(8,15)
        e.Rate=0;e.SpreadAngle=Vector2.new(30,30);e.Acceleration=Vector3.new(0,-5,0);e.LightEmission=.65
        e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(1,0)})
        e.Parent=p
        local l=Instance.new("PointLight");l.Color=celebrationColor;l.Range=15;l.Brightness=0;l.Parent=p
        task.delay(Show.Ceremony.champion,function()
            if not valid() then return end
            e:Emit(48)
            local t=Tween:Create(l,TweenInfo.new(.24),{Brightness=2.4});t:Play();table.insert(self.celebrationTweens,t)
        end)
        task.delay(2.4,function() if valid() then e:Emit(16) end end)
    end
    if podiumStyle=="crownPodium" then
        for i=1,12 do
            local a=i*math.pi/6
            local p=part(folder,"Golden podium halo",Vector3.new(.65,.65,.65),Vector3.new(math.cos(a)*3.1,6,33+math.sin(a)*3.1),gold,Enum.Material.Neon,false)
            p.Shape=Enum.PartType.Ball
            local t=Tween:Create(p,TweenInfo.new(.8,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Position=p.Position+Vector3.new(0,.7,0)});t:Play();table.insert(self.celebrationTweens,t)
        end
    end
end
function Stage:showLobby(data)
    if not self.lobby.liveTitle then return end
    local mode=({classic="CLASSIC SHOWDOWN",team="TEAM SHOWDOWN",survival="SURVIVAL SHOWDOWN",rapid="RAPID FIRE"})[data.mode] or "SHOWTIME"
    self.lobby.liveTitle.Text=mode
    local q=data.question
    local content=data.phase=="question" and q and (q.prompt.."\nA  "..q.answers[1].."     B  "..q.answers[2].."\nC  "..q.answers[3].."     D  "..q.answers[4]) or data.phase=="reveal" and q and ("ANSWER: "..q.answers[q.correct]) or data.phase=="results" and "SHOW COMPLETE" or data.phase=="lobby" and "VOTE FOR THE NEXT SHOW" or "WELCOME TO SHOWTIME"
    self.lobby.liveBody.Text=content
    local visual=q and q.visual
    local flag=self.lobby.liveFlag
    FlagView.draw(flag,visual)
    if visual then
        local scale=math.min(250/visual.w,225/visual.h);local w,h=visual.w*scale/1000,visual.h*scale/470
        flag.Size=UDim2.fromScale(w,h);flag.Position=UDim2.fromScale(.035+(.25-w)/2,.23+(.48-h)/2)
        self.lobby.liveBody.Position=UDim2.fromScale(.31,.19);self.lobby.liveBody.Size=UDim2.fromScale(.65,.58)
    else self.lobby.liveBody.Position=UDim2.fromScale(.045,.19);self.lobby.liveBody.Size=UDim2.fromScale(.91,.58) end
    local lines={}
    for _,row in ipairs(data.standings or {}) do if row.active and #lines<3 then table.insert(lines,row.name.."  •  "..(data.mode=="survival" and ((row.lives or 0).." lives") or (row.points.." pts"))) end end
    self.lobby.liveScores.Text=data.phase=="lobby" and (data.private and "PRIVATE SHOW • GET READY" or "USE VOTE / MODES TO CHOOSE THE NEXT SHOW") or #lines>0 and table.concat(lines,"  /  ") or "Take a seat or try the arcade!"
end
function Stage:clock(left)
    if self.lobby then
        local phase=self.lobbyPhase
        if self.lobby.liveClock then self.lobby.liveClock.Text=left>0 and string.format("%02d",math.ceil(left)) or "--" end
        local n=math.ceil(left)
        for i,bulb in ipairs(self.lobby.bulbs) do bulb.Color=(i+n)%2==0 and gold or C(95,230,197) end
        if phase=="lobby" then self.lobby.subtitle.Text=left>0 and ("NEXT SHOW IN "..math.ceil(left).." SECONDS") or "CONTESTANTS TO THE STAGE"
        elseif phase=="waiting" then self.lobby.subtitle.Text="THE STUDIO IS OPEN"
        elseif phase=="results" then self.lobby.subtitle.Text="SHOW COMPLETE • NEXT MATCH SOON"
        else self.lobby.subtitle.Text="LIVE SHOW • EXPLORE OR JOIN NEXT" end
    end
    self.timer.Text=left>0 and string.format("%02d",math.ceil(left)) or ""
    self.timer.TextColor3=left<=3 and C(255,115,120) or ice
end
return Stage
