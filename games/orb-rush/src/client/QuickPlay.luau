-- Lobby essentials and an independent, two-page, full-focus ballot.
local RS=game:GetService("ReplicatedStorage")
local Rules=require(RS.Shared.Rules)
local Arcade=require(RS.Shared.Arcade)
local B=require(RS.Shared.TrialBallot)
local GuiService=game:GetService("GuiService")
local UIS=game:GetService("UserInputService")
local client=game:GetService("RunService"):IsClient()
local UI=require(script.Parent.UI)
local InvitePrompt=require(script.Parent.InvitePrompt)
local C={}
local names={stadium="Neon Stadium",sky="Sky Circuit",temple="Lost Temple",reactor="Reactor Core",frost="Frost Station",harbor="Sunset Harbor"}
local specialties={stadium="Fast straights",sky="Elevated routes",temple="Timed gates",reactor="Power surges",frost="Ice & glide",harbor="Relay routes"}
local accents={stadium=Color3.fromRGB(66,230,255),sky=Color3.fromRGB(125,169,255),temple=Color3.fromRGB(100,237,164),reactor=Color3.fromRGB(255,138,91),frost=Color3.fromRGB(139,225,255),harbor=Color3.fromRGB(255,187,102)}
local function gamepad() return client and UIS:GetLastInputType().Name:sub(1,7)=="Gamepad" end
-- Original inventory thumbnails, one per existing arena; no new uploads.
-- Owner-approved promotional atlas, uploaded and approved by Roblox.
-- Source is a six-cell atlas in order solo, teams, vault, haul, coop, power.
-- Use Roblox actual stored texture width and height, not original upload dimensions.
local modeAtlas={id="137780492120230",width=1024,height=1024}
local modeAtlasOrder={solo=1,teams=2,vault=3,haul=4,coop=5,power=6}
local thumbnails={stadium="116149615513703",sky="136899130495937",temple="75491130511535",reactor="107475993403235",frost="88796638685902",harbor="139770746984926"}
-- Mode illustrations are native, resolution-independent, original vector scenes.
-- Each scene depicts the objective rather than a generic numeral or star.
local function art(parent,id,accent,isMap)
    local v=UI.new("Frame",parent,{Name="Choice illustration",BackgroundColor3=Color3.fromRGB(13,26,43),BorderSizePixel=0,ZIndex=12,ClipsDescendants=true})
    UI.round(v,7)
    local canvas=UI.new("Frame",v,{Name="Illustration canvas",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=12})
    UI.new("UIAspectRatioConstraint",canvas,{AspectRatio=16/9,AspectType=Enum.AspectType.FitWithinMaxSize})
    local navy=Color3.fromRGB(13,26,43)
    local dark=accent:Lerp(navy,.72)
    local pale=accent:Lerp(Color3.new(1,1,1),.35)
    local gold=Color3.fromRGB(255,204,87)
    local white=Color3.fromRGB(237,249,255)
    local cyan=UI.color.cyan
    local function shape(x,y,w,h,col,r,rot,alpha,z)
        local f=UI.new("Frame",canvas,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),BackgroundColor3=col,BackgroundTransparency=alpha or 0,BorderSizePixel=0,Rotation=rot or 0,ZIndex=z or 13})
        if r then UI.new("UICorner",f,{CornerRadius=UDim.new(r,0)}) end; return f
    end
    local function glow(x,y,r,col)
        shape(x,y,r*1.5,r*1.5*16/9,col,.5,nil,.83,13)
        shape(x,y,r,r*16/9,col,.5,nil,0,14)
        shape(x-r*.12,y-r*.24,r*.28,r*.28*16/9,white,.5,nil,.15,15)
    end
    local function line(x1,y1,x2,y2,col,thick,alpha,z)
        local dx,dy=(x2-x1),(y2-y1)*9/16
        local length=math.sqrt(dx*dx+dy*dy)
        return shape((x1+x2)/2,(y1+y2)/2,length,thick,col,.5,math.deg(math.atan2(dy,dx)),alpha,z)
    end
    local function ring(x,y,r,col,z)
        shape(x,y,r,r*.35,col,.5,nil,.16,z or 13)
        shape(x,y,r*.72,r*.19,navy,.5,nil,0,(z or 13)+1)
    end
    local function vault(x,y,col,scale)
        local t=scale or 1
        ring(x,y+.13*t,.29*t,col,13)
        shape(x,y-.015*t,.19*t,.31*t,col,.12,nil,0,14)
        shape(x,y-.03*t,.135*t,.21*t,dark,.12,nil,0,15)
        shape(x,y-.03*t,.10*t,.05*t,white,.25,nil,.10,16)
        glow(x,y-.205*t,.055*t,col)
    end
    local function runner(x,y,col,scale,dir)
        local t=scale or 1; dir=dir or 1
        local function S(dx,dy,w,h,c,r,rot,z) return shape(x+dx*t*dir,y+dy*t,w*t,h*t,c,r,(rot or 0)*dir,nil,z) end
        S(-.075,.18,.18,.055,col,.5,0,13).BackgroundTransparency=.5
        S(.012,-.205,.08,.13,pale,.35,0,16).BackgroundColor3=col:Lerp(white,.38)
        S(.01,-.198,.076,.036,navy,.22,0,17)
        S(0,-.055,.10,.16,col,.13,-13,16)
        S(-.078,-.053,.045,.14,col,.25,-58,15)
        S(.08,-.05,.047,.14,col,.25,55,15)
        S(-.040,.09,.045,.18,col,.25,-42,15)
        S(.053,.11,.05,.20,col,.25,42,15)
        S(-.103,.19,.08,.04,white,.20,0,16); S(.105,.19,.08,.04,white,.20,0,16)
    end
    -- Dark gradient, understated motion streaks, a common illuminated floor.
    local bg=shape(.5,.5,1,1,dark,nil,nil,0,12)
    UI.new("UIGradient",bg,{Rotation=28,Color=ColorSequence.new(navy,accent:Lerp(navy,.42))})
    for k=1,5 do line(.03,.17+k*.12,.97,.05+k*.12,accent,.008,.87,13) end
    shape(.5,.87,.94,.18,navy,.2,nil,.16,13)
    line(.06,.80,.94,.80,accent,.012,.5,14)
    if isMap then
        -- Real approved inventory art; the procedural base remains as a loading fallback.
        ring(.5,.65,.70,accent); glow(.5,.36,.15,accent)
        local img=UI.new("ImageLabel",v,{Name="Original arena thumbnail",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Image="rbxassetid://"..thumbnails[id],ScaleType=Enum.ScaleType.Fit,ZIndex=18})
        UI.round(img,7)
    elseif id=="solo" then
        vault(.79,.49,gold,.85); runner(.39,.47,cyan,1.08,1)
        glow(.20,.29,.055,cyan); glow(.59,.40,.065,gold)
        line(.08,.57,.26,.57,cyan,.026,.3,15); line(.11,.65,.30,.65,cyan,.014,.45,15)
    elseif id=="teams" then
        vault(.22,.52,cyan,.72); vault(.78,.52,gold,.72)
        runner(.36,.44,cyan,.72,1); runner(.64,.44,gold,.72,-1)
        line(.5,.16,.5,.78,white,.016,.62,14); glow(.49,.32,.055,gold)
        glow(.41,.68,.04,cyan); glow(.59,.68,.04,gold)
    elseif id=="vault" then
        line(.18,.71,.82,.29,gold,.023,.27,14)
        for _,p in ipairs({{.22,.65},{.38,.55},{.55,.45},{.70,.35}}) do glow(p[1],p[2],.028,gold) end
        vault(.74,.42,gold,1.0); runner(.29,.51,cyan,.85,1)
        line(.12,.48,.24,.48,cyan,.02,.4,15)
    elseif id=="haul" then
        vault(.77,.49,accent,.9)
        runner(.28,.49,accent,.9,1)
        for row=1,3 do for col=1,4 do glow(.43+col*.055,.21+row*.095,.029,(row==3 and gold or pale)) end end
        shape(.54,.66,.28,.063,navy,.22,nil,0,14); shape(.54,.66,.26,.043,accent,.5,nil,0,15)
    elseif id=="coop" then
        vault(.5,.47,accent,1.05); runner(.20,.52,cyan,.72,1); runner(.80,.52,gold,.72,-1)
        for _,x in ipairs({.33,.67}) do glow(x,.29,.045,accent) end
        shape(.5,.78,.38,.06,navy,.5,nil,0,15); shape(.455,.78,.28,.04,accent,.5,nil,0,16)
    else
        runner(.49,.50,accent,1,1)
        for _,p in ipairs({{.20,.29},{.76,.27},{.76,.68}}) do
            shape(p[1],p[2],.13,.20,accent,.25,25,.3,14); glow(p[1],p[2],.046,gold)
        end
        line(.12,.57,.31,.57,gold,.027,.28,15); line(.65,.52,.89,.46,accent,.023,.18,15)
        line(.57,.10,.43,.28,gold,.04,0,16); line(.43,.28,.54,.28,gold,.04,0,16); line(.54,.28,.40,.43,gold,.04,0,16)
    end
    if not isMap and modeAtlas.id~="" then
        local index=modeAtlasOrder[id]-1
        local x=math.floor(index%2*modeAtlas.width/2)
        local y=math.floor(math.floor(index/2)*modeAtlas.height/3)
        local right=math.floor((index%2+1)*modeAtlas.width/2)
        local bottom=math.floor((math.floor(index/2)+1)*modeAtlas.height/3)
        local picture=UI.new("ImageLabel",v,{Name="Mode promotional artwork",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Image="rbxassetid://"..modeAtlas.id,ImageRectOffset=Vector2.new(x+2,y+2),ImageRectSize=Vector2.new(right-x-4,bottom-y-4),ScaleType=Enum.ScaleType.Fit,ZIndex=18})
        UI.round(picture,7)
    end
    return v
end
function C.create(gui,action)
    local c=UI.color
    local self={page="arena",opened=false,eligible=false}
    local dock=UI.card(gui,"Quick play dock",UDim2.new(),UDim2.new())
    dock.BackgroundTransparency=.04
    local function control(parent,name,text,color)
        local b=UI.button(parent,name,text,UDim2.new(),UDim2.new(),color); b.TextSize=14; b.TextWrapped=false; return b
    end
    local queue=control(dock,"Queue toggle","PLAY",c.selected); queue.Font=UI.font.display
    local status=UI.label(dock,"Round status","",UDim2.new(),UDim2.new(),15,c.cyan,true); status.Visible=false
    local goal=UI.label(dock,"Daily goal","",UDim2.new(),UDim2.new(),12,c.muted,false)
    local invite=control(dock,"Invite friends","Invite")
    local locker=control(dock,"Open locker","Locker")
    local goals=control(dock,"Open goals","Goals")
    local career=control(dock,"Profile","Profile")
    local context=UI.card(gui,"Round action",UDim2.new(),UDim2.new()); context.Visible=false
    local open=control(context,"Vote chooser","VOTE",c.selected)
    local watch=control(context,"Spectate","Watch")
    local jump=control(context,"Jump in","JUMP IN",c.selected); jump.Font=UI.font.display; jump.Visible=false
    jump.Activated:Connect(function() action:FireServer("jumpIn") end)
    -- Compatibility handles; actual Repeat and Rankings controls are in Profile.
    local auto=control(dock,"Auto join","Repeat off"); auto.Visible=false; auto.Active=false; auto.Selectable=false
    local ranks=control(dock,"Open ranks","Ranks"); ranks.Visible=false; ranks.Active=false; ranks.Selectable=false
    invite.Activated:Connect(function()
        InvitePrompt.prompt(invite,"invite_lobby","Race me in Orb Rush!","Invite")
    end)
    local shade=UI.new("TextButton",gui,{Name="Vote backdrop",Position=UDim2.new(),Size=UDim2.fromScale(1,1),Text="",BackgroundColor3=Color3.fromRGB(5,10,18),BackgroundTransparency=.24,AutoButtonColor=false,BorderSizePixel=0,Selectable=false,ZIndex=9,Visible=false,Modal=true})
    local panel=UI.card(gui,"Round vote",UDim2.new(),UDim2.new()); panel.Visible=false; panel.ZIndex=10
    local title=UI.label(panel,"Heading","MAP VOTE",UDim2.new(),UDim2.new(),20,c.white,true,Enum.TextXAlignment.Left); title.ZIndex=11; title.Font=UI.font.display
    local subtitle=UI.label(panel,"Stage detail","Choose the next arena",UDim2.new(),UDim2.new(),13,c.muted,false,Enum.TextXAlignment.Left); subtitle.ZIndex=11
    local timer=UI.label(panel,"Vote timer","8s",UDim2.new(),UDim2.new(),24,c.cyan,true); timer.ZIndex=11; timer.Font=UI.font.display
    local close=control(panel,"Close voting","Close"); close.ZIndex=11
    local footer=UI.label(panel,"Vote status","",UDim2.new(),UDim2.new(),13,c.muted,false); footer.ZIndex=11; footer.Visible=false
    local progress=UI.new("Frame",panel,{Name="Stage progress track",BackgroundColor3=c.panel,BorderSizePixel=0,ZIndex=11})
    local fill=UI.new("Frame",progress,{Name="Stage progress",Size=UDim2.fromScale(1,1),BackgroundColor3=c.cyan,BorderSizePixel=0,ZIndex=12})
    local mapButtons,modeButtons={},{}
    local function tile(id,heading,caption,accent,isMap)
        local b=control(panel,id,""); b.ZIndex=11; b.Text=""; b.Visible=false; b.Selectable=false; b.Active=false
        local stroke=UI.edge(b,accent,.65,2)
        local preview=art(b,id,accent,isMap)
        local label=UI.label(b,"Choice",heading,UDim2.new(),UDim2.new(),18,c.white,true,Enum.TextXAlignment.Left); label.ZIndex=19; label.TextWrapped=true; label.Font=UI.font.display
        local sub=UI.label(b,"Info",caption,UDim2.new(),UDim2.new(),13,c.muted,false,Enum.TextXAlignment.Left); sub.ZIndex=19
        local count=UI.label(b,"Votes","",UDim2.new(),UDim2.new(),13,c.white,true,Enum.TextXAlignment.Right); count.ZIndex=19; count.Visible=false
        local selected=UI.label(b,"Vote selection","",UDim2.new(),UDim2.new(),12,c.white,true,Enum.TextXAlignment.Center); selected.ZIndex=20
        selected.BackgroundTransparency=.10; selected.BackgroundColor3=c.dark; UI.round(selected,5); selected.Visible=false
        return {button=b,title=label,sub=sub,count=count,selected=selected,preview=preview,stroke=stroke,accent=accent,heading=heading,caption=caption,id=id}
    end
    for _,id in ipairs(Rules.Maps) do
        local e=tile(id,names[id],specialties[id],accents[id],true); mapButtons[id]=e
        e.button.Activated:Connect(function() self.choose("arena",id) end)
    end
    for _,id in ipairs(Arcade.ModeOrder) do
        local e=tile(id,B.modeNames[id],B.modeGoals[id],UI.mode[id],false); modeButtons[id]=e
        e.button.Activated:Connect(function() self.choose("mode",id) end)
    end
    if client then
        task.spawn(function()
            local images={}
            for _,e in pairs(mapButtons) do table.insert(images,e.preview["Original arena thumbnail"]) end
            local modeImage=modeButtons.solo.preview:FindFirstChild("Mode promotional artwork"); if modeImage then table.insert(images,modeImage) end
            pcall(function() game:GetService("ContentProvider"):PreloadAsync(images) end)
        end)
    end
    local function activeEntries()
        local s=self.lastState or {}
        local entries=self.page=="arena" and mapButtons or modeButtons
        local ids=self.page=="arena" and (s.mapChoices or {}) or Arcade.ballotOrder(s.eventMode)
        local list={}; for _,id in ipairs(ids) do if entries[id] then table.insert(list,entries[id]) end end
        return list
    end
    local function focus()
        if not client then return end
        local s=self.lastState or {}; local list=activeEntries()
        local id=if self.page=="arena" then s.vote else s.modeVote
        local e=list[1]
        for _,entry in ipairs(list) do if entry.id==id then e=entry end end
        if e and (gamepad() or (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel))) then GuiService.SelectedObject=e.button end
    end
    local function cards()
        local p=self.plan; local list=activeEntries()
        for _,entries in ipairs({mapButtons,modeButtons}) do
            for _,e in pairs(entries) do e.button.Visible=false; e.button.Active=false; e.button.Selectable=false end
        end
        if not p then return end
        local cols,h=p.cols,p.cardHeight
        local cw=p.panel.w/cols-10
        for i,e in ipairs(list) do
            e.button.Visible=true; e.button.Active=true; e.button.Selectable=true
            e.button.Position=UDim2.new((i-1)%cols/cols,5,0,p.rowY+math.floor((i-1)/cols)*(h+6))
            e.button.Size=UDim2.new(1/cols,-10,0,h)
            local stacked=cols==1
            local small=cw<140
            local compact=p.compact and not stacked
            if stacked then
                local aw=math.floor(cw*.47)
                e.preview.Position=UDim2.fromOffset(4,4); e.preview.Size=UDim2.fromOffset(aw-6,h-8)
                e.title.Position=UDim2.fromOffset(aw+5,6); e.title.Size=UDim2.fromOffset(cw-aw-12,math.min(40,h-38)); e.title.TextSize=cw<310 and 14 or 17
                e.sub.Position=UDim2.fromOffset(aw+5,math.min(46,h-36)); e.sub.Size=UDim2.fromOffset(cw-aw-12,17); e.sub.TextSize=11; e.sub.Visible=h>=77
                e.count.Position=UDim2.fromOffset(aw+5,h-22); e.count.Size=UDim2.fromOffset(cw-aw-12,18); e.count.TextSize=12
                e.selected.Position=UDim2.fromOffset(7,7); e.selected.Size=UDim2.fromOffset(math.min(90,aw-10),22)
            elseif compact then
                -- Phone ballot: thumbnail, one-line title, vote count.
                local ah=math.max(20,h-50)
                e.preview.Position=UDim2.fromOffset(4,4); e.preview.Size=UDim2.new(1,-8,0,ah)
                e.title.Position=UDim2.fromOffset(7,ah+6); e.title.Size=UDim2.new(1,-14,0,22); e.title.TextSize=small and 11 or 13
                e.sub.Visible=false
                e.count.Position=UDim2.new(0,7,1,-19); e.count.Size=UDim2.new(1,-14,0,16); e.count.TextSize=11
                e.selected.Position=UDim2.fromOffset(7,7); e.selected.Size=UDim2.fromOffset(math.min(90,cw-14),22)
            else
                local textH=small and 52 or 67
                local ah=math.max(20,h-textH-6)
                e.preview.Position=UDim2.fromOffset(4,4); e.preview.Size=UDim2.new(1,-8,0,ah)
                e.title.Position=UDim2.fromOffset(7,ah+7); e.title.Size=UDim2.new(1,-14,0,small and 25 or 28); e.title.TextSize=small and 11 or (cw<220 and 15 or 18)
                e.sub.Position=UDim2.fromOffset(7,ah+36); e.sub.Size=UDim2.new(1,-14,0,16); e.sub.TextSize=cw<220 and 11 or 13
                e.sub.Visible=not small and h>=105
                e.count.Position=UDim2.new(0,7,1,-19); e.count.Size=UDim2.new(1,-14,0,16); e.count.TextSize=small and 10 or 13
                e.selected.Position=UDim2.fromOffset(7,7); e.selected.Size=UDim2.fromOffset(math.min(90,cw-14),22)
            end
            e.selected.TextSize=small and 11 or 14
            e.button.NextSelectionLeft=(i-1)%cols~=0 and list[i-1] and list[i-1].button or nil
            e.button.NextSelectionRight=i%cols~=0 and list[i+1] and list[i+1].button or nil
            e.button.NextSelectionUp=list[i-cols] and list[i-cols].button or close
            e.button.NextSelectionDown=list[i+cols] and list[i+cols].button or close
        end
        close.NextSelectionDown=list[1] and list[1].button or nil
    end
    function self.choose(category,id)
        local s=self.lastState
        if not self.eligible or not self.opened or not s or self.page~=category then return false end
        local deadline=category=="arena" and s.mapVoteEndsAt or s.endsAt
        if deadline and workspace:GetServerTimeNow()>=deadline then return false end
        local allowed=category=="arena" and s.mapChoices or Arcade.ballotOrder(s.eventMode)
        if not allowed or not table.find(allowed,id) then return false end
        self.pending=id; self.pendingAt=os.clock(); action:FireServer(category=="arena" and "vote" or "mode",id); self.refresh()
        return true
    end
    -- Dock headline row. Not queued: PLAY dominates. Queued (auto-join): the
    -- next-match status is the headline and Sit out is a smaller button.
    function self.arrangeHead()
        local narrow=self.narrowDock
        local s=self.lastState
        if s and s.queued and status.Visible then
            status.Position=UDim2.fromOffset(8,4); status.Size=UDim2.new(.64,-10,0,48)
            status.TextSize=narrow and 16 or 20; status.Font=UI.font.display
            status.TextColor3=c.white; status.TextXAlignment=Enum.TextXAlignment.Left
            queue.Position=UDim2.new(.64,0,0,6); queue.Size=UDim2.new(.36,-6,0,44)
            queue.TextSize=narrow and 13 or 15; queue.Font=UI.font.heading
        else
            status.Position=UDim2.new(.62,2,0,4); status.Size=UDim2.new(.38,-6,0,48)
            status.TextSize=narrow and 11 or 14; status.Font=UI.font.heading
            status.TextColor3=c.cyan; status.TextXAlignment=Enum.TextXAlignment.Center
            queue.Position=UDim2.fromOffset(4,4); queue.Size=UDim2.new(status.Visible and .62 or 1,-8,0,48)
            queue.TextSize=narrow and 21 or 25; queue.Font=UI.font.display
        end
    end
    function self.layout(p)
        self.plan=p; self.replacesDock=true
        local function put(obj,r) obj.Position=UDim2.fromOffset(r.x,r.y); obj.Size=UDim2.fromOffset(r.w,r.h) end
        put(dock,p.dock); put(panel,p.panel); put(context,p.context)
        shade.BackgroundTransparency=p.compact and .6 or .24 -- lighter dim around the phone ballot
        open.Size=UDim2.fromScale(1,1)
        self.narrowDock=p.dock.w<340
        status.TextWrapped=true
        self.arrangeHead()
        local shortcuts={invite,locker,goals,career}
        for i,b in ipairs(shortcuts) do
            b.Position=UDim2.new((i-1)/4,4,0,55); b.Size=UDim2.new(1/4,-8,0,44)
            b.TextSize=p.dock.w<340 and 12 or 14
            b.BackgroundColor3=c.panel; b.TextColor3=c.muted
            b.NextSelectionLeft=shortcuts[i-1]; b.NextSelectionRight=shortcuts[i+1]; b.NextSelectionUp=queue
        end
        queue.NextSelectionLeft=nil; queue.NextSelectionRight=nil; queue.NextSelectionDown=locker
        queue.NextSelectionUp=open
        goal.Position=UDim2.fromOffset(6,100); goal.Size=UDim2.new(1,-12,0,14); goal.TextSize=p.dock.w<340 and 10 or 12
        title.Position=UDim2.fromOffset(10,3); title.Size=UDim2.new(1,-120,0,28); title.TextSize=p.panel.w<340 and 14 or 21
        subtitle.Position=UDim2.fromOffset(10,31); subtitle.Size=UDim2.new(1,-20,0,24); subtitle.TextSize=p.panel.w<340 and 11 or 14
        timer.Position=UDim2.new(1,-116,0,2); timer.Size=UDim2.fromOffset(52,40); timer.TextSize=22
        close.Position=UDim2.new(1,-60,0,2); close.Size=UDim2.fromOffset(56,44)
        subtitle.Size=UDim2.new(1,-120,0,23)
        progress.Position=UDim2.fromOffset(8,58); progress.Size=UDim2.new(1,-16,0,4)
        footer.Position=UDim2.fromOffset(8,p.footerY); footer.Size=UDim2.new(1,-16,0,24); footer.TextSize=p.panel.w<340 and 11 or 13
        cards(); self.refresh()
    end
    function self.sync(voting)
        local was=panel.Visible
        panel.Visible=voting; shade.Visible=voting
        if client and not voting and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then GuiService.SelectedObject=nil end
        if voting and (not was or self.focusPending) then self.focusPending=false; focus() end
    end
    -- Round action row while a round is on: Jump in (when a robot can be
    -- replaced) with Watch beside it, or Watch on its own.
    function self.roundActions(canWatch,canJump)
        jump.Visible=canJump; jump.Active=canJump; jump.Selectable=canJump
        jump.Size=UDim2.new(.62,-3,1,0)
        watch.Position=canJump and UDim2.new(.62,3,0,0) or UDim2.new()
        watch.Size=canJump and UDim2.new(.38,-3,1,0) or UDim2.fromScale(1,1)
        jump.NextSelectionRight=watch; jump.NextSelectionDown=queue
        watch.NextSelectionLeft=canJump and jump or nil
        return canJump and jump or (canWatch and watch or nil)
    end
    function self.setOpen(value)
        self.opened=value==true and self.eligible
        self.focusPending=self.opened
        self.sync(self.opened); self.refresh()
        if self.changed then self.changed(self.opened) end
        if not self.opened and gamepad() and self.eligible then GuiService.SelectedObject=open end
    end
    function self.refresh()
        local s=self.lastState; if not s then return end
        local t=workspace:GetServerTimeNow()
        local remain=math.max(0,math.ceil(s.endsAt and s.endsAt-t or s.seconds or 0))
        local stageDeadline=self.page=="arena" and s.mapVoteEndsAt or s.endsAt
        local duration=self.page=="arena" and Rules.MapVoteSeconds or Rules.ModeVoteSeconds
        local stageRemain=stageDeadline and math.max(0,math.ceil(stageDeadline-t)) or 0
        local text=B.dockStatus(s,remain,stageRemain,Rules.ResultsSeconds,Rules.Intermission,Rules.VoteBreather)
        if s.queued and text=="" then text="Queued for the next match" end
        status.Text=text
        status.Visible=text~=""
        self.arrangeHead()
        title.Text=self.page=="arena" and "1 / 2  MAP VOTE" or "2 / 2  MODE VOTE"
        -- Give the locked arena a brief confirmation without taking a single
        -- millisecond away from the already-running mode ballot.
        local winnerMoment=self.page=="mode" and s.lockedMap and s.mapVoteEndsAt and t>=s.mapVoteEndsAt and t<s.mapVoteEndsAt+1.5
        subtitle.Text=self.page=="arena" and "Choose the next arena" or ((winnerMoment and "✓ " or "Arena: ")..(names[s.lockedMap] or "Selecting…"))
        subtitle.TextColor3=winnerMoment and c.gold or c.muted
        subtitle.Font=winnerMoment and UI.font.display or UI.font.body
        open.Text=(self.page=="arena" and "Map vote" or "Mode vote").."  •  "..stageRemain.."s"
        timer.Text=stageRemain.."s"; timer.TextColor3=stageRemain<=3 and c.gold or c.cyan
        fill.Size=UDim2.fromScale(math.clamp(stageDeadline and (stageDeadline-t)/duration or 0,0,1),1); fill.BackgroundColor3=timer.TextColor3
        queue.Text=s.queued and "Sit out" or "PLAY"; queue.BackgroundColor3=s.queued and c.button or c.selected
        auto.Text=s.autoJoin and "Repeat on" or "Repeat off"
        local mission=nil
        for _,m in ipairs(s.profile and s.profile.daily or {}) do if not m.done then mission=m; break end end
        local labels={daily_matches="Matches",daily_bank="Banked points",daily_orbs="Orbs collected"}
        goal.Text=mission and ("Daily: "..(labels[mission.id] or mission.name).." "..mission.value.."/"..mission.goal.."  +"..mission.xp.." XP") or "Daily goals"
        if s.activity and s.activity.start then goal.Text="Orb Sprint  "..(s.activity.next-1).."/"..#s.activity.order.."  •  "..math.max(0,math.ceil(s.activity.deadline-t)).."s"
        elseif s.trial and s.trial.start then goal.Text="Parkour  "..(s.trial.next-1).."/"..(s.trialCount or 11).."  •  "..string.format("%.1fs",t-s.trial.start) end
        local picked=if self.page=="arena" then s.vote else s.modeVote
        if self.pending==picked or (self.pendingAt and os.clock()-self.pendingAt>1.2) then self.pending=nil; self.pendingAt=nil end
        local counts=self.page=="arena" and s.counts or s.modeCounts
        for _,e in ipairs(activeEntries()) do
            local selected=picked==e.id
            local n=(counts or {})[e.id] or 0
            e.button.BackgroundColor3=selected and c.selected or c.button; e.stroke.Transparency=selected and 0 or .65
            e.stroke.Color=selected and c.cyan or e.accent; e.title.TextColor3=selected and c.cyan or c.white
            e.count.Text=n>0 and (tostring(n).." vote"..(n==1 and "" or "s")) or ""
            e.count.Visible=n>0
            local isEvent=self.page=="mode" and e.id~="solo" and e.id~="teams"
            e.selected.Text=self.pending==e.id and "…" or (selected and (e.selected.Size.X.Offset<66 and "✓" or "✓ PICKED") or (isEvent and "EVENT" or ""))
            e.selected.BackgroundColor3=selected and c.cyan or c.dark
            e.selected.TextColor3=selected and c.dark or c.white
            e.selected.Visible=e.selected.Text~=""
        end
        footer.Text=""; footer.Visible=false
    end
    function self.update(s)
        local stage=s.phase=="INTERMISSION" and s.voteStage or nil
        local eligible=stage~=nil and s.queued==true
        local changed=eligible and (self.stage~=stage or self.intermissionEnd~=s.endsAt or not self.eligible)
        self.lastState=s; self.eligible=eligible; self.stage=stage; self.intermissionEnd=s.endsAt
        if not eligible then
            self.opened=false; self.pending=nil; self.pendingAt=nil; self.sync(false)
        elseif changed then
            self.page=stage; self.pending=nil; self.pendingAt=nil
            -- Keep a running minigame uninterrupted; the contextual action
            -- still opens the current ballot. A new stage normally auto-opens.
            self.opened=not (s.activity and s.activity.start) and not (s.trial and s.trial.start)
            self.focusPending=self.opened; cards()
        end
        self.refresh()
    end
    function self.toggleAuto()
        if not self.lastState then return false end
        action:FireServer("autoJoin",not self.lastState.autoJoin); return true
    end
    open.Activated:Connect(function() self.setOpen(true) end)
    close.Activated:Connect(function() self.setOpen(false) end)
    local CAS=game:GetService("ContextActionService")
    local function keyboard(_,input,key)
        if not self.opened or not panel.Visible then return Enum.ContextActionResult.Pass end
        if input~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Sink end
        local current=GuiService.SelectedObject
        if not current or not current:IsDescendantOf(panel) or not current.Visible or not current.Selectable then
            local first=activeEntries()[1]; if not first then return Enum.ContextActionResult.Sink end
            current=first.button; GuiService.SelectedObject=current
            if key.KeyCode~=Enum.KeyCode.Return and key.KeyCode~=Enum.KeyCode.KeypadEnter then return Enum.ContextActionResult.Sink end
        end
        local direction={ [Enum.KeyCode.Left]="NextSelectionLeft",[Enum.KeyCode.Right]="NextSelectionRight",[Enum.KeyCode.Up]="NextSelectionUp",[Enum.KeyCode.Down]="NextSelectionDown" }
        local prop=direction[key.KeyCode]
        if prop then
            local target=current[prop]
            if target and target.Visible and target.Selectable and target:IsDescendantOf(panel) then GuiService.SelectedObject=target end
        elseif key.KeyCode==Enum.KeyCode.Return or key.KeyCode==Enum.KeyCode.KeypadEnter then
            if current==close then self.setOpen(false)
            else for _,e in ipairs(activeEntries()) do if e.button==current then self.choose(self.page,e.id); break end end end
        end
        return Enum.ContextActionResult.Sink
    end
    if client then
        CAS:BindActionAtPriority("OrbRushBallotKeyboard",keyboard,false,Enum.ContextActionPriority.High.Value+1,Enum.KeyCode.Left,Enum.KeyCode.Right,Enum.KeyCode.Up,Enum.KeyCode.Down,Enum.KeyCode.Return,Enum.KeyCode.KeypadEnter)
        gui.Destroying:Connect(function() CAS:UnbindAction("OrbRushBallotKeyboard") end)
    end
    self.dock=dock; self.panel=panel; self.shade=shade; self.context=context; self.queue=queue; self.profile=career; self.open=open; self.close=close
    self.auto=auto; self.footer=footer; self.maps=mapButtons; self.modes=modeButtons; self.status=status
    self.goal=goal; self.invite=invite; self.locker=locker; self.goals=goals; self.ranks=ranks; self.watch=watch; self.jump=jump
    return self
end
return C
