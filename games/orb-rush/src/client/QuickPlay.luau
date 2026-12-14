-- Lightweight vote dock, explicit open/close, one Arena or Mode tab.
local RS=game:GetService("ReplicatedStorage")
local TextService=game:GetService("TextService")
local Rules=require(RS.Shared.Rules)
local Arcade=require(RS.Shared.Arcade)
local B=require(RS.Shared.TrialBallot)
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
    local queue=UI.button(dock,"Queue toggle","Play",UDim2.new(0,3,0,0),UDim2.new(.29,-5,1,0),c.selected)
    local open=UI.button(dock,"Vote chooser","Vote",UDim2.new(.29,2,0,0),UDim2.new(.25,-4,1,0))
    local status=UI.label(dock,"Queue status","Practice",UDim2.new(.29,2,0,0),UDim2.new(.25,-4,1,0),12,c.muted,false)
    local auto=UI.button(dock,"Auto join","Auto: off",UDim2.new(.54,2,0,0),UDim2.new(.25,-4,1,0))
    local career=UI.button(dock,"Profile","Profile",UDim2.new(.79,2,0,0),UDim2.new(.21,-5,1,0))
    auto.TextSize=12; auto.TextWrapped=false
    queue.TextSize=13; queue.TextWrapped=true; open.TextSize=13; career.TextSize=13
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
    local nextStep=UI.button(panel,"Vote next step","Next: mode",UDim2.new(.65,0,0,0),UDim2.new(.35,-8,0,24)); nextStep.ZIndex=12
    nextStep.Activated:Connect(function() if self.page=="arena" then self.setPage("mode") else self.setOpen(false) end end)
    local function page()
        for _,entry in pairs(mapButtons) do entry.button.Visible=self.page=="arena" end
        for _,entry in pairs(modeButtons) do entry.button.Visible=self.page=="mode" end
        for key,b in pairs(tabs) do b.BackgroundColor3=self.page==key and c.selected or c.button end
        nextStep.Text=self.page=="arena" and "Next: mode" or "Done"
        local entries=self.page=="arena" and mapButtons or modeButtons
        local first,last=nil,nil
        for _,e in pairs(entries) do if e.index==1 then first=e.button end; if e.index==(self.page=="arena" and 6 or 3) then last=e.button end end
        tabs.arena.NextSelectionDown=first; tabs.mode.NextSelectionDown=first; close.NextSelectionDown=first; nextStep.NextSelectionUp=last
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
                entry.button.NextSelectionDown=ordered[index+plan.cols] and ordered[index+plan.cols].button or nextStep
            end
        end
        footer.Position=UDim2.fromOffset(8,plan.footerY); footer.Size=UDim2.new(.64,-12,0,23)
        nextStep.Position=UDim2.new(.65,0,0,plan.footerY); nextStep.Size=UDim2.new(.35,-8,0,24)
        fit(footer,plan.panel.w*.64-12,23,13); fit(nextStep,plan.panel.w*.35-8,24,13)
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
        open.Text=B.stateText(state)
        status.Text=B.stateText(state)
        open.Visible=self.eligible; status.Visible=not self.eligible
        open.AutoButtonColor=self.eligible; open.Active=self.eligible; open.Selectable=self.eligible
        open.BackgroundColor3=self.eligible and c.selected or c.button
        open.TextColor3=self.eligible and c.white or c.muted
        queue.Text=state.queued and "Leave" or (state.tutorial<3 and "Skip & join" or "Join queue")
        auto.Text=state.autoJoin and "Auto: on" or "Auto: off"; auto.BackgroundColor3=state.autoJoin and c.selected or c.button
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
            fit(footer,p.panel.w*.64-12,23,13); fit(nextStep,p.panel.w*.35-8,24,13)
            fit(queue,p.dock.w*.29-5,44,13); fit(open,p.dock.w*.25-4,44,13); fit(status,p.dock.w*.25-4,44,12); fit(auto,p.dock.w*.25-4,44,12); fit(career,p.dock.w*.21-5,44,13)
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
    self.auto=auto; self.nextStep=nextStep; self.footer=footer; self.maps=mapButtons; self.modes=modeButtons; self.tabs=tabs; self.status=status
    return self
end
return C
