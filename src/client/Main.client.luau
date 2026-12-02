local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer
local remote=RS:WaitForChild("StarRunChannel")
local Run=require(RS:WaitForChild("Shared"):WaitForChild("Run"))
local C={
    bg=Color3.fromRGB(7,13,28),panel=Color3.fromRGB(15,27,48),line=Color3.fromRGB(48,75,112),
    white=Color3.fromRGB(232,244,255),muted=Color3.fromRGB(146,174,205),cyan=Color3.fromRGB(79,229,255),
    amber=Color3.fromRGB(255,204,107),red=Color3.fromRGB(255,92,104),green=Color3.fromRGB(103,233,177)
}
local function new(class,parent,props)
    local o=Instance.new(class)
    for k,v in pairs(props or {}) do o[k]=v end
    o.Parent=parent
    return o
end
local function box(parent,pos,size,color)
    return new("Frame",parent,{Position=pos,Size=size,BackgroundColor3=color or C.panel,BorderSizePixel=0})
end
local function text(parent,pos,size,content,max,color)
    local l=new("TextLabel",parent,{Position=pos,Size=size,BackgroundTransparency=1,Text=content,Font=Enum.Font.GothamMedium,
        TextColor3=color or C.white,TextScaled=true,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left})
    new("UITextSizeConstraint",l,{MinTextSize=10,MaxTextSize=max or 22})
    return l
end
local function outline(o,color)
    new("UICorner",o,{CornerRadius=UDim.new(0,8)})
    new("UIStroke",o,{Color=color or C.line,Thickness=1,Transparency=.12})
end
local function button(parent,pos,size,label,fn,color)
    local b=new("TextButton",parent,{Position=pos,Size=size,BackgroundColor3=C.panel,BorderSizePixel=0,Text=label,
        TextColor3=color or C.white,Font=Enum.Font.GothamBold,TextWrapped=true,TextScaled=true,AutoButtonColor=true})
    new("UITextSizeConstraint",b,{MinTextSize=10,MaxTextSize=20})
    outline(b,color or C.line)
    b.Activated:Connect(fn)
    return b
end
local function action(name,arg) remote:FireServer(name,arg) end
local gui=new("ScreenGui",player:WaitForChild("PlayerGui"),{Name="StarRun",ResetOnSpawn=false,DisplayOrder=10,IgnoreGuiInset=false})
local root=box(gui,UDim2.fromScale(0,0),UDim2.fromScale(1,1),C.bg)
local header=text(root,UDim2.fromScale(.045,.015),UDim2.fromScale(.69,.065),"STAR / RUN",30,C.cyan)
header.Font=Enum.Font.GothamBold
local core=text(root,UDim2.fromScale(.73,.015),UDim2.fromScale(.23,.065),"CORES --",19,C.amber)
core.TextXAlignment=Enum.TextXAlignment.Right
local detail=text(root,UDim2.fromScale(.045,.082),UDim2.fromScale(.91,.047),"CONNECTING TO HANGAR",16,C.muted)
local function meter(y,color)
    local track=box(root,UDim2.fromScale(.045,y),UDim2.fromScale(.91,.025),C.line)
    local fill=box(track,UDim2.fromScale(0,0),UDim2.fromScale(1,1),color)
    local label=text(track,UDim2.fromScale(.025,0),UDim2.fromScale(.95,1),"",12,C.white)
    label.TextXAlignment=Enum.TextXAlignment.Center
    label.ZIndex=3
    return track,fill,label
end
local hullTrack,hullFill,hullLabel=meter(.136,C.green)
local shieldTrack,shieldFill,shieldLabel=meter(.17,C.cyan)
local viewport=new("ViewportFrame",root,{Position=UDim2.fromScale(.045,.211),Size=UDim2.fromScale(.91,.579),BackgroundColor3=Color3.fromRGB(8,17,36),
    BorderSizePixel=0,Ambient=Color3.fromRGB(157,183,213),LightColor=Color3.fromRGB(225,242,255),LightDirection=Vector3.new(-1,-2,-1)})
outline(viewport)
local world=new("WorldModel",viewport,{})
local camera=new("Camera",viewport,{})
viewport.CurrentCamera=camera
local function updateCamera()
    local size=viewport.AbsoluteSize
    local aspect=math.max(.2,size.X/math.max(1,size.Y))
    local span=math.max(47,28/aspect)
    camera.FieldOfView=math.clamp(math.deg(2*math.atan(span/144)),12,100)
    camera.CFrame=CFrame.lookAt(Vector3.new(0,72,-5),Vector3.new(0,0,-5),Vector3.new(0,0,-1))
end
viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateCamera)
updateCamera()
local function part(parent,size,color,cf,material,kind)
    return new(kind or "Part",parent,{Size=size,Color=color,CFrame=cf,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,
        Material=material or Enum.Material.Metal})
end
local function ship(kind)
    local m=new("Model",world,{Name=kind})
    local friendly=kind=="player"
    local boss=kind=="boss"
    local scale=boss and 2.4 or (kind=="gunship" and 1.35 or (kind=="scout" and .76 or 1))
    local color=friendly and C.cyan or (boss and C.amber or C.red)
    local steel=friendly and Color3.fromRGB(66,99,143) or Color3.fromRGB(111,52,73)
    local direction=friendly and -1 or 1
    local hull=part(m,Vector3.new(1.4,.65,2.7)*scale,steel,CFrame.new(0,0,0))
    m.PrimaryPart=hull
    part(m,Vector3.new(.63,.38,1.65)*scale,color,CFrame.new(0,.51*scale,.13*direction*scale),Enum.Material.Neon)
    for _,side in ipairs({-1,1}) do
        part(m,Vector3.new(1.8,.32,1.1)*scale,steel,CFrame.new(side*1.26*scale,-.08*scale,-.35*direction*scale)*CFrame.Angles(0,side*direction*.38,0))
        part(m,Vector3.new(.35,.25,.84)*scale,color,CFrame.new(side*1.48*scale,.12*scale,-.8*direction*scale),Enum.Material.Neon)
    end
    part(m,Vector3.new(.65,.32,.85)*scale,color,CFrame.new(0,-.05*scale,-1.65*direction*scale),Enum.Material.Neon)
    if boss then
        for _,side in ipairs({-1,1}) do
            part(m,Vector3.new(.7,.5,2.7)*scale,steel,CFrame.new(side*1.85*scale,0,.1*scale))
            part(m,Vector3.new(.28,.36,1.7)*scale,C.red,CFrame.new(side*1.85*scale,.38*scale,.1*scale),Enum.Material.Neon)
        end
    end
    return m
end
local rng=Random.new(193)
local stars={}
for i=1,88 do
    local size=rng:NextNumber(.045,.17)
    local x,z=rng:NextNumber(-35,35),rng:NextNumber(-37,24)
    local star=part(world,Vector3.new(size,size,size*2),Color3.fromRGB(110,156,203),CFrame.new(x,-4,z),Enum.Material.Neon)
    star.Transparency=rng:NextNumber(.15,.7)
    stars[i]={part=star,x=x,z=z,speed=rng:NextNumber(1.1,6.5)}
end
local own=ship("player")
own:PivotTo(CFrame.new(0,0,12))
local shield=part(world,Vector3.new(5.7,.12,5.7),C.cyan,CFrame.new(0,-.55,12),Enum.Material.Neon)
shield.Shape=Enum.PartType.Cylinder
shield.Size=Vector3.new(.12,5.7,5.7)
shield.CFrame=CFrame.new(0,-.55,12)*CFrame.Angles(0,0,math.pi/2)
shield.Transparency=1
local tracer=part(world,Vector3.new(.12,.12,1),C.cyan,CFrame.new(0,0,0),Enum.Material.Neon)
tracer.Transparency=1
local beam=part(world,Vector3.new(1.6,.25,38),C.red,CFrame.new(0,-.65,-7),Enum.Material.Neon)
beam.Transparency=1
local novaFlash=part(world,Vector3.new(.15,2,2),C.amber,CFrame.new(0,-.4,12)*CFrame.Angles(0,0,math.pi/2),Enum.Material.Neon)
novaFlash.Shape=Enum.PartType.Cylinder; novaFlash.Transparency=1
local hitFlash=part(world,Vector3.new(.13,5.4,5.4),C.red,CFrame.new(0,-.46,12)*CFrame.Angles(0,0,math.pi/2),Enum.Material.Neon)
hitFlash.Shape=Enum.PartType.Cylinder; hitFlash.Transparency=1
local warning=text(root,UDim2.fromScale(.12,.215),UDim2.fromScale(.76,.055),"",20,C.red)
warning.TextXAlignment=Enum.TextXAlignment.Center
warning.ZIndex=4
local bossTrack=box(root,UDim2.fromScale(.18,.276),UDim2.fromScale(.64,.018),C.line)
bossTrack.ZIndex=4; bossTrack.Visible=false
local bossFill=box(bossTrack,UDim2.fromScale(0,0),UDim2.fromScale(1,1),C.red)
bossFill.ZIndex=5
local cue=text(root,UDim2.fromScale(.10,.716),UDim2.fromScale(.80,.055),"",15,C.cyan)
cue.TextXAlignment=Enum.TextXAlignment.Center
cue.ZIndex=4
local xp=text(root,UDim2.fromScale(.045,.797),UDim2.fromScale(.91,.042),"",16,C.muted)
local aegis=button(root,UDim2.fromScale(.045,.85),UDim2.fromScale(.44,.115),"AEGIS",function() action("cast","aegis") end,C.cyan)
local nova=button(root,UDim2.fromScale(.515,.85),UDim2.fromScale(.44,.115),"NOVA",function() action("cast","nova") end,C.amber)
local overlay=box(root,UDim2.fromScale(.06,.225),UDim2.fromScale(.88,.69),C.bg)
overlay.ZIndex=5; outline(overlay)
local title=text(overlay,UDim2.fromScale(.05,.035),UDim2.fromScale(.90,.12),"HANGAR",30,C.cyan)
title.Font=Enum.Font.GothamBold; title.ZIndex=6
local desc=text(overlay,UDim2.fromScale(.05,.155),UDim2.fromScale(.90,.15),"Loading profile...",18,C.muted)
desc.ZIndex=6
local choices={}
local callbacks={}
for i=1,3 do
    local n=i
    local b=button(overlay,UDim2.fromScale(.05,.33+(i-1)*.155),UDim2.fromScale(.90,.13),"",function() if callbacks[n] then callbacks[n]() end end)
    b.ZIndex=6; choices[i]=b
end
local primary=button(overlay,UDim2.fromScale(.05,.815),UDim2.fromScale(.90,.14),"LAUNCH",function() if callbacks[4] then callbacks[4]() end end,C.cyan)
primary.ZIndex=6
local enemies,bullets={},{}
local latest=nil
local oldRun=nil
local shotId=-1
local shotFade=0
local castId=0
local novaFade=0
local hitId=0
local hitFade=0
local function reconcile(objects,items,create)
    local alive={}
    for _,v in ipairs(items) do
        alive[v.id]=true
        local obj=objects[v.id]
        if not obj then
            obj={instance=create(v),x=v.x,z=v.z,targetX=v.x,targetZ=v.z}
            objects[v.id]=obj
        end
        obj.targetX=v.x; obj.targetZ=v.z
    end
    for id,obj in pairs(objects) do
        if not alive[id] then obj.instance:Destroy(); objects[id]=nil end
    end
end
local function clearObjects(objects)
    for id,obj in pairs(objects) do obj.instance:Destroy(); objects[id]=nil end
end
local function setChoice(i,label,fn)
    local b=choices[i]
    b.Visible=label~=nil
    b.Text=label or ""
    callbacks[i]=fn
    b.Active=fn~=nil; b.AutoButtonColor=fn~=nil
end
local function setPrimary(label,fn)
    primary.Visible=label~=nil
    primary.Text=label or ""
    primary.Active=fn~=nil; primary.AutoButtonColor=fn~=nil
    callbacks[4]=fn
end
local function draw(s)
    latest=s
    local r=s.run
    core.Text=string.format("CORES %d",s.profile.cores)
    header.Text=r and "DEBRIS BELT / 01" or "STAR / RUN"
    detail.Text=r and string.format("LEVEL %d  /  %02d:%02d  /  %d KILLS",r.level,math.floor(r.t/60),math.floor(r.t%60),r.kills)
        or (s.practice and "TEMPORARY PRACTICE  /  SAVES OFF" or "VANGUARD  /  FLIGHT CONTROL")
    hullTrack.Visible=r~=nil; shieldTrack.Visible=r~=nil
    aegis.Visible=r~=nil and r.phase=="combat"; nova.Visible=aegis.Visible
    xp.Visible=r~=nil
    overlay.Visible=not r or r.phase~="combat"
    warning.Text=""
    cue.Text=""
    bossTrack.Visible=false
    if r then
        if not oldRun then shotId=-1; castId=0; novaFade=0; hitId=0; hitFade=0 end
        hullFill.Size=UDim2.fromScale(math.clamp(r.hull/r.maxHull,0,1),1)
        shieldFill.Size=UDim2.fromScale(math.clamp(r.shield/r.maxShield,0,1),1)
        hullLabel.Text=string.format("HULL  %d / %d",math.ceil(r.hull),r.maxHull)
        shieldLabel.Text=string.format("SHIELD  %d / %d",math.ceil(r.shield),r.maxShield)
        xp.Text=string.format("XP %d / %d%s",r.xp,r.need,r.boss and "   /   HARVESTER" or "")
        aegis.Text=r.aegis<=0 and "AEGIS\nREADY" or ("AEGIS\n"..math.ceil(r.aegis).."s")
        nova.Text=r.nova<=0 and "NOVA\nREADY" or ("NOVA\n"..math.ceil(r.nova).."s")
        aegis.TextColor3=r.aegis<=0 and C.cyan or C.muted
        nova.TextColor3=r.nova<=0 and C.amber or C.muted
        shield.Transparency=r.guard>0 and .68 or 1
        beam.Transparency=r.beam>0 and .66 or 1
        if r.phase=="combat" then
            warning.Text=r.beam>0 and string.format("BEAM CHARGING  %.1fs",r.beam) or (r.boss and "HARVESTER" or "")
            if r.beam>0 then cue.Text="Use Aegis just before the beam fires."
            elseif r.t<5 then cue.Text="Weapons fire automatically."
            elseif r.t<10 then cue.Text="Aegis blocks enemy damage."
            elseif r.t<16 then cue.Text="Nova hits every enemy on the field."
            elseif r.t<24 then cue.Text="Destroy formations. Draft upgrades to grow."
            elseif r.t<55 and r.t>=49 then cue.Text="Heavy contact approaching."
            end
        end
        if r.hitId~=hitId then
            hitId=r.hitId
            hitFade=.30
            hitFlash.Color=r.lastHit=="hull" and C.red or (r.lastHit=="blocked" and C.green or C.cyan)
        end
        if r.phase=="combat" and r.boss then
            for _,enemy in ipairs(r.enemies) do
                if enemy.kind=="boss" then
                    bossTrack.Visible=true
                    bossFill.Size=UDim2.fromScale(math.clamp(enemy.hp/enemy.maxHp,0,1),1)
                    break
                end
            end
        end
        if r.castId~=castId then
            castId=r.castId
            if r.lastCast=="nova" then novaFade=.65 end
        end
        reconcile(enemies,r.enemies,function(v) return ship(v.kind) end)
        reconcile(bullets,r.bullets,function(v)
            return part(world,Vector3.new(.24,.24,.87),C.red,CFrame.new(v.x,.4,v.z),Enum.Material.Neon)
        end)
        if r.shotId>0 and r.shotId~=shotId then
            shotId=r.shotId
            local a,b=Vector3.new(0,.65,11),Vector3.new(r.shotX,.65,r.shotZ)
            tracer.Size=Vector3.new(.105,.105,(a-b).Magnitude)
            tracer.CFrame=CFrame.lookAt((a+b)/2,b)
            tracer.Transparency=.05
            shotFade=.16
        end
        if r.phase=="draft" then
            title.Text="LEVEL "..r.level.." / UPGRADE"
            desc.Text="Choose one. Combat is paused."
            for i=1,3 do
                local id=r.offers[i]
                local found=nil
                for _,u in ipairs(Run.Upgrades) do if u.id==id then found=u; break end end
                setChoice(i,found and (found.name.."  •  "..found.description) or nil,found and function() action("choose",id) end or nil)
            end
            setPrimary(nil,nil)
        elseif r.phase=="ended" then
            title.Text=r.win and "HARVESTER DEFEATED" or "RUN COMPLETE"
            title.TextColor3=r.win and C.green or C.cyan
            desc.Text=r.reason.."  •  "..r.kills.." kills  •  +"..r.cores.." Cores\n"..(s.message or "")
            for i=1,3 do setChoice(i,nil,nil) end
            if s.busy then setPrimary("SAVING...",nil)
            elseif s.settled then setPrimary("RETURN TO HANGAR",function() action("hangar") end)
            else setPrimary("RETRY SAVE",function() action("settle") end) end
        end
    else
        clearObjects(enemies); clearObjects(bullets); shield.Transparency=1; beam.Transparency=1; tracer.Transparency=1; novaFlash.Transparency=1; novaFade=0; hitFlash.Transparency=1; hitFade=0
        title.Text="THE HANGAR"; title.TextColor3=C.cyan
        desc.Text=s.loading and "Loading your pilot profile..." or ((s.message~="" and s.message) or "Auto-fire is active. Time Aegis and Nova. Earn Cores to upgrade.")
        for i,u in ipairs(Run.Hangar) do
            local rank=s.profile.hangar[u.id] or 0
            local cost=Run.cost(rank)
            local can=not s.loading and not s.busy and not s.pendingPurchase and rank<10 and s.profile.cores>=cost
            local id=u.id
            local label=u.name.."  "..rank.."/10  •  "..u.description.."  •  "..(rank>=10 and "MAX" or cost.." C")
            setChoice(i,label,can and function() action("buy",id) end or nil)
            choices[i].TextColor3=can and C.white or C.muted
        end
        if s.loading or s.busy then setPrimary("LOADING...",nil)
        elseif s.pendingPurchase then setPrimary("RETRY PURCHASE SAVE",function() action("retryPurchase") end)
        else setPrimary("LAUNCH / DEBRIS BELT",function() action("launch") end) end
    end
    if r and r.phase=="draft" then
        title.TextColor3=C.cyan
        for _,b in ipairs(choices) do b.TextColor3=C.white end
    end
    oldRun=r
end
for i=1,3 do setChoice(i,nil,nil) end
setPrimary("CONNECTING...",nil)
remote.OnClientEvent:Connect(draw)
task.spawn(function()
    while not latest do action("ready"); task.wait(1) end
end)
UIS.InputBegan:Connect(function(input,processed)
    if processed or not latest or not latest.run then return end
    if input.KeyCode==Enum.KeyCode.One then action("cast","aegis")
    elseif input.KeyCode==Enum.KeyCode.Two then action("cast","nova") end
end)
RunService.RenderStepped:Connect(function(dt)
    dt=math.min(dt,.05)
    local combat=latest and latest.run and latest.run.phase=="combat"
    if combat then
        for _,v in ipairs(stars) do
            v.z+=v.speed*dt
            if v.z>25 then v.z=-38 end
            v.part.Position=Vector3.new(v.x,-4,v.z)
        end
    end
    local alpha=1-math.exp(-dt*14)
    for _,o in pairs(enemies) do
        o.x+=(o.targetX-o.x)*alpha; o.z+=(o.targetZ-o.z)*alpha
        o.instance:PivotTo(CFrame.new(o.x,0,o.z))
    end
    for _,o in pairs(bullets) do
        o.x+=(o.targetX-o.x)*alpha; o.z+=(o.targetZ-o.z)*alpha
        o.instance.Position=Vector3.new(o.x,.4,o.z)
    end
    if hitFade>0 then
        hitFade=math.max(0,hitFade-dt)
        hitFlash.Transparency=1-.6*hitFade/.30
    else hitFlash.Transparency=1 end
    if novaFade>0 then
        novaFade=math.max(0,novaFade-dt)
        local radius=2+48*(1-novaFade/.65)
        novaFlash.Size=Vector3.new(.15,radius,radius)
        novaFlash.Transparency=1-.48*novaFade/.65
    else novaFlash.Transparency=1 end
    if shotFade>0 then
        shotFade=math.max(0,shotFade-dt)
        tracer.Transparency=1-shotFade/.16
    end
end)
