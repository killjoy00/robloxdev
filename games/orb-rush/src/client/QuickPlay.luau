-- Lobby essentials and an independent, two-page, full-focus ballot.
local RS=game:GetService("ReplicatedStorage")
local Rules=require(RS.Shared.Rules)
local Arcade=require(RS.Shared.Arcade)
local B=require(RS.Shared.TrialBallot)
local Players=game:GetService("Players")
local SocialService=game:GetService("SocialService")
local GuiService=game:GetService("GuiService")
local UIS=game:GetService("UserInputService")
local client=game:GetService("RunService"):IsClient()
local UI=require(script.Parent.UI)
local C={}
local names={stadium="Neon Stadium",sky="Sky Circuit",temple="Lost Temple",reactor="Reactor Core",frost="Frost Station",harbor="Sunset Harbor"}
local specialties={stadium="Fast straights",sky="Elevated routes",temple="Timed gates",reactor="Power surges",frost="Ice & glide",harbor="Relay routes"}
local accents={stadium=Color3.fromRGB(66,230,255),sky=Color3.fromRGB(125,169,255),temple=Color3.fromRGB(100,237,164),reactor=Color3.fromRGB(255,138,91),frost=Color3.fromRGB(139,225,255),harbor=Color3.fromRGB(255,187,102)}
local function gamepad() return client and UIS:GetLastInputType().Name:sub(1,7)=="Gamepad" end
-- Native 2D arena miniatures; deliberately stylized, no asset loads or
-- 3D viewport dependencies. Each graphic uses the actual arena's color family.
local function art(parent,id,accent,isMap)
    local v=UI.new("Frame",parent,{Name="Choice illustration",BackgroundColor3=Color3.fromRGB(17,30,48),BorderSizePixel=0,ZIndex=12,ClipsDescendants=true})
    UI.round(v,6)
    local function shape(x,y,w,h,col,r,rot,alpha)
        local f=UI.new("Frame",v,{Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),BackgroundColor3=col,BackgroundTransparency=alpha or 0,BorderSizePixel=0,Rotation=rot or 0,ZIndex=13})
        UI.round(f,r or 2); return f
    end
    local deep=accent:Lerp(Color3.fromRGB(24,37,54),.60)
    local pale=accent:Lerp(Color3.new(1,1,1),.35)
    local gold=Color3.fromRGB(255,205,92)
    if isMap then
        shape(.09,.12,.82,.76,deep,9)
        if id=="stadium" then
            shape(.17,.18,.66,.64,accent,12,0,.12); shape(.24,.31,.52,.38,deep,8)
            shape(.32,.46,.36,.09,pale,2)
        elseif id=="sky" then
            for k=1,3 do shape(.13+(k-1)*.25,.16+(k%2)*.14,.22,.42,accent,7,0,.1) end
            shape(.27,.55,.46,.09,pale,3,0,.15)
        elseif id=="temple" then
            for _,x in ipairs({.18,.69}) do for _,y in ipairs({.21,.58}) do shape(x,y,.13,.21,accent,3) end end
            shape(.34,.23,.32,.11,pale,2); shape(.44,.30,.12,.49,accent,3)
        elseif id=="reactor" then
            shape(.13,.19,.74,.13,accent,4); shape(.13,.68,.74,.13,accent,4)
            shape(.18,.34,.22,.32,pale,16); shape(.62,.34,.20,.32,accent,4,0,.2)
            shape(.31,.43,.37,.10,pale,2)
        elseif id=="frost" then
            for k=1,4 do shape(.17+(k-1)*.16,.18+(k%2)*.10,.12,.40,pale,3,25*(k%2==0 and -1 or 1),.08) end
            shape(.15,.66,.70,.13,accent,5)
        else
            for k=1,3 do shape(.18+(k-1)*.25,.18,.15,.64,accent,3,0,.12) end
            shape(.16,.42,.68,.13,pale,3)
        end
        shape(.465,.40,.07,.20,gold,7); shape(.31,.25,.045,.13,pale,7); shape(.64,.65,.045,.13,pale,7)
    else
        local mark=UI.label(v,"Mode symbol",id=="solo" and "1" or id=="teams" and "2" or "★",UDim2.new(),UDim2.fromScale(1,1),38,pale,true)
        mark.Font=UI.font.display; mark.ZIndex=14
        shape(.30,.10,.40,.80,deep,18)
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
    local status=UI.label(dock,"Round status","Ready to play",UDim2.new(),UDim2.new(),15,c.cyan,true)
    local goal=UI.label(dock,"Daily goal","",UDim2.new(),UDim2.new(),12,c.muted,false)
    local invite=control(dock,"Invite friends","Invite")
    local locker=control(dock,"Open locker","Locker")
    local goals=control(dock,"Open goals","Goals")
    local career=control(dock,"Profile","Profile")
    local context=UI.card(gui,"Round action",UDim2.new(),UDim2.new()); context.Visible=false
    local open=control(context,"Vote chooser","VOTE",c.selected)
    local watch=control(context,"Spectate","Watch")
    -- Compatibility handles; actual Repeat and Rankings controls are in Profile.
    local auto=control(dock,"Auto join","Repeat off"); auto.Visible=false; auto.Active=false; auto.Selectable=false
    local ranks=control(dock,"Open ranks","Ranks"); ranks.Visible=false; ranks.Active=false; ranks.Selectable=false
    local inviteBusy=false
    invite.Activated:Connect(function()
        if inviteBusy then return end
        inviteBusy=true
        task.spawn(function()
            local ok,allowed=pcall(function() return SocialService:CanSendGameInviteAsync(Players.LocalPlayer) end)
            if ok and allowed then
                if not pcall(function() SocialService:PromptGameInvite(Players.LocalPlayer) end) then invite.Text="Unavailable" end
            else invite.Text="Unavailable" end
            task.wait(2)
            if invite.Parent then invite.Text="Invite" end
            inviteBusy=false
        end)
    end)
    local shade=UI.new("TextButton",gui,{Name="Vote backdrop",Position=UDim2.new(),Size=UDim2.fromScale(1,1),Text="",BackgroundColor3=Color3.fromRGB(5,10,18),BackgroundTransparency=.28,AutoButtonColor=false,BorderSizePixel=0,Selectable=false,ZIndex=9,Visible=false,Modal=true})
    local panel=UI.card(gui,"Round vote",UDim2.new(),UDim2.new()); panel.Visible=false; panel.ZIndex=10
    local title=UI.label(panel,"Heading","1 / 2  CHOOSE ARENA",UDim2.new(),UDim2.new(),18,c.white,true,Enum.TextXAlignment.Left); title.ZIndex=11
    local timer=UI.label(panel,"Vote timer","15s",UDim2.new(),UDim2.new(),17,c.cyan,true); timer.ZIndex=11
    local close=control(panel,"Close voting","Skip"); close.ZIndex=11
    local tabs={}
    -- Explicit bottom navigation: back and next/done. No hidden tab controls.
    tabs.arena=control(panel,"arena","‹ Arenas"); tabs.arena.ZIndex=11
    tabs.mode=control(panel,"mode","Modes ›",c.selected); tabs.mode.ZIndex=11
    local footer=UI.label(panel,"Vote status","",UDim2.new(),UDim2.new(),12,c.muted,false); footer.ZIndex=11
    local mapButtons,modeButtons={},{}
    local function tile(id,heading,caption,accent,index,isMap)
        local b=control(panel,id,""); b.ZIndex=11; b.Text=""
        local stroke=UI.edge(b,accent,.58,2)
        local preview=art(b,id,accent,isMap)
        local label=UI.label(b,"Choice",heading,UDim2.new(),UDim2.new(),16,c.white,true,Enum.TextXAlignment.Left); label.ZIndex=13; label.TextWrapped=true
        local sub=UI.label(b,"Info",caption,UDim2.new(),UDim2.new(),12,c.muted,false,Enum.TextXAlignment.Left); sub.ZIndex=13
        local count=UI.label(b,"Votes","0",UDim2.new(),UDim2.new(),12,c.white,true); count.ZIndex=13
        local selected=UI.label(b,"Vote selection","",UDim2.new(),UDim2.new(),10,c.cyan,true,Enum.TextXAlignment.Right); selected.ZIndex=14
        return {button=b,title=label,sub=sub,count=count,selected=selected,preview=preview,stroke=stroke,index=index,accent=accent,heading=heading,caption=caption}
    end
    for i,id in ipairs(Rules.Maps) do
        local e=tile(id,names[id],specialties[id],accents[id],i,true); mapButtons[id]=e
        e.button.Activated:Connect(function() self.choose("arena",id) end)
    end
    for i,id in ipairs({"solo","teams","event"}) do
        local e=tile(id,B.modeNames[id] or "Event Mode",B.modeGoals[id] or "Rotating event",UI.mode[id] or UI.mode.vault,i,false); modeButtons[id]=e
        e.button.Activated:Connect(function() self.choose("mode",id) end)
    end
    local function activeEntries() return self.page=="arena" and mapButtons or modeButtons end
    local function ordered(entries)
        local list={}; for _,e in pairs(entries) do list[e.index]=e end; return list
    end
    local function focus()
        local state=self.lastState or {}
        local list=activeEntries()
        local id=if self.page=="arena" then state.vote else state.modeVote
        if self.page=="mode" and id and id~="solo" and id~="teams" then id="event" end
        local e=id and list[id] or ordered(list)[1]
        if client and e and (gamepad() or (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel))) then GuiService.SelectedObject=e.button end
    end
    local function page()
        local arena=self.page=="arena"
        for _,e in pairs(mapButtons) do e.button.Visible=arena; e.button.Selectable=arena; e.button.Active=arena end
        for _,e in pairs(modeButtons) do e.button.Visible=not arena; e.button.Selectable=not arena; e.button.Active=not arena end
        title.Text=arena and "1 / 2  CHOOSE ARENA" or "2 / 2  CHOOSE MODE"
        tabs.arena.Visible=not arena; tabs.arena.Selectable=not arena; tabs.arena.Active=not arena
        tabs.mode.Text=arena and "Next: mode ›" or "Done"
        close.Text="Close"
        local list=ordered(activeEntries())
        close.NextSelectionDown=list[1].button; tabs.mode.NextSelectionUp=list[#list].button; tabs.arena.NextSelectionUp=list[1].button
        tabs.mode.NextSelectionLeft=not arena and tabs.arena or nil; tabs.arena.NextSelectionRight=tabs.mode
    end
    function self.choose(category,id)
        if not self.eligible or not self.opened or self.page~=category then return false end
        if category=="arena" and mapButtons[id] then self.pendingArena=id; action:FireServer("vote",id); self.refresh(); return true end
        if category=="mode" and modeButtons[id] then
            local eventMode=Arcade.ballotOrder(self.lastState and self.lastState.eventMode)[3]
            local choice=id=="event" and eventMode or id
            if table.find(Arcade.ballotOrder(eventMode),choice) then self.pendingMode=choice; action:FireServer("mode",choice); self.refresh(); return true end
        end
        return false
    end
    function self.setPage(key)
        if key~="arena" and key~="mode" then return end
        self.page=key; page(); self.refresh(); if self.opened then focus() end
    end
    function self.layout(p)
        self.plan=p; self.replacesDock=true
        local function put(obj,r) obj.Position=UDim2.fromOffset(r.x,r.y); obj.Size=UDim2.fromOffset(r.w,r.h) end
        put(dock,p.dock); put(panel,p.panel); put(context,p.context)
        open.Size=UDim2.fromScale(1,1); watch.Size=UDim2.fromScale(1,1)
        queue.Position=UDim2.fromOffset(4,4); queue.Size=UDim2.new(.30,-7,0,44)
        status.Position=UDim2.new(.30,2,0,4); status.Size=UDim2.new(.43,-4,0,44)
        status.TextWrapped=true; status.TextSize=p.dock.w<340 and 12 or 15
        invite.Position=UDim2.new(.73,2,0,4); invite.Size=UDim2.new(.27,-6,0,44)
        local shortcuts={locker,goals,career}
        for i,b in ipairs(shortcuts) do
            b.Position=UDim2.new((i-1)/3,4,0,52); b.Size=UDim2.new(1/3,-8,0,44)
            b.NextSelectionLeft=shortcuts[i-1]; b.NextSelectionRight=shortcuts[i+1]; b.NextSelectionUp=i==3 and invite or queue
        end
        queue.NextSelectionRight=invite; invite.NextSelectionLeft=queue; queue.NextSelectionDown=locker; invite.NextSelectionDown=career
        queue.NextSelectionUp=open; invite.NextSelectionUp=watch
        goal.Position=UDim2.fromOffset(6,98); goal.Size=UDim2.new(1,-12,0,15); goal.TextSize=p.dock.w<340 and 10 or 12
        title.Position=UDim2.fromOffset(10,0); title.Size=UDim2.new(1,-126,0,44); title.TextSize=p.panel.w<340 and 12 or 17
        timer.Position=UDim2.new(1,-114,0,0); timer.Size=UDim2.fromOffset(52,44); timer.TextSize=15
        close.Position=UDim2.new(1,-60,0,0); close.Size=UDim2.fromOffset(56,44)
        for _,entries in ipairs({mapButtons,modeButtons}) do
            local list=ordered(entries); local cols=p.cols
            local mode=entries==modeButtons
            local contentH=p.rows*p.cardHeight+(p.rows-1)*6
            local h=mode and math.min(200,math.floor((contentH-(math.ceil(3/cols)-1)*6)/math.ceil(3/cols))) or p.cardHeight
            local offset=mode and math.floor((contentH-(math.ceil(3/cols)*h+(math.ceil(3/cols)-1)*6))/2) or 0
            for i,e in ipairs(list) do
                e.button.Position=UDim2.new((i-1)%cols/cols,5,0,p.rowY+offset+math.floor((i-1)/cols)*(h+6)); e.button.Size=UDim2.new(1/cols,-10,0,h)
                local preview=e.preview and h>=76
                if e.preview then e.preview.Visible=preview==true; e.preview.Position=UDim2.fromOffset(4,4); e.preview.Size=UDim2.new(1,-8,0,h-50) end
                local y=preview and h-46 or 3
                local small=p.panel.w/cols<135
                e.title.Position=UDim2.fromOffset(7,y); e.title.Size=UDim2.new(1,-14,0,small and 27 or 22); e.title.TextSize=small and 11 or 15
                e.sub.Position=UDim2.fromOffset(7,y+(small and 25 or 22)); e.sub.Size=UDim2.new(1,-65,0,16); e.sub.TextSize=small and 9 or 11
                e.sub.Visible=not small and h>=48
                e.count.Position=UDim2.new(1,-52,0,h-20); e.count.Size=UDim2.fromOffset(48,16); e.count.TextSize=11
                e.selected.Position=UDim2.fromOffset(4,4); e.selected.Size=UDim2.new(1,-8,0,15); e.selected.Visible=preview==true
                if not preview then e.title.Size=UDim2.new(1,-14,0,math.min(27,h-23)) end
                local rowStart=(i-1)%cols==0; local rowEnd=i%cols==0
                e.button.NextSelectionLeft=not rowStart and list[i-1] and list[i-1].button or nil
                e.button.NextSelectionRight=not rowEnd and list[i+1] and list[i+1].button or nil
                e.button.NextSelectionUp=list[i-cols] and list[i-cols].button or close
                e.button.NextSelectionDown=list[i+cols] and list[i+cols].button or tabs.mode
            end
        end
        tabs.arena.Position=UDim2.fromOffset(5,p.footerY); tabs.arena.Size=UDim2.fromOffset(math.min(110,math.floor(p.panel.w*.30)),44)
        tabs.mode.Position=UDim2.new(1,-math.min(160,math.floor(p.panel.w*.45))-5,0,p.footerY); tabs.mode.Size=UDim2.fromOffset(math.min(160,math.floor(p.panel.w*.45)),44)
        footer.Position=UDim2.new(.32,0,0,p.footerY); footer.Size=UDim2.new(.22,0,0,44); footer.TextSize=10; footer.TextWrapped=true
        tabs.arena.NextSelectionRight=tabs.mode; tabs.mode.NextSelectionLeft=self.page=="mode" and tabs.arena or nil
        page(); self.refresh()
    end
    function self.sync(voting)
        panel.Visible=voting; shade.Visible=voting
        if client and not voting and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then GuiService.SelectedObject=nil end
    end
    function self.setOpen(value)
        local was=self.opened
        self.opened=value==true and self.eligible
        if self.opened and not was then self.page="arena"; page() end
        self.sync(self.opened); self.refresh()
        if self.changed then self.changed(self.opened) end
        if self.opened then focus() elseif gamepad() and self.eligible then GuiService.SelectedObject=open end
    end
    function self.refresh()
        local s=self.lastState; if not s then return end
        local remain=math.max(0,math.ceil(s.endsAt and s.endsAt-workspace:GetServerTimeNow() or s.seconds or 0))
        local function timeText(n) return string.format("%d:%02d",math.floor(n/60),n%60) end
        if s.phase=="WAITING" then status.Text="Ready to play"
        elseif s.phase=="INTERMISSION" then status.Text="Next round\n"..timeText(remain)
        elseif s.phase=="RESULTS" then status.Text=s.queued and ("Next ~"..timeText(remain+Rules.Intermission)) or "Round complete"
        elseif s.phase=="PLAYING" then status.Text=s.queued and ("Next ~"..timeText(remain+Rules.ResultsSeconds+Rules.Intermission)) or ("Live "..timeText(remain))
        else status.Text="Starting "..timeText(remain) end
        open.Text="Vote  •  "..remain.."s"; timer.Text=remain.."s"; timer.TextColor3=remain<=5 and c.gold or c.cyan
        queue.Text=s.queued and "LEAVE" or "PLAY"; queue.BackgroundColor3=s.queued and c.button or c.selected
        auto.Text=s.autoJoin and "Repeat on" or "Repeat off"
        local mission=nil
        for _,m in ipairs(s.profile and s.profile.daily or {}) do if not m.done then mission=m; break end end
        local labels={daily_matches="Matches",daily_bank="Banked points",daily_orbs="Orbs collected"}
        goal.Text=mission and ("Daily: "..(labels[mission.id] or mission.name).." "..mission.value.."/"..mission.goal.."  +"..mission.xp.." XP") or "Daily goals"
        if s.activity and s.activity.start then goal.Text="Orb Sprint  "..(s.activity.next-1).."/"..#s.activity.order.."  •  "..math.max(0,math.ceil(s.activity.deadline-workspace:GetServerTimeNow())).."s"
        elseif s.trial and s.trial.start then goal.Text="Parkour  "..(s.trial.next-1).."/"..(s.trialCount or 11).."  •  "..string.format("%.1fs",workspace:GetServerTimeNow()-s.trial.start) end
        local function paint(e,picked,n,pending)
            e.button.BackgroundColor3=picked and c.selected or c.button; e.stroke.Transparency=picked and 0 or .65
            e.stroke.Color=picked and c.cyan or e.accent; e.title.TextColor3=picked and c.cyan or c.white
            e.count.Text=tostring(n).." vote"..(n==1 and "" or "s")
            e.selected.Text=pending and "SENDING" or (picked and "VOTED" or "")
        end
        for id,e in pairs(mapButtons) do paint(e,s.vote==id,(s.counts or {})[id] or 0,self.pendingArena==id and s.vote~=id) end
        local eventMode=Arcade.ballotOrder(s.eventMode)[3]
        for id,e in pairs(modeButtons) do
            local actual=id=="event" and eventMode or id; e.heading=B.modeNames[actual]; e.title.Text=e.heading
            e.caption=id=="event" and ("Event: "..B.modeGoals[actual]) or B.modeGoals[actual]; e.sub.Text=e.caption; e.accent=UI.mode[actual]
            paint(e,s.modeVote==actual,(s.modeCounts or {})[actual] or 0,self.pendingMode==actual and s.modeVote~=actual)
        end
        local picked=if self.page=="arena" then s.vote else s.modeVote
        local pending=if self.page=="arena" then self.pendingArena else self.pendingMode
        footer.Text=pending and pending~=picked and "Sending…" or (picked and "Vote saved" or (self.page=="mode" and s.vote and "Arena saved" or "Optional"))
    end
    function self.update(s)
        self.lastState=s
        self.eligible=s.phase=="INTERMISSION" and s.queued
        if not self.eligible then self.opened=false; self.pendingArena=nil; self.pendingMode=nil; self.sync(false) end
        if self.pendingArena and self.pendingArena==s.vote then
            self.pendingArena=nil
            if self.opened and self.page=="arena" then self.setPage("mode") end
        end
        if self.pendingMode==s.modeVote then self.pendingMode=nil end
        self.refresh()
    end
    function self.toggleAuto()
        if not self.lastState then return false end
        action:FireServer("autoJoin",not self.lastState.autoJoin); return true
    end
    tabs.arena.Activated:Connect(function() self.setPage("arena") end)
    tabs.mode.Activated:Connect(function() if self.page=="arena" then self.setPage("mode") else self.setOpen(false) end end)
    open.Activated:Connect(function() self.setOpen(true) end)
    close.Activated:Connect(function() self.setOpen(false) end)
    -- Arrow keys/Enter explicitly navigate the ballot without traversing
    -- native Roblox controls or the hidden dock. Gamepad uses NextSelection.
    local CAS=game:GetService("ContextActionService")
    local function keyboard(_,input,key)
        if not self.opened or not panel.Visible then return Enum.ContextActionResult.Pass end
        if input~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Sink end
        local current=GuiService.SelectedObject
        if not current or not current:IsDescendantOf(panel) or not current.Visible or not current.Selectable then
            current=ordered(activeEntries())[1].button; GuiService.SelectedObject=current
            if key.KeyCode~=Enum.KeyCode.Return and key.KeyCode~=Enum.KeyCode.KeypadEnter then return Enum.ContextActionResult.Sink end
        end
        local direction={ [Enum.KeyCode.Left]="NextSelectionLeft",[Enum.KeyCode.Right]="NextSelectionRight",[Enum.KeyCode.Up]="NextSelectionUp",[Enum.KeyCode.Down]="NextSelectionDown" }
        local prop=direction[key.KeyCode]
        if prop then
            local target=current[prop]
            if target and target.Visible and target.Selectable and target:IsDescendantOf(panel) then GuiService.SelectedObject=target end
        elseif key.KeyCode==Enum.KeyCode.Return or key.KeyCode==Enum.KeyCode.KeypadEnter then
            if current==close then self.setOpen(false)
            elseif current==tabs.arena then self.setPage("arena")
            elseif current==tabs.mode then if self.page=="arena" then self.setPage("mode") else self.setOpen(false) end
            else for id,e in pairs(activeEntries()) do if e.button==current then self.choose(self.page,id); break end end end
        end
        return Enum.ContextActionResult.Sink
    end
    if client then
        CAS:BindActionAtPriority("OrbRushBallotKeyboard",keyboard,false,Enum.ContextActionPriority.High.Value+1,Enum.KeyCode.Left,Enum.KeyCode.Right,Enum.KeyCode.Up,Enum.KeyCode.Down,Enum.KeyCode.Return,Enum.KeyCode.KeypadEnter)
        gui.Destroying:Connect(function() CAS:UnbindAction("OrbRushBallotKeyboard") end)
    end
    page()
    self.dock=dock; self.panel=panel; self.shade=shade; self.context=context; self.queue=queue; self.profile=career; self.open=open; self.close=close
    self.auto=auto; self.footer=footer; self.maps=mapButtons; self.modes=modeButtons; self.tabs=tabs; self.status=status
    self.goal=goal; self.invite=invite; self.locker=locker; self.goals=goals; self.ranks=ranks; self.watch=watch
    return self
end
return C
