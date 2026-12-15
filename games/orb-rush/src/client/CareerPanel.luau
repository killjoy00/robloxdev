local RS=game:GetService("ReplicatedStorage")
local Career=require(RS.Shared.Career)
local Experience=require(RS.Shared.Experience)
local Screen=require(RS.Shared.ScreenComposition)
local Panel={}
local Preview=require(script.Parent.CosmeticPreview)
local UI=require(script.Parent.UI)
local white,muted,cyan,gold=UI.color.white,UI.color.muted,UI.color.cyan,UI.color.gold
local new,corner=UI.new,UI.round
local function text(parent,value,size,color,bold)
    return new("TextLabel",parent,{BackgroundTransparency=1,Text=value,TextColor3=color or white,TextSize=size or 14,Font=bold and UI.font.heading or UI.font.body,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
end
local function button(parent,value)
    local b=new("TextButton",parent,{BackgroundColor3=UI.color.button,TextColor3=white,Text=value,TextSize=13,TextWrapped=true,Font=UI.font.heading,BorderSizePixel=0})
    corner(b,UI.radius.control); UI.edge(b,UI.color.stroke,.82)
    return b
end
function Panel.create(parent,remote,presentation)
    local self={tab="Career",slot="trail",signature=nil,snapshot=nil}
    local preview=Preview.create(parent)
    local title=text(parent,"Runner profile",16,cyan,true); title.Font=UI.font.display
    local subtitle=text(parent,"Career / Locker / Goals",10,muted,true)
    local buttons={}
    local tabs={"Career","Locker","Goals","Ranks"}
    for i,name in ipairs(tabs) do
        local b=button(parent,name)
        b.Position=UDim2.new((i-1)/#tabs,4,0,6); b.Size=UDim2.new(1/#tabs,-8,0,44)
        buttons[name]=b
        b.Activated:Connect(function()
            preview:hide(); self.tab=name; self.signature=nil; self:render(true)
        end)
    end
    local scroll=new("ScrollingFrame",parent,{Name="Career content",Position=UDim2.fromOffset(8,56),Size=UDim2.new(1,-16,1,-80),BackgroundTransparency=1,ScrollBarThickness=5,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y})
    new("UIListLayout",scroll,{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
    local function responsive()
        local tall=parent.AbsoluteSize.Y>=270
        title.Visible=tall; subtitle.Visible=tall
        title.Position=UDim2.fromOffset(10,4); title.Size=UDim2.new(.60,-12,0,28)
        subtitle.Position=UDim2.new(.57,0,0,7); subtitle.Size=UDim2.new(.43,-10,0,22); subtitle.TextXAlignment=Enum.TextXAlignment.Right
        for i,name in ipairs(tabs) do buttons[name].Position=UDim2.new((i-1)/#tabs,4,0,tall and 36 or 6) end
        scroll.Position=UDim2.fromOffset(8,tall and 86 or 56); scroll.Size=UDim2.new(1,-16,1,tall and -110 or -80)
    end
    parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(responsive); responsive()
    local status=text(parent,"Loading career",11,muted,false)
    status.Position=UDim2.new(0,10,1,-22); status.Size=UDim2.new(1,-20,0,18)
    local order=0
    local function row(height)
        order+=1
        local f=new("Frame",scroll,{Name="Career row",Size=UDim2.new(1,-8,0,height),BackgroundColor3=UI.color.panel,BorderSizePixel=0,LayoutOrder=order})
        corner(f,UI.radius.row); UI.edge(f,UI.color.stroke,.82); return f
    end
    local function line(value,color,bold)
        local f=row(bold and 33 or 31)
        if bold then f.BackgroundColor3=UI.color.dark end
        local l=text(f,value,bold and 13 or 14,color,bold); l.Position=UDim2.fromOffset(10,0); l.Size=UDim2.new(1,-20,1,0)
    end
    local function bar(f,fraction,color,y)
        local base=new("Frame",f,{Position=UDim2.new(0,10,0,y),Size=UDim2.new(1,-20,0,7),BackgroundColor3=Color3.fromRGB(54,70,97),BorderSizePixel=0,ClipsDescendants=true})
        corner(base,4)
        local fill=new("Frame",base,{Size=UDim2.fromScale(math.clamp(fraction,0,1),1),BackgroundColor3=color,BorderSizePixel=0})
        corner(fill,4)
    end
    local function metrics(items)
        local f=row(62)
        for i,m in ipairs(items) do
            local x=(i-1)/#items
            local tile=new("Frame",f,{Name=m[1],Position=UDim2.new(x,4,0,4),Size=UDim2.new(1/#items,-8,1,-8),BackgroundColor3=UI.color.dark,BorderSizePixel=0})
            corner(tile,6)
            local caption=text(tile,m[1],10,muted,true); caption.Position=UDim2.fromOffset(7,4); caption.Size=UDim2.new(1,-14,0,15)
            local number=text(tile,tostring(m[2]),21,m[3] or white,true); number.Font=UI.font.display; number.Position=UDim2.fromOffset(7,20); number.Size=UDim2.new(1,-14,0,27)
        end
    end
    function self:render(reset)
        if not self.snapshot then return end
        local s=self.snapshot; local p=s.profile; local progress=p.progress
        if not progress then return end
        local bits={self.tab,self.slot,tostring(s.autoJoin==true),p.best,p.soloBest,p.rounds,p.wins,p.orbs,p.deposits,p.points,p.largest,p.trail,p.title,p.celebration,p.aura,p.deposit or "pulse",progress.xp,tostring(presentation.enabled)}
        local arcade=p.arcadeBests or {}
        table.insert(bits,arcade.parkour or 0); table.insert(bits,arcade.sprint or 0)
        if p.season then table.insert(bits,p.season.id); table.insert(bits,p.season.value); table.insert(bits,tostring(p.season.done)) end
        for _,theme in ipairs(Career.Seasons) do table.insert(bits,tostring(p.earned[theme.id]==true)) end
        for _,key in ipairs({"sound","music","motion","minimap","largeText","lowGraphics"}) do table.insert(bits,tostring(p.settings[key])) end
        if self.tab=="Ranks" and s.rankings then
            table.insert(bits,s.rankings.status or "")
            table.insert(bits,s.rankings.week or 0)
            for _,rows in ipairs({s.rankings.global or {},s.rankings.weekly or {}}) do
                for _,r in ipairs(rows) do table.insert(bits,r.id); table.insert(bits,r.name); table.insert(bits,r.score) end
            end
        end
        for _,rows in ipairs({p.daily or {},p.weekly or {}}) do for _,m in ipairs(rows) do table.insert(bits,m.value) end end
        local sig=table.concat(bits,"|")
        status.Text=s.saveStatus
        status.TextColor3=(s.saveStatus=="SAVE RETRY" or s.saveStatus=="UNSAVED" or s.saveStatus=="LOAD UNAVAILABLE") and gold or muted
        subtitle.Text=self.tab:upper().." / LEVEL "..progress.level
        for name,b in pairs(buttons) do
            b.BackgroundColor3=name==self.tab and UI.color.selected or UI.color.button
            b.TextColor3=name==self.tab and UI.color.cyan or white
        end
        if sig==self.signature then return end
        self.signature=sig
        local old=scroll.CanvasPosition
        for _,child in ipairs(scroll:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
        order=0
        if self.tab=="Career" then
            local f=row(84)
            UI.finish(f,true); UI.edge(f,cyan,.48)
            local title=Career.item("title",p.title)
            local heading=text(f,"LEVEL "..progress.level.."  •  "..(title and title.name or "Rookie"),16,cyan,true)
            heading.Font=UI.font.display; heading.TextSize=19; heading.Position=UDim2.fromOffset(10,5); heading.Size=UDim2.new(1,-20,0,29)
            local xp=text(f,progress.into.." / "..progress.needed.." XP to next level",12,white,false)
            xp.Position=UDim2.fromOffset(10,36); xp.Size=UDim2.new(1,-20,0,20)
            bar(f,progress.into/progress.needed,cyan,66)
            local nextItem=Screen.nextUnlock(p)
            if nextItem then
                local nextCard=row(55)
                local nextHeading=text(nextCard,"NEXT UNLOCK",10,muted,true); nextHeading.Position=UDim2.fromOffset(10,4); nextHeading.Size=UDim2.new(1,-20,0,14)
                local unlock=text(nextCard,nextItem.name.."  •  Level "..nextItem.level,15,gold,true); unlock.Position=UDim2.fromOffset(10,21); unlock.Size=UDim2.new(1,-20,0,27)
            else line("All level-based cosmetics unlocked",gold,true) end
            local repeatRow=row(56)
            local repeatTitle=text(repeatRow,"Repeat matchmaking",14,white,true)
            repeatTitle.Position=UDim2.fromOffset(10,3); repeatTitle.Size=UDim2.new(1,-110,0,24)
            local repeatSub=text(repeatRow,"Session only",11,muted,false)
            repeatSub.Position=UDim2.fromOffset(10,27); repeatSub.Size=UDim2.new(1,-110,0,20)
            local repeating=s.autoJoin==true
            local repeatButton=button(repeatRow,repeating and "ON" or "OFF")
            repeatButton.Position=UDim2.new(1,-94,0,6); repeatButton.Size=UDim2.fromOffset(84,44)
            repeatButton.BackgroundColor3=repeating and UI.color.selected or UI.color.button
            repeatButton.Activated:Connect(function() remote:FireServer("autoJoin",not repeating) end)
            line("PERSONAL RECORDS",cyan,true)
            metrics({{"PERSONAL BEST",p.best,gold},{"RANKED SOLO",p.soloBest}})
            metrics({{"MATCHES",p.rounds},{"WINS",p.wins,UI.color.success}})
            line("ARCADE PERSONAL BESTS",cyan,true)
            local function time(ms) return ms and string.format("%.2fs",ms/1000) or "—" end
            metrics({{"PARKOUR",time(arcade.parkour),cyan},{"ORB SPRINT",time(arcade.sprint),gold}})
            line("LIFETIME TOTALS",cyan,true)
            metrics({{"ORBS",p.orbs},{"DEPOSITS",p.deposits}})
            metrics({{"BANKED",p.points,gold},{"LARGEST HAUL",p.largest}})
            line("XP and unlocks are cosmetic only",muted,false)
            line("SETTINGS • saved to profile",cyan,true)
            for _,setting in ipairs({{"sound","All sound"},{"music","Arena music"},{"motion","Motion & camera"},{"minimap","Arena minimap"},{"largeText","Larger HUD text"},{"lowGraphics","Low graphics mode"}}) do
                local key,name=setting[1],setting[2]
                local f=row(52)
                local caption=text(f,name,13,white,true); caption.Position=UDim2.fromOffset(10,0); caption.Size=UDim2.new(1,-110,1,0)
                local value=p.settings[key]
                local control=button(f,value and "ON" or "OFF"); control.BackgroundColor3=value and UI.color.selected or UI.color.button; control.TextColor3=value and UI.color.cyan or muted; control.Position=UDim2.new(1,-94,0,4); control.Size=UDim2.fromOffset(84,44)
                control.Activated:Connect(function() remote:FireServer("settings",{key=key,value=not value}) end)
            end
        elseif self.tab=="Locker" then
            local filter=row(6+math.ceil(#Screen.Slots/2)*47)
            for i,slot in ipairs(Screen.Slots) do
                local count,total=Screen.collection(p,slot)
                local b=button(filter,Screen.SlotNames[slot].."  "..count.."/"..total)
                b.Position=UDim2.new(((i-1)%2)/2,4,0,4+math.floor((i-1)/2)*47)
                b.Size=UDim2.new(.5,-8,0,44)
                b.BackgroundColor3=self.slot==slot and UI.color.selected or UI.color.button
                b.TextColor3=self.slot==slot and cyan or white
                b.Activated:Connect(function() preview:hide(); self.slot=slot; self.signature=nil; self:render(true) end)
            end
            local slot=self.slot
            line(Screen.SlotNames[slot]:upper().." • COLLECTION",cyan,true)
            do
                for _,item in ipairs(Career.catalog(slot)) do
                    local unlocked=Career.canEquip(p,slot,item.id)
                    local equipped=p[slot]==item.id
                    local f=row(94)
                    local swatch=new("Frame",f,{Name="Item color",Position=UDim2.fromOffset(8,8),Size=UDim2.fromOffset(5,31),BackgroundColor3=item.rgb and Color3.fromRGB(table.unpack(item.rgb)) or (equipped and gold or cyan),BorderSizePixel=0}); corner(swatch,3)
                    local left=text(f,item.name,14,item.rgb and Color3.fromRGB(table.unpack(item.rgb)) or white,true)
                    left.Position=UDim2.fromOffset(19,3); left.Size=UDim2.new(1,-29,0,24)
                    local sub=text(f,equipped and "Currently equipped" or (unlocked and "Unlocked" or (item.season and "Season goal" or (item.collection and "Complete collection" or ("Level "..item.level)))),12,equipped and UI.color.success or muted,false)
                    sub.Position=UDim2.fromOffset(19,27); sub.Size=UDim2.new(1,-29,0,19)
                    local equip=button(f,equipped and "Equipped" or (unlocked and "Equip" or "Locked"))
                    equip.Position=UDim2.new(.5,3,0,46); equip.Size=UDim2.new(.5,-9,0,44)
                    local inspect=button(f,"Preview"); inspect.Position=UDim2.fromOffset(6,46); inspect.Size=UDim2.new(.5,-9,0,44)
                    inspect.Activated:Connect(function() preview:show(slot,item,unlocked,equipped) end)
                    equip.Active=unlocked and not equipped; equip.AutoButtonColor=equip.Active
                    equip.BackgroundColor3=equipped and Color3.fromRGB(30,107,92) or UI.color.button
                    equip.TextColor3=equipped and UI.color.success or (unlocked and white or muted)
                    equip.Activated:Connect(function()
                        if equip.Active then remote:FireServer("equip",{slot=slot,item=item.id}) end
                    end)
                end
            end
        elseif self.tab=="Ranks" then
            local ranks=s.rankings or {global={},weekly={},status="Loading rankings"}
            line("SOLO MATCH BESTS",cyan,true)
            line(ranks.status or "Loading rankings",muted,false)
            for _,section in ipairs({{name="ALL-TIME • TOP 10",rows=ranks.global or {}},{name="THIS WEEK • TOP 10",rows=ranks.weekly or {}}}) do
                line(section.name,gold,true)
                if #section.rows==0 then line("No available scores",muted,false) end
                for i,r in ipairs(section.rows) do
                    local f=row(32)
                    local rankRow=UI.scoreRow(f,"Rank entry"); rankRow.Position=UDim2.fromOffset(3,2); rankRow.Size=UDim2.new(1,-6,1,-4)
                    UI.resizeScoreRow(rankRow,28,true,p.settings.largeText)
                    UI.setScoreRow(rankRow,{id=r.id,name=r.name,rank=i,objective=r.score},nil,"solo",true)
                end
            end
            line("Only completed human solo scores",muted,false)
        else
            if p.season then
                local season=p.season; line("SEASON • "..season.name,cyan,true)
                local f=row(70)
                local heading=text(f,season.done and "Season trail unlocked!" or "Unlock seasonal trail",14,season.done and gold or white,true)
                heading.Position=UDim2.fromOffset(10,3); heading.Size=UDim2.new(1,-20,0,23)
                local desc=text(f,season.value.."/"..season.goal.." banked this season",12,muted,false)
                desc.Position=UDim2.fromOffset(10,27); desc.Size=UDim2.new(1,-20,0,20)
                bar(f,season.done and 1 or season.value/season.goal,season.done and gold or cyan,55)
            end
            for _,section in ipairs({{name="DAILY • resets 00:00 UTC",rows=p.daily or {}},{name="WEEKLY • resets Monday UTC",rows=p.weekly or {}}}) do
                line(section.name,cyan,true)
                for _,m in ipairs(section.rows) do
                    local f=row(70)
                    local heading=text(f,m.name..(m.done and "  ✓" or ""),14,m.done and gold or white,true)
                    heading.Position=UDim2.fromOffset(10,3); heading.Size=UDim2.new(1,-20,0,23)
                    local desc=text(f,m.value.."/"..m.goal.."  •  +"..m.xp.." XP"..(m.done and " earned" or ""),12,muted,false)
                    desc.Position=UDim2.fromOffset(10,27); desc.Size=UDim2.new(1,-20,0,20)
                    bar(f,m.value/m.goal,m.done and gold or cyan,55)
                end
            end
            line("COSMETIC COLLECTIONS",cyan,true)
            for _,set in ipairs(Career.collectionRows(p)) do
                local f=row(68)
                local heading=text(f,set.name.."  •  "..set.value.."/"..set.goal,14,set.done and gold or white,true); heading.Position=UDim2.fromOffset(10,3); heading.Size=UDim2.new(1,-20,0,22)
                local desc=text(f,"Reward title: "..set.reward,12,muted,false); desc.Position=UDim2.fromOffset(10,27); desc.Size=UDim2.new(1,-20,0,18)
                bar(f,set.value/set.goal,set.done and gold or cyan,54)
            end
            line("LIFETIME MILESTONES",cyan,true)
            for _,m in ipairs(Career.milestones(p)) do
                local f=row(70)
                local heading=text(f,m.name..(m.done and "  ✓" or ""),14,m.done and gold or white,true)
                heading.Position=UDim2.fromOffset(10,3); heading.Size=UDim2.new(1,-20,0,23)
                local desc=text(f,m.desc.."  •  "..m.value.."/"..m.goal,12,muted,false)
                desc.Position=UDim2.fromOffset(10,27); desc.Size=UDim2.new(1,-20,0,20)
                bar(f,m.value/m.goal,m.done and gold or cyan,55)
            end
        end
        scroll.CanvasPosition=reset and Vector2.zero or old
    end
    function self:update(snapshot)
        self.snapshot=snapshot
        preview:setMotion(snapshot.profile.settings.motion)
        self:render(false)
    end
    return self
end
return Panel
