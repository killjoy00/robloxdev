-- Hand-built game-show concourse: no downloaded meshes or extra asset moderation.
local Tween=game:GetService("TweenService")
local Layout=require(game:GetService("ReplicatedStorage").Shared.LobbyLayout)
local D={}
local C=Color3.fromRGB
local navy=C(24,31,62);local plum=C(48,43,87);local ink=C(17,24,48)
local gold=C(255,211,108);local cream=C(255,242,212);local mint=C(95,230,197)
local pink=C(245,113,166);local blue=C(95,164,248)
local function p(parent,name,size,cf,col,mat,collide,shape)
    local a=Instance.new("Part");a.Name=name;a.Anchored=true;a.CanCollide=collide==true;a.CanTouch=false;a.CanQuery=collide==true;a.Size=size;a.CFrame=cf
    a.Color=col;a.Material=mat or Enum.Material.SmoothPlastic;a.CastShadow=collide==true
    a.TopSurface=Enum.SurfaceType.Smooth;a.BottomSurface=Enum.SurfaceType.Smooth
    if shape then a.Shape=shape end
    a.Parent=parent;return a
end
local function at(parent,name,size,x,y,z,col,mat,collide,shape)
    return p(parent,name,size,CFrame.new(x,y,z),col,mat,collide,shape)
end
local function neon(parent,name,size,cf,col)
    return p(parent,name,size,cf,col,Enum.Material.Neon,false)
end
local function disc(parent,name,diameter,height,x,y,z,col,mat)
    return p(parent,name,Vector3.new(height,diameter,diameter),CFrame.new(x,y,z)*CFrame.Angles(0,0,math.pi/2),col,mat,false,Enum.PartType.Cylinder)
end
local function label(parent,content,x,y,w,h,color,font)
    local t=Instance.new("TextLabel");t.BackgroundTransparency=1;t.Position=UDim2.fromScale(x,y);t.Size=UDim2.fromScale(w,h)
    t.Text=content;t.TextColor3=color;t.TextScaled=true;t.TextWrapped=true;t.Font=font or Enum.Font.GothamBold;t.Parent=parent
    return t
end
local function sign(part,title,sub,color,w,h)
    local g=Instance.new("SurfaceGui");g.Face=Enum.NormalId.Front;g.CanvasSize=Vector2.new(w or 500,h or 180);g.LightInfluence=0;g.MaxDistance=85;g.Parent=part
    local bg=Instance.new("Frame");bg.Size=UDim2.fromScale(1,1);bg.BackgroundColor3=ink;bg.BorderSizePixel=0;bg.Parent=g
    local stroke=Instance.new("UIStroke");stroke.Color=color;stroke.Thickness=3;stroke.Parent=bg
    local hasSub=sub~=""
    local titleLabel=label(bg,title,.045,hasSub and .065 or .06,.91,hasSub and .57 or .88,color,Enum.Font.GothamBlack)
    local subLabel=label(bg,sub,.05,.66,.9,.26,cream);subLabel.Visible=hasSub
    return titleLabel,subLabel
end
local function front(cf,x,y,z) return cf*CFrame.new(x,y,z) end
local function seat(m,x,z,side)
    local cf=CFrame.lookAt(Vector3.new(x,.65,z),Vector3.new(x-side,.65,z))
    p(m,"Lounge bench base",Vector3.new(5.6,.65,2.4),cf,plum)
    p(m,"Lounge cushion",Vector3.new(5.6,.5,2.35),cf*CFrame.new(0,.56,0),C(155,104,176))
    p(m,"Lounge back",Vector3.new(5.6,1.1,.45),cf*CFrame.new(0,1,.95),C(108,78,153))
    for _,dx in ipairs({-2.65,2.65}) do p(m,"Bench arm",Vector3.new(.25,.75,2.3),cf*CFrame.new(dx,.7,0),gold) end
end
local function trophy(m,cf,col)
    p(m,"Trophy foot",Vector3.new(2.5,.35,2.1),cf,ink)
    p(m,"Trophy stem",Vector3.new(.45,1,.45),front(cf,0,.65,0),gold,Enum.Material.Metal)
    local cup=p(m,"Trophy cup",Vector3.new(1.8,1.5,1.5),front(cf,0,1.7,0),col,Enum.Material.Metal,false,Enum.PartType.Ball)
    for _,s in ipairs({-1,1}) do
        p(m,"Cup handle",Vector3.new(.40,1.05,.28),front(cf,s*.95,1.73,0)*CFrame.Angles(0,0,s*.32),gold,Enum.Material.Metal)
    end
    p(m,"Cup crown",Vector3.new(1.65,.18,1.4),front(cf,0,2.31,0),gold,Enum.Material.Neon)
    return cup
end
local function kiosk(m,s)
    local style=Layout.Signage
    local hue=C(table.unpack(s.color));local side=s.x>0 and 1 or -1
    local cf=CFrame.lookAt(Vector3.new(s.x,0,s.z),Vector3.new(0,0,s.z))
    -- Raised colored display pad is ornamental and does not affect movement.
    disc(m,s.name.." floor medallion",12,.10,s.x,.07,s.z,hue:Lerp(navy,.77))
    disc(m,"Inset brass ring",10.9,.12,s.x,.11,s.z,hue:Lerp(navy,.35))
    disc(m,"Kiosk inner floor",10.5,.14,s.x,.15,s.z,navy)
    p(m,s.name.." body",Vector3.new(7.5,3.3,2.9),front(cf,0,1.65,.75),plum)
    p(m,"Kiosk countertop",Vector3.new(8.2,.32,3.2),front(cf,0,3.45,.75),cream)
    neon(m,"Kiosk trim",Vector3.new(7.55,.16,.16),front(cf,0,2.96,-.75),hue)
    -- Taller rear marquee: lower edge is above the entire front display.
    local supportHeight=style.stationY-3.55
    for _,dx in ipairs({-3.95,3.95}) do
        p(m,"Marquee post",Vector3.new(.30,supportHeight,.32),front(cf,dx,3.55+supportHeight/2,1.48),plum,Enum.Material.Metal)
        neon(m,"Marquee edge",Vector3.new(.11,supportHeight-.45,.12),front(cf,dx,3.55+supportHeight/2,1.27),hue)
    end
    local screenCF=front(cf,0,style.stationY,style.stationDepth)*CFrame.Angles(-math.rad(style.stationTilt),0,0)
    local screen=p(m,s.name.." marquee",Vector3.new(9.0,style.stationHeight,.32),screenCF,ink)
    screen:SetAttribute("StationId",s.id)
    sign(screen,s.name,s.sub,hue,800,240)
    for _,edge in ipairs({-1,1}) do
        neon(m,"Marquee horizontal trim",Vector3.new(9.2,.13,.38),screenCF*CFrame.new(0,edge*(style.stationHeight/2+.08),0),hue)
    end
    for i=1,5 do
        neon(m,"Marquee bulb",Vector3.new(.22,.22,.22),screenCF*CFrame.new((i-3)*1.72,style.stationHeight/2+.25,-.14),hue)
    end
    -- A low, readable action label and color-coded approach tile make the
    -- next interaction obvious without adding obstacles in the aisle.
    local actionNames={practice="PLAY PRACTICE",daily="PLAY DAILY",club="VIEW MISSIONS",prizes="BROWSE PRIZES",career="CUSTOMIZE",friends="HOST A ROOM"}
    local fascia=p(m,s.name.." counter label",Vector3.new(6.9,.65,.11),front(cf,0,2.46,-.77),ink)
    sign(fascia,actionNames[s.id],"",hue,480,70)
    local tile=p(m,s.name.." approach marker",Vector3.new(5.9,.035,2.0),front(cf,0,.24,-5.7),hue:Lerp(ink,.72))
    local top=Instance.new("SurfaceGui");top.Face=Enum.NormalId.Top;top.CanvasSize=Vector2.new(350,120);top.LightInfluence=0;top.Parent=tile
    label(top,actionNames[s.id],.04,.12,.92,.76,cream,Enum.Font.GothamBold)
    for _,dx in ipairs({-2.95,2.95}) do neon(m,"Station approach edge",Vector3.new(.12,.045,2.0),front(cf,dx,.27,-5.7),hue) end
    if s.id=="practice" then
        local screen2=p(m,"Arcade quiz screen",Vector3.new(3.75,1.6,.28),front(cf,0,4.68,.64),ink)
        sign(screen2,"A  B  C  D","QUICK QUIZ",mint,440,170)
        for i,col in ipairs({blue,pink,mint,gold}) do
            neon(m,"Arcade button",Vector3.new(.60,.22,.60),front(cf,(i-2.5)*.80,3.74,-.40),col)
        end
    elseif s.id=="prizes" then
        trophy(m,front(cf,-1.8,3.81,.70),gold);trophy(m,front(cf,1.7,3.81,.70),hue:Lerp(cream,.35))
        p(m,"Display glass",Vector3.new(6.8,2.8,.13),front(cf,0,5.0,-.57),C(159,225,243),Enum.Material.Glass).Transparency=.83
    elseif s.id=="daily" then
        local clock=p(m,"Daily challenge clock",Vector3.new(2.9,2.9,.27),front(cf,0,5.05,.64),ink)
        sign(clock,"24H","DAILY QUIZ",blue,320,320)
        for _,x in ipairs({-2.5,2.5}) do neon(m,"Daily clock light",Vector3.new(.25,1.2,.25),front(cf,x,4.25,.3),blue) end
    elseif s.id=="career" then
        for i,col in ipairs({pink,blue,gold}) do
            local x=(i-2)*2.15
            p(m,"Wardrobe display",Vector3.new(1.5,1.5,.6),front(cf,x,4.65,.45),col)
            for _,sx in ipairs({-1,1}) do p(m,"Jacket sleeve",Vector3.new(.5,.92,.55),front(cf,x+sx*.9,4.6,.45),col) end
            neon(m,"Jersey trim",Vector3.new(.9,.12,.12),front(cf,x,4.33,.08),cream)
        end
    elseif s.id=="club" then
        local card=p(m,"Club mission board",Vector3.new(4,2.2,.2),front(cf,0,4.9,.6),ink)
        sign(card,"★  CLUB","YOUR NEXT REWARD",hue,420,230)
    else
        for i,col in ipairs({mint,pink}) do
            local x=(i-1.5)*2.4
            p(m,"Friend figure",Vector3.new(1.35,1.25,.8),front(cf,x,4.27,.5),col)
            p(m,"Friend head",Vector3.new(.95,.95,.9),front(cf,x,5.4,.5),cream,nil,false,Enum.PartType.Ball)
        end
    end
end
function D.build(parent)
    local m=Instance.new("Model");m.Name="Showtime Studio Lobby";m.Parent=parent
    local finish=Instance.new("Folder");finish.Name="Studio finish details";finish.Parent=m
    at(m,"Lobby foundation",Vector3.new(82,1.7,64),0,-1,118,ink,Enum.Material.SmoothPlastic,true)
    at(m,"Lobby terrazzo",Vector3.new(78,.4,60),0,-.15,118,navy,nil,true)
    -- Low solid perimeter guards: the front gate is theatrical, not a fall hazard.
    for _,x in ipairs({-39,39}) do
        at(m,"Side guard",Vector3.new(.8,2.5,60),x,1.15,118,plum,nil,true)
        neon(m,"Side gold ribbon",Vector3.new(.20,.17,60),CFrame.new(x,2.5,118),gold)
    end
    for _,z in ipairs({88,148}) do
        at(m,"End guard",Vector3.new(78,2.5,.8),0,1.15,z,plum,nil,true)
        neon(m,"End ribbon",Vector3.new(78,.17,.20),CFrame.new(0,2.5,z),gold)
    end
    at(m,"Carpet runner",Vector3.new(13,.055,46),0,.08,118,C(77,43,108))
    for _,x in ipairs({-6.7,6.7}) do neon(m,"Carpet piping",Vector3.new(.11,.035,46),CFrame.new(x,.13,118),gold) end
    for _,z in ipairs({105,119,133}) do
        for _,x in ipairs({-10,10}) do
            local arrow=at(m,"Wayfinding inlay",Vector3.new(2.2,.035,1.2),x,.11,z,cream,Enum.Material.SmoothPlastic)
            local g=Instance.new("SurfaceGui");g.Face=Enum.NormalId.Top;g.CanvasSize=Vector2.new(200,110);g.LightInfluence=0;g.Parent=arrow
            label(g,x<0 and "◀" or "▶",0,0,1,1,plum,Enum.Font.GothamBlack)
        end
    end
    -- Decorative inset panels and illuminated trim outside the central circulation path.
    for _,side in ipairs({-1,1}) do
        for j=0,5 do
            local z=93+j*10
            at(finish,"Perimeter inset",Vector3.new(.13,1.4,6.8),side*38.52,1.28,z,C(60,70,118),Enum.Material.Metal,false)
            neon(finish,"Perimeter inset ribbon",Vector3.new(.14,.08,6.35),CFrame.new(side*38.42,1.90,z),j%2==0 and mint or blue)
        end
    end
    -- Central open arch and countdown marquee, visible from spawn.
    local gate=Layout.Gate.z
    for _,x in ipairs({-8.8,8.8}) do
        at(m,"Entry pillar plinth",Vector3.new(2.8,.6,3.1),x,.35,gate,cream)
        at(m,"Entry pillar",Vector3.new(1.7,10.8,1.9),x,5.65,gate,plum)
        local strip=neon(m,"Entry pillar light",Vector3.new(.27,9.2,.22),CFrame.new(x,5.7,gate+1.01),mint)
        at(m,"Entry cap",Vector3.new(2.6,.55,2.5),x,11.12,gate,gold)
        local light=Instance.new("PointLight");light.Color=mint;light.Range=15;light.Brightness=.8;light.Parent=strip
    end
    at(m,"Marquee crown",Vector3.new(21.4,3.6,2.1),0,13.1,gate,plum)
    local board=p(m,"Next show display",Vector3.new(19.7,3.0,.25),CFrame.lookAt(Vector3.new(0,13.1,gate+1.18),Vector3.new(0,13.1,gate+2)),ink)
    local gateTitle,gateSubtitle=sign(board,"EZ TRIVIA  •  SHOWTIME","JOIN THE NEXT SHOW",gold,1000,200)
    local bulbs={}
    for i=1,13 do
        bulbs[i]=neon(m,"Theater marquee bulb",Vector3.new(.36,.36,.36),CFrame.new((i-7)*1.55,15.16,gate+1.20),i%2==0 and gold or mint)
    end
    disc(m,"Show entry ring",12,.12,0,.12,gate+4,C(52,107,112))
    disc(m,"Show entry center",10.7,.15,0,.17,gate+4,navy)
    local g=Instance.new("SurfaceGui");g.Face=Enum.NormalId.Top;g.CanvasSize=Vector2.new(600,600);g.LightInfluence=0
    -- The entry decal is a flat horizontal inlay, separate from the cylinder.
    local decal=at(m,"Entry floor graphic",Vector3.new(8,.025,8),0,.27,gate+4,navy)
    g.Parent=decal;label(g,"▶",.20,.13,.60,.59,mint,Enum.Font.GothamBlack);label(g,"NEXT SHOW",.05,.73,.9,.20,cream)
    -- A clean floor directory at spawn points toward the activity wings.
    for _,side in ipairs({-1,1}) do
        local tile=at(m,"Studio directory inlay",Vector3.new(8.0,.035,3.4),side*12,.17,132,plum)
        local sg=Instance.new("SurfaceGui");sg.Face=Enum.NormalId.Top;sg.CanvasSize=Vector2.new(460,180);sg.LightInfluence=0;sg.Parent=tile
        label(sg,side<0 and "PRACTICE  •  DAILY  •  CLUB" or "PRIZES  •  CAREER  •  FRIENDS",.04,.10,.92,.80,side<0 and mint or gold,Enum.Font.GothamBlack)
    end
    -- Welcome medallion and photo wall at the far end.
    disc(m,"Welcome medallion",15,.08,0,.11,136,gold:Lerp(plum,.32))
    disc(m,"Welcome inset",13.7,.12,0,.16,136,plum)
    local logo=at(m,"Welcome logo inlay",Vector3.new(8.5,.025,8.5),0,.23,136,plum)
    local logoGui=Instance.new("SurfaceGui");logoGui.Face=Enum.NormalId.Top;logoGui.CanvasSize=Vector2.new(500,500);logoGui.LightInfluence=0;logoGui.Parent=logo
    label(logoGui,"EZ",.10,.06,.8,.54,gold,Enum.Font.GothamBlack);label(logoGui,"TRIVIA",.06,.60,.88,.25,cream,Enum.Font.GothamBlack)
    local welcome=p(m,"Welcome wall",Vector3.new(18,5,.3),CFrame.new(0,7.0,146.8),ink)
    sign(welcome,"WELCOME TO EZ TRIVIA","EXPLORE THE STUDIO • PLAY THE SHOW",mint,900,240)
    for _,x in ipairs({-12,12}) do
        at(m,"Photo wall column",Vector3.new(.55,10.3,.55),x,5.25,146.9,gold)
        neon(m,"Photo wall light",Vector3.new(.18,8.8,.18),CFrame.new(x,5.7,146.55),pink)
    end
    -- Photo wall has stepped metallic framing and a readable illuminated brand header.
    at(finish,"Photo wall fascia",Vector3.new(29,.65,.34),0,9.85,146.62,plum,Enum.Material.Metal,false)
    neon(finish,"Photo wall crown ribbon",Vector3.new(28,.15,.18),CFrame.new(0,10.21,146.35),gold)
    for _,side in ipairs({-1,1}) do
        for j=1,4 do neon(finish,"Photo wall light segment",Vector3.new(2.2,.17,.15),CFrame.new(side*(14+j*2.0),3.8+j*.44,146.44),j%2==0 and pink or mint) end
    end
    -- A sculptural mini Quizzy at the photo wall gives the lobby a recognizable mascot.
    local robotX,robotZ=-12,141.3
    local eyes,arms={},{}
    disc(m,"Quizzy display plinth",5.4,.4,robotX,.25,robotZ,plum)
    at(m,"Quizzy body",Vector3.new(2.5,2.15,1.55),robotX,1.75,robotZ,C(115,77,169))
    at(m,"Quizzy head",Vector3.new(3,2.15,1.65),robotX,3.92,robotZ,gold)
    at(m,"Quizzy face",Vector3.new(2.5,1.55,.13),robotX,3.97,robotZ-.87,ink)
    for _,dx in ipairs({-.58,.58}) do table.insert(eyes,neon(m,"Quizzy eye",Vector3.new(.36,.45,.12),CFrame.new(robotX+dx,4.16,robotZ-.96),mint)) end
    neon(m,"Quizzy smile",Vector3.new(.80,.12,.12),CFrame.new(robotX,3.62,robotZ-.96),mint)
    for _,s in ipairs({-1,1}) do
        table.insert(arms,p(m,"Quizzy arm",Vector3.new(.6,1.95,.65),CFrame.new(robotX+s*1.67,2.1,robotZ)*CFrame.Angles(0,0,s*.42),gold))
        at(m,"Quizzy shoe",Vector3.new(.94,.51,1.2),robotX+s*.69,.72,robotZ-.15,ink)
    end
    at(m,"Quizzy antenna",Vector3.new(.14,.65,.14),robotX,5.28,robotZ,cream)
    at(m,"Quizzy antenna bulb",Vector3.new(.5,.5,.5),robotX,5.67,robotZ,mint,Enum.Material.Neon,false,Enum.PartType.Ball)
    for _,s in ipairs(Layout.Stations) do kiosk(m,s) end
    local mascotAnchor=at(m,"Quizzy greeting",Vector3.new(.2,.2,.2),robotX,7.25,robotZ,navy);mascotAnchor.Transparency=1
    local bubble=Instance.new("BillboardGui");bubble.Size=UDim2.fromOffset(190,48);bubble.MaxDistance=30;bubble.LightInfluence=0;bubble.Parent=mascotAnchor
    local bg=Instance.new("Frame");bg.Size=UDim2.fromScale(1,1);bg.BackgroundColor3=ink;bg.BorderSizePixel=0;bg.Parent=bubble
    local greeting=label(bg,"WELCOME, CONTESTANT!",.04,.07,.92,.86,cream,Enum.Font.GothamBlack)
    local leftArm=arms[1];local baseArm=leftArm.CFrame
    task.spawn(function()
        local lines={"WELCOME, CONTESTANT!","TRY THE ARCADE!","FIND FIVE HIDDEN STARS","VOTE FOR THE NEXT SHOW!"};local i=0
        while m.Parent do
            i=i%#lines+1;greeting.Text=lines[i]
            local t=Tween:Create(leftArm,TweenInfo.new(.45,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,3,true),{CFrame=baseArm*CFrame.Angles(0,0,-1.5)});t:Play()
            for _,eye in ipairs(eyes) do eye.Size=Vector3.new(.36,.06,.12) end
            task.wait(.14);if not m.Parent then break end
            for _,eye in ipairs(eyes) do eye.Size=Vector3.new(.36,.45,.12) end
            task.wait(6)
        end
    end)
    -- Side alcoves, warm lighting, and a lounge outside the central walking route.
    for _,side in ipairs({-1,1}) do
        seat(m,side*33,126,side)
        seat(m,side*33,137,side)
        for _,z in ipairs({96,112,128,144}) do
            at(m,"Lamp base",Vector3.new(1.15,.30,1.15),side*37,.22,z,cream)
            at(m,"Lamp stalk",Vector3.new(.20,3.7,.20),side*37,2.2,z,plum)
            local ball=at(m,"Globe lamp",Vector3.new(1.15,1.15,1.15),side*37,4.4,z,cream,Enum.Material.Neon,false,Enum.PartType.Ball)
            local l=Instance.new("PointLight");l.Color=cream;l.Range=13;l.Brightness=.72;l.Parent=ball
        end
        for _,z in ipairs({108,124,141}) do
            local planter=at(m,"Planter",Vector3.new(2.2,1.45,2.2),side*35,.80,z,plum)
            for i=1,5 do
                local a=i*math.pi*2/5
                p(m,"Decorative leaf",Vector3.new(.6,1.9,.33),CFrame.new(side*35+math.cos(a)*.5,2.12,z+math.sin(a)*.5)*CFrame.Angles(.35,a,.25),C(76,173,146))
            end
        end
    end
    -- A pair of friendly animated studio ushers flank the welcome runner.
    for i,side in ipairs({-1,1}) do
        local x,z=side*8.3,126
        local tint=i==1 and blue or pink
        disc(m,"Usher platform",3.3,.25,x,.18,z,plum)
        at(m,"Usher body",Vector3.new(1.65,1.8,1.1),x,1.6,z,tint)
        local head=at(m,"Usher head",Vector3.new(1.5,1.4,1.4),x,3.16,z,cream,Enum.Material.SmoothPlastic,false,Enum.PartType.Ball)
        for _,dx in ipairs({-.26,.26}) do at(m,"Usher eyes",Vector3.new(.17,.19,.12),x+dx,3.20,z+.66,ink) end
        for _,dx in ipairs({-.48,.48}) do at(m,"Usher shoes",Vector3.new(.63,.55,.85),x+dx,.55,z+.09,ink) end
        local arm=p(m,"Usher waving arm",Vector3.new(.45,1.38,.45),CFrame.new(x+side*1.02,1.85,z)*CFrame.Angles(0,0,side*.42),tint)
        local rest=arm.CFrame
        Tween:Create(arm,TweenInfo.new(.95+i*.19,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{CFrame=rest*CFrame.Angles(0,0,side*1.08)}):Play()
        neon(m,"Usher badge",Vector3.new(.35,.35,.10),CFrame.new(x,1.92,z+.60),gold)
    end
    -- Live broadcast wall faces the plaza; scores and questions use only public snapshots.
    -- Relocate the vote/live board from behind the dressing-room kiosks to
    -- the clear central entrance sightline. Tilt toward normal camera height.
    local style=Layout.Signage
    local boardPos=Vector3.new(0,style.showY,gate+style.showZOffset)
    local boardCF=CFrame.lookAt(boardPos,boardPos+Vector3.new(0,-math.tan(math.rad(style.showTilt)),1))
    for _,x in ipairs({-8.8,8.8}) do
        at(m,"Broadcast truss",Vector3.new(.78,6.4,.85),x,17.8,gate,plum,Enum.Material.Metal)
        neon(m,"Broadcast truss edge",Vector3.new(.18,5.4,.14),CFrame.new(x,17.9,gate+.49),blue)
    end
    local live=p(m,"Live show cinema",Vector3.new(style.showWidth,style.showHeight,.45),boardCF,ink)
    neon(m,"Cinema marquee",Vector3.new(style.showWidth+.4,.25,.5),boardCF*CFrame.new(0,style.showHeight/2+.12,-.03),blue)
    neon(m,"Cinema lower trim",Vector3.new(style.showWidth+.4,.2,.5),boardCF*CFrame.new(0,-style.showHeight/2-.12,-.03),gold)
    for _,x in ipairs({-1,1}) do neon(m,"Cinema vertical trim",Vector3.new(.17,style.showHeight,.5),boardCF*CFrame.new(x*(style.showWidth/2+.12),0,-.03),mint) end
    local g2=Instance.new("SurfaceGui");g2.Face=Enum.NormalId.Front;g2.CanvasSize=Vector2.new(1000,470);g2.LightInfluence=0;g2.MaxDistance=100;g2.Parent=live
    local panel=Instance.new("Frame");panel.Size=UDim2.fromScale(1,1);panel.BackgroundColor3=ink;panel.BorderSizePixel=0;panel.Parent=g2
    local liveTitle=label(panel,"LIVE FROM THE ARENA",.035,.02,.77,.13,gold,Enum.Font.GothamBlack)
    local liveClock=label(panel,"--",.83,.02,.13,.13,mint,Enum.Font.GothamBlack)
    local liveBody=label(panel,"WELCOME TO SHOWTIME",.045,.19,.91,.58,cream,Enum.Font.GothamBold)
    local liveScores=label(panel,"Take a seat or try the arcade!",.04,.80,.92,.17,blue)
    local liveFlag=Instance.new("Frame");liveFlag.BackgroundColor3=ink;liveFlag.BorderSizePixel=0;liveFlag.Position=UDim2.fromScale(.035,.23);liveFlag.Size=UDim2.fromScale(.25,.48);liveFlag.Visible=false;liveFlag.Parent=panel
    -- Two arcade cabinets, with individual touch/controller prompts in front.
    for _,s in ipairs(Layout.Arcades) do
        local hue=C(table.unpack(s.color));local cf=CFrame.lookAt(Vector3.new(s.x,0,s.z),Vector3.new(0,0,s.z))
        p(m,"Arcade cabinet",Vector3.new(3.5,4.3,2.1),cf*CFrame.new(0,2.15,.3),plum)
        p(m,"Cabinet top",Vector3.new(3.8,.65,2.4),cf*CFrame.new(0,4.5,.3),hue)
        local header=p(m,s.name.." arcade header",Vector3.new(4.0,1.1,.22),cf*CFrame.new(0,5.65,.3)*CFrame.Angles(-math.rad(8),0,0),ink)
        sign(header,s.name,"",hue,400,110)
        local screen=p(m,s.name,Vector3.new(3.25,1.65,.15),cf*CFrame.new(0,3.55,-.84),ink)
        sign(screen,s.id=="flags" and "3 FLAGS" or "5 QUESTIONS",s.id=="flags" and "4 CHOICES • PLAY" or "9 SEC • PLAY",hue,400,220)
        p(m,"Arcade controls",Vector3.new(3.7,.25,1.45),cf*CFrame.new(0,2.5,-1.0),cream)
        for i,col in ipairs({blue,pink,mint,gold}) do neon(m,"Arcade key",Vector3.new(.42,.16,.42),cf*CFrame.new((i-2.5)*.61,2.71,-1.2),col) end
        neon(m,"Cabinet lower light",Vector3.new(3.2,.2,.14),cf*CFrame.new(0,.55,-.84),hue)
    end
    -- Physical collection display, with decorative pet and outfit silhouettes.
    for i,col in ipairs({mint,gold,pink}) do
        local x=18+(i-2)*3.3;local z=139.5
        disc(m,"Collection display plinth",2.8,.5,x,.32,z,plum)
        local item=at(m,"Prize companion display",Vector3.new(1.6,1.6,1.3),x,1.65,z,col,Enum.Material.SmoothPlastic,false,Enum.PartType.Ball)
        for _,dx in ipairs({-.28,.28}) do neon(m,"Display pet eye",Vector3.new(.18,.26,.12),CFrame.new(x+dx,1.77,z-.68),ink) end
        local float=Tween:Create(item,TweenInfo.new(1.6+i*.15,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Color=col:Lerp(cream,.25)});float:Play()
        local caption=at(m,"Collection display label",Vector3.new(2.6,.72,.12),x,.70,z-1.3,ink)
        sign(caption,({"Animated Pets","Neon Trails","VIP Styles"})[i],({"COSMETIC PACK","COSMETIC PACK","COSMETIC PACK"})[i],col,300,120)
    end
    -- Two hidden chambers beyond the concourse. Entry and exits use server prompts,
    -- while invisible perimeter walls prevent walking off the platform.
    for key,room in pairs(Layout.Secrets) do
        local x,z=room.center.x,room.center.z
        local hue=key=="vault" and gold or mint
        at(m,key.." foundation",Vector3.new(24,1.5,24),x,-.8,z,plum,nil,true)
        at(m,key.." floor",Vector3.new(22,.35,22),x,-.1,z,navy,nil,true)
        for _,side in ipairs({-1,1}) do
            at(m,key.." side wall",Vector3.new(.7,8,22),x+side*11,3.9,z,plum,nil,true)
            at(m,key.." end wall",Vector3.new(22,8,.7),x,3.9,z+side*11,plum,nil,true)
            neon(m,key.." side light",Vector3.new(.2,.2,21),CFrame.new(x+side*10.5,5.8,z),hue)
        end
        local signboard=at(m,key.." room title",Vector3.new(17,3,.25),x,5.5,z+10.5,ink)
        sign(signboard,key=="vault" and "THE STAR VAULT" or "QUIZZY'S BACKSTAGE",key=="vault" and "YOU FOUND THE SECRET COLLECTION" or "THE CREW'S SECRET HIDEOUT",hue,720,180)
        disc(m,key.." discovery platform",7.5,.2,x,.18,z+8,plum)
        trophy(m,CFrame.new(x,.7,z+8),hue)
        for _,dx in ipairs({-7,7}) do
            local light=at(m,"Secret room globe",Vector3.new(1,1,1),x+dx,4.7,z,hue,Enum.Material.Neon,false,Enum.PartType.Ball)
            local l=Instance.new("PointLight");l.Color=hue;l.Brightness=1.5;l.Range=19;l.Parent=light
            at(m,"Backstage prop crate",Vector3.new(3,2,3),x+dx,1,z+5,plum)
        end
        local exit=at(m,"Exit sign",Vector3.new(8,2,.3),x,4.5,z-10.55,ink)
        -- Face the room rather than the exterior wall.
        exit.CFrame=CFrame.lookAt(exit.Position,exit.Position+Vector3.new(0,0,1));sign(exit,"BACK TO STUDIO","RETURN",hue,450,150)
        local door=at(m,"Mystery door",Vector3.new(3.0,5,.45),room.door.x,2.5,room.door.z+.8,plum)
        neon(m,"Mystery door edge",Vector3.new(.12,4.6,.13),CFrame.new(room.door.x+1.35,2.5,room.door.z+.53),hue)
        at(m,"Mystery handle",Vector3.new(.22,.22,.22),room.door.x-.9,2.2,room.door.z+.48,gold)
        sign(door,key=="vault" and "★ ★ ★ ★ ★" or "CREW ONLY","",hue,300,220)
    end
    -- High invisible boundaries over the low ornamental lobby rails.
    for _,side in ipairs({-1,1}) do
        local a=at(m,"Lobby safety side",Vector3.new(.6,12,60),side*39,8.5,118,navy,nil,true);a.Transparency=1
        local b=at(m,"Lobby safety end",Vector3.new(78,12,.6),0,8.5,118+side*30,navy,nil,true);b.Transparency=1
    end
    return {model=m,title=gateTitle,subtitle=gateSubtitle,bulbs=bulbs,liveTitle=liveTitle,liveBody=liveBody,liveClock=liveClock,liveScores=liveScores,liveFlag=liveFlag,greeting=greeting}
end
return D
