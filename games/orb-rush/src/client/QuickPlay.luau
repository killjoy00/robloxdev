-- Lightweight vote dock, explicit open/close, one Arena or Mode tab.
local RS=game:GetService("ReplicatedStorage")
local TextService=game:GetService("TextService")
local Rules=require(RS.Shared.Rules)
local Arcade=require(RS.Shared.Arcade)
local B=require(RS.Shared.TrialBallot)
local Screen=require(RS.Shared.ScreenComposition)
local Players=game:GetService("Players")
local SocialService=game:GetService("SocialService")
local UI=require(script.Parent.UI)
local C={}
local names={stadium="Neon Stadium",sky="Sky Circuit",temple="Lost Temple",reactor="Reactor Core",frost="Frost Station",harbor="Sunset Harbor"}
local specialties={stadium="Speed",sky="Raised decks",temple="Timed gates",reactor="Surges",frost="Glide",harbor="Relay"}
local accents={stadium=Color3.fromRGB(66,230,255),sky=Color3.fromRGB(125,169,255),temple=Color3.fromRGB(100,237,164),reactor=Color3.fromRGB(255,138,91),frost=Color3.fromRGB(139,225,255),harbor=Color3.fromRGB(255,187,102)}
function C.create(gui,action)
    local c=UI.color
    local self={page="arena",opened=false,eligible=false,fitCache={}}
    local function fit(label,w,h,maxSize)
        local key=label.Text.."|"..tostring(label.Font).."|"..math.floor(w).."|"..math.floor(h).."|"..maxSize
        local size=self.fitCache[key]
        if not size then
            for n=maxSize,10,-1 do
                local bounds=TextService:GetTextSize(label.Text,n,label.Font,Vector2.new(10000,10000))
                if bounds.X<=w-1 and bounds.Y<=h then size=n; break end
            end
            size=size or 10; self.fitCache[key]=size
        end
        label.TextSize=size; label.TextScaled=false; label.TextWrapped=false; label.TextTruncate=Enum.TextTruncate.None
    end
    local dock=UI.card(gui,"Quick play dock",UDim2.new(),UDim2.new())
    dock.BackgroundTransparency=.04
    local function control(name,text,color)
        local button=UI.button(dock,name,text,UDim2.new(),UDim2.new(),color)
        button.TextSize=14; button.TextWrapped=false; button.Font=UI.font.heading
        return button
    end
    local status=UI.label(dock,"Round status","ORB RUSH | Ready",UDim2.fromOffset(8,3),UDim2.new(1,-16,0,20),14,c.cyan,true)
    local goal=UI.label(dock,"Daily goal","Collect orbs / bank for points",UDim2.fromOffset(8,23),UDim2.new(1,-16,0,20),12,c.muted,false)
    local queue=control("Queue toggle","PLAY",c.selected)
    queue.Font=UI.font.display
    local open=control("Vote chooser","Vote")
    local invite=control("Invite friends","Invite")
    local watch=control("Spectate","Watch")
    local auto=control("Auto join","Repeat off")
    local locker=control("Open locker","Locker")
    local goals=control("Open goals","Goals")
    local ranks=control("Open ranks","Ranks")
    local career=control("Profile","Profile")
    local controls={queue,open,invite,auto,locker,ranks,goals,watch,career}
    -- Primary row: PLAY spans two cells. Secondary row: direct destinations.
    local columns={0,2,3,4,0,1,2,3,4}
    local rows={0,0,0,0,1,1,1,1,1}
    local inviteBusy=false
    invite.Activated:Connect(function()
        if inviteBusy then return end
        inviteBusy=true
        task.spawn(function()
            local ok,allowed=pcall(function() return SocialService:CanSendGameInviteAsync(Players.LocalPlayer) end)
            if ok and allowed then
                local sent=pcall(function() SocialService:PromptGameInvite(Players.LocalPlayer) end)
                if not sent then invite.Text="Unavailable" end
            else invite.Text="Unavailable" end
            task.wait(2)
            if invite.Parent then invite.Text="Invite" end
            inviteBusy=false
        end)
    end)
    local panel=UI.card(gui,"Round vote",UDim2.new(),UDim2.new())
    panel.Visible=false; panel.ZIndex=10
    local tabs={}
    for i,key in ipairs({"arena","mode"}) do
        local b=UI.button(panel,key,key=="arena" and "Arena" or "Mode",UDim2.new((i-1)*.36,4,0,3),UDim2.new(.36,-5,0,44))
        b.ZIndex=11; tabs[key]=b
    end
    local close=UI.button(panel,"Close voting","Close",UDim2.new(.72,3,0,3),UDim2.new(.28,-7,0,44))
    close.ZIndex=11
    local mapButtons,modeButtons={},{}
    local function tile(id,heading,caption,accent,i,n)
        local cols=n==6 and 3 or 2
        local b=UI.button(panel,id,"",UDim2.new((i-1)%cols/cols,4,0,48+math.floor((i-1)/cols)*46),UDim2.new(1/cols,-8,0,44))
        b.ZIndex=11
        local strip=UI.new("Frame",b,{Position=UDim2.fromOffset(3,5),Size=UDim2.fromOffset(3,34),BackgroundColor3=accent,BorderSizePixel=0,ZIndex=12})
        UI.round(strip,2)
        local title=UI.label(b,"Choice",heading,UDim2.fromOffset(9,1),UDim2.new(1,-13,0,20),12,c.white,true)
        title.TextWrapped=true; title.TextTruncate=Enum.TextTruncate.None; title.ZIndex=12
        local sub=UI.label(b,"Info",caption,UDim2.fromOffset(8,22),UDim2.new(1,-12,0,18),10,c.muted,false)
        sub.TextWrapped=true; sub.ZIndex=12
        local count=UI.label(b,"Votes","0",UDim2.new(1,-33,0,4),UDim2.fromOffset(27,18),12,c.white,true)
        count.TextXAlignment=Enum.TextXAlignment.Center; count.ZIndex=12
        return {button=b,title=title,sub=sub,count=count,strip=strip,index=i,accent=accent,heading=heading,caption=caption}
    end
    for i,id in ipairs(Rules.Maps) do
        local entry=tile(id,names[id],"0 votes",accents[id],i,6); mapButtons[id]=entry
        entry.button.Activated:Connect(function() self.choose("arena",id) end)
    end
    for i,id in ipairs({"solo","teams","event"}) do
        local entry=tile(id,B.modeNames[id] or "Event Mode",B.modeGoals[id] or "Rotating mode",UI.mode[id] or UI.mode.vault,i,3); modeButtons[id]=entry
        entry.button.Activated:Connect(function() self.choose("mode",id) end)
    end
    local footer=UI.label(panel,"Vote status","Pick one of each",UDim2.fromOffset(5,141),UDim2.new(1,-10,0,16),11,c.muted,false)
    footer.ZIndex=11
    -- The 44-pixel Mode/Arena and Close tabs already cover navigation;
    -- remove the redundant 24-pixel footer button.
    local function page()
        for _,entry in pairs(mapButtons) do entry.button.Visible=self.page=="arena" end
        for _,entry in pairs(modeButtons) do entry.button.Visible=self.page=="mode" end
        for key,b in pairs(tabs) do b.BackgroundColor3=self.page==key and c.selected or c.button end
        local entries=self.page=="arena" and mapButtons or modeButtons
        local first=nil
        for _,e in pairs(entries) do if e.index==1 then first=e.button end end
        tabs.arena.NextSelectionDown=first; tabs.mode.NextSelectionDown=first; close.NextSelectionDown=first
        tabs.arena.NextSelectionRight=tabs.mode; tabs.mode.NextSelectionLeft=tabs.arena; tabs.mode.NextSelectionRight=close; close.NextSelectionLeft=tabs.mode
    end
    function self.choose(category,id)
        if not self.eligible or not self.opened or self.page~=category then return false end
        if category=="arena" and mapButtons[id] then action:FireServer("vote",id); return true end
        if category=="mode" then
            local eventMode=Arcade.ballotOrder(self.lastState and self.lastState.eventMode)[3]
            local choice=id=="event" and eventMode or id
            if table.find(Arcade.ballotOrder(eventMode),choice) then action:FireServer("mode",choice); return true end
        end
        return false
    end
    function self.setPage(key)
        if not tabs[key] then return end
        self.page=key; page()
        if self.lastState then self.update(self.lastState) end
    end
    function self.layout(plan)
        local function put(obj,r) obj.Position=UDim2.fromOffset(r.x,r.y); obj.Size=UDim2.fromOffset(r.w,r.h) end
        put(dock,plan.dock); put(panel,plan.panel)
        local cols=plan.dockCols
        for i,b in ipairs(controls) do
            b.Position=UDim2.new(columns[i]/cols,3,0,46+rows[i]*48)
            b.Size=UDim2.new((i==1 and 2 or 1)/cols,-6,0,44)
            b.NextSelectionLeft=columns[i]>0 and controls[i-1] or nil
            b.NextSelectionRight=columns[i]<cols-1 and controls[i+1] or nil
            b.NextSelectionUp=rows[i]==1 and controls[({1,1,2,3,4})[columns[i]+1]] or nil
            b.NextSelectionDown=rows[i]==0 and controls[5+columns[i]] or nil
        end
        self.replacesDock=plan.replacesDock; self.narrow=plan.panel.w<355; self.plan=plan
        for _,tab in pairs(tabs) do tab.Size=UDim2.new(.36,-5,0,plan.headerHeight) end
        close.Size=UDim2.new(.28,-7,0,plan.headerHeight)
        for _,entries in ipairs({mapButtons,modeButtons}) do
            local ordered={}
            for _,entry in pairs(entries) do ordered[entry.index]=entry end
            for _,entry in ipairs(ordered) do
                local i=entry.index-1; local h=plan.cardHeight
                entry.button.Position=UDim2.new((i%plan.cols)/plan.cols,5,0,plan.rowY+math.floor(i/plan.cols)*(h+6))
                entry.button.Size=UDim2.new(1/plan.cols,-10,0,h)
                entry.strip.Size=UDim2.fromOffset(3,h-12)
                entry.title.Position=UDim2.fromOffset(10,3); entry.title.Size=UDim2.new(1,-20,0,math.floor(h*.49)-3)
                entry.title.TextTruncate=Enum.TextTruncate.None
                entry.sub.Position=UDim2.fromOffset(10,math.floor(h*.49)+2); entry.sub.Size=UDim2.new(1,-43,0,math.floor(h*.40))
                entry.count.Position=UDim2.new(1,-33,0,math.floor(h*.49)+2); entry.count.Size=UDim2.fromOffset(27,math.floor(h*.40))
                entry.title.TextXAlignment=Enum.TextXAlignment.Left; entry.sub.TextXAlignment=Enum.TextXAlignment.Left
                entry.sub.TextTruncate=Enum.TextTruncate.None
                local w=plan.panel.w/plan.cols-10
                fit(entry.title,w-20,entry.title.Size.Y.Offset,14)
                fit(entry.sub,w-43,entry.sub.Size.Y.Offset,12)
                fit(entry.count,27,entry.count.Size.Y.Offset,12)
                local index=entry.index
                entry.button.NextSelectionLeft=ordered[index-1] and index%plan.cols~=1 and ordered[index-1].button or tabs.arena
                entry.button.NextSelectionRight=ordered[index+1] and index%plan.cols~=0 and ordered[index+1].button or tabs.mode
                entry.button.NextSelectionUp=ordered[index-plan.cols] and ordered[index-plan.cols].button or tabs[entries==mapButtons and "arena" or "mode"]
                entry.button.NextSelectionDown=ordered[index+plan.cols] and ordered[index+plan.cols].button or close
            end
        end
        footer.Position=UDim2.fromOffset(8,plan.footerY); footer.Size=UDim2.new(1,-16,0,23)
        fit(footer,plan.panel.w-16,23,13)
        if self.lastState then self.update(self.lastState) end
    end
    function self.setOpen(value)
        self.opened=value==true and self.eligible
        panel.Visible=self.opened
        if self.changed then self.changed(self.opened) end
    end
    function self.update(state)
        self.lastState=state
        self.eligible=state.phase=="INTERMISSION" and state.queued
        if not self.eligible and self.opened then self.setOpen(false) end
        open.Text=self.eligible and "VOTE" or "Vote"
        local remain=math.max(0,math.ceil((state.endsAt or 0)-workspace:GetServerTimeNow()))
        local function timeText(n) return string.format("%d:%02d",math.floor(n/60),n%60) end
        local phaseText
        if state.phase=="WAITING" then phaseText="Ready to play"
        elseif state.phase=="INTERMISSION" then phaseText="Next round "..timeText(remain)
        elseif state.phase=="RESULTS" then phaseText=state.queued and ("Next round ~"..timeText(remain+Rules.Intermission)) or "Results"
        elseif state.phase=="PLAYING" then phaseText=state.queued and ("Next round ~"..timeText(remain+Rules.ResultsSeconds+Rules.Intermission)) or ("Live round "..timeText(remain))
        else phaseText="Starting "..timeText(remain) end
        local countText=(state.phase=="PLAYING" or state.phase=="COUNTDOWN") and ((state.activeHumans or 0).." humans / "..(state.activeRobots or 0).." robots") or ((state.queuedHumans or 0).." queued")
        status.Text=phaseText.."  |  "..countText
        local p=state.profile
        local daily=p and p.daily or {}
        local mission=nil
        for _,m in ipairs(daily) do if not m.done then mission=m; break end end
        local unlock=p and Screen.nextUnlock(p)
        local objectiveNames={daily_matches="Matches",daily_bank="Banked points",daily_orbs="Orbs collected"}
        local dailyText=mission and ("Daily: "..(objectiveNames[mission.id] or mission.name).." "..mission.value.."/"..mission.goal.." +"..mission.xp.." XP") or "Daily goals complete"
        goal.Text=dailyText..(unlock and ("  |  Next: "..unlock.name.." L"..unlock.level) or "")
        if not p then goal.Text="Collect orbs / bank during hot windows for 1.5x" end
        if state.activity and state.activity.start then
            goal.Text="ORB SPRINT  "..(state.activity.next-1).."/"..#state.activity.order.."  |  "..math.max(0,math.ceil(state.activity.deadline-workspace:GetServerTimeNow())).."s"
        elseif state.trial and state.trial.start then
            goal.Text="PARKOUR  "..(state.trial.next-1).."/"..(state.trialCount or 11).."  |  "..string.format("%.1fs",workspace:GetServerTimeNow()-state.trial.start)
        end
        open.AutoButtonColor=self.eligible; open.Active=self.eligible; open.Selectable=self.eligible
        open.BackgroundColor3=self.eligible and c.selected or c.button
        open.TextColor3=self.eligible and c.white or c.muted
        queue.Text=state.queued and "LEAVE" or "PLAY"
        auto.Text=state.autoJoin and "Repeat on" or "Repeat off"; auto.BackgroundColor3=state.autoJoin and c.selected or c.button
        queue.BackgroundColor3=state.queued and c.button or c.selected
        for id,e in pairs(mapButtons) do
            local picked=state.vote==id
            e.title.Text=e.heading
            e.sub.Text=specialties[id]; e.count.Text=tostring((state.counts or {})[id] or 0)
            e.button.BackgroundColor3=picked and c.selected or c.button
            e.title.TextColor3=picked and e.accent or c.white
        end
        local eventMode=Arcade.ballotOrder(state.eventMode)[3]
        for id,e in pairs(modeButtons) do
            local actual=id=="event" and eventMode or id
            local picked=state.modeVote==actual
            e.heading=B.modeNames[actual]
            e.caption=id=="event" and "Event mode" or B.modeGoals[actual]
            e.accent=UI.mode[actual]; e.strip.BackgroundColor3=e.accent
            e.title.Text=e.heading
            e.sub.Text=e.caption; e.count.Text=tostring((state.modeCounts or {})[actual] or 0)
            e.button.BackgroundColor3=picked and c.selected or c.button
            e.title.TextColor3=picked and e.accent or c.white
        end
        tabs.arena.Text=state.vote and "Arena ✓" or "Arena"
        tabs.mode.Text=state.modeVote and "Mode ✓" or "Mode"
        footer.Text=self.page=="arena" and (state.vote and "Arena selected" or "1 / 2 • Arena") or (state.modeVote and "Mode selected" or "2 / 2 • Mode")
        if self.plan then
            local p=self.plan; local w=p.panel.w/p.cols-10
            for _,entries in ipairs({mapButtons,modeButtons}) do for _,e in pairs(entries) do
                fit(e.title,w-20,e.title.Size.Y.Offset,14); fit(e.sub,w-43,e.sub.Size.Y.Offset,12); fit(e.count,27,e.count.Size.Y.Offset,12)
            end end
            fit(footer,p.panel.w-16,23,13)
            for _,b in ipairs(controls) do fit(b,p.dock.w/p.dockCols*(b==queue and 2 or 1)-6,44,b==queue and 17 or 13) end
            status.TextSize=p.dock.w<370 and 12 or 16
            goal.TextSize=p.dock.w<370 and 10 or 12
        end
    end
    for key,b in pairs(tabs) do b.Activated:Connect(function() self.setPage(key) end) end
    function self.toggleAuto()
        if not self.lastState then return false end
        action:FireServer("autoJoin",not self.lastState.autoJoin); return true
    end
    auto.Activated:Connect(self.toggleAuto)
    open.Activated:Connect(function() self.setOpen(not self.opened) end)
    close.Activated:Connect(function() self.setOpen(false) end)
    page()
    self.dock=dock; self.panel=panel; self.queue=queue; self.profile=career; self.open=open; self.close=close
    self.auto=auto; self.footer=footer; self.maps=mapButtons; self.modes=modeButtons; self.tabs=tabs; self.status=status
    self.goal=goal; self.invite=invite; self.locker=locker; self.goals=goals; self.ranks=ranks; self.watch=watch
    return self
end
return C
