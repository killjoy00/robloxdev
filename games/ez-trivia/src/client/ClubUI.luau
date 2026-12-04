local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local RS=game:GetService("ReplicatedStorage")
local GuiService=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local Club=require(RS.Shared.Club)
local Career=require(RS.Shared.Career)
local Prizes=require(RS.Shared.Prizes)
local player=Players.LocalPlayer
local C=Color3.fromRGB
local dark=C(17,27,48);local panelColor=C(30,46,73);local gold=C(255,220,119);local ice=C(235,246,255);local mint=C(110,236,199)
local M={}
local function round(p,r)
    local o=Instance.new("UICorner");o.CornerRadius=UDim.new(0,r);o.Parent=p
end
local function box(parent,name,x,y,w,h,color)
    local p=Instance.new("Frame");p.Name=name;p.Position=UDim2.fromScale(x,y);p.Size=UDim2.fromScale(w,h);p.BackgroundColor3=color;p.BorderSizePixel=0;p.ZIndex=51;p.Parent=parent;round(p,10);return p
end
local function label(parent,name,content,pos,size,color,px)
    local p=Instance.new("TextLabel");p.Name=name;p.Text=content;p.Position=pos;p.Size=size;p.BackgroundTransparency=1;p.TextColor3=color or ice;p.TextSize=px or 15;p.Font=Enum.Font.GothamMedium;p.TextWrapped=true;p.TextXAlignment=Enum.TextXAlignment.Left;p.ZIndex=52;p.Parent=parent;return p
end
local function button(parent,name,content,x,y,w,h)
    local p=Instance.new("TextButton");p.Name=name;p.Text=content;p.Position=UDim2.fromScale(x,y);p.Size=UDim2.fromScale(w,h);p.TextColor3=ice;p.TextSize=14;p.TextScaled=true;p.TextWrapped=true;p.Font=Enum.Font.GothamBold;p.BackgroundColor3=panelColor;p.BorderSizePixel=0;p.Selectable=true;p.ZIndex=53;p.Parent=parent;round(p,6)
    local limit=Instance.new("UITextSizeConstraint");limit.MinTextSize=10;limit.MaxTextSize=15;limit.Parent=p
    return p
end
local function gamepad() return tostring(Input:GetLastInputType()):find("Gamepad")~=nil end
function M.mount(gui)
    local p=box(gui,"Clubhouse",.5,.48,.92,.77,dark);p.AnchorPoint=Vector2.new(.5,.5);p.Visible=false;p.ZIndex=50
    local cap=Instance.new("UISizeConstraint");cap.MaxSize=Vector2.new(820,600);cap.Parent=p
    local title=label(p,"Title","CONTESTANT CLUB",UDim2.fromScale(.04,.016),UDim2.fromScale(.72,.09),gold,20)
    title.Font=Enum.Font.GothamBlack
    local close=button(p,"Close","CLOSE",.79,.02,.17,.08)
    local tabs={}
    local selected="missions"
    local scroll=Instance.new("ScrollingFrame");scroll.Name="Collection";scroll.Position=UDim2.fromScale(.04,.23);scroll.Size=UDim2.fromScale(.92,.73);scroll.BackgroundTransparency=1;scroll.BorderSizePixel=0;scroll.ScrollBarThickness=6;scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y;scroll.CanvasSize=UDim2.fromOffset(0,0);scroll.ZIndex=52;scroll.Parent=p
    local layout=Instance.new("UIListLayout");layout.Padding=UDim.new(0,7);layout.SortOrder=Enum.SortOrder.LayoutOrder;layout.Parent=scroll
    local viewport=Instance.new("ViewportFrame");viewport.Name="Your contestant";viewport.Position=UDim2.fromScale(.04,.24);viewport.Size=UDim2.fromScale(.36,.69);viewport.BackgroundColor3=panelColor;viewport.BorderSizePixel=0;viewport.Ambient=C(175,188,220);viewport.LightColor=C(255,239,195);viewport.LightDirection=Vector3.new(-1,-1,-1);viewport.ZIndex=52;viewport.Parent=p;round(viewport,12)
    local preview=Instance.new("WorldModel");preview.Parent=viewport
    local camera=Instance.new("Camera");camera.Parent=viewport;viewport.CurrentCamera=camera
    local function showAvatar()
        preview:ClearAllChildren()
        local char=player.Character
        if not char then return end
        local old=char.Archivable;char.Archivable=true
        local ok,clone=pcall(function() return char:Clone() end)
        char.Archivable=old
        if not ok or not clone then return end
        for _,d in ipairs(clone:GetDescendants()) do
            if d:IsA("BaseScript") or d:IsA("ModuleScript") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Sound") or d:IsA("Highlight") then d:Destroy()
            elseif d:IsA("BasePart") then d.Anchored=true;d.CanCollide=false end
        end
        clone.Parent=preview;clone:PivotTo(CFrame.new())
        local cf,size=clone:GetBoundingBox()
        local focus=cf.Position
        camera.FieldOfView=36
        camera.CFrame=CFrame.lookAt(focus+Vector3.new(0,size.Y*.12,-math.max(7,size.Y*2.1)),focus)
    end
    local order=0
    local function clear()
        for _,child in ipairs(scroll:GetChildren()) do if child~=layout then child:Destroy() end end
        order=0
    end
    local function row(heading,detail,ratio,complete)
        order+=1
        local card=Instance.new("Frame");card.Name="Entry";card.Size=UDim2.new(1,-8,0,ratio~=nil and 76 or 66);card.BackgroundColor3=panelColor;card.BorderSizePixel=0;card.LayoutOrder=order;card.ZIndex=52;card.Parent=scroll;round(card,8)
        local h=label(card,"Heading",heading,UDim2.new(0,10,0,5),UDim2.new(1,-20,0,26),complete and mint or gold,16);h.Font=Enum.Font.GothamBold
        label(card,"Detail",detail,UDim2.new(0,10,0,32),UDim2.new(1,-20,0,ratio~=nil and 21 or 28),ice,13)
        if ratio~=nil then
            local track=box(card,"Progress",.025,.80,.95,.10,C(65,82,112));track.ZIndex=53
            local bar=box(track,"Filled",0,0,math.clamp(ratio,0,1),1,complete and mint or gold);bar.ZIndex=54
        end
    end
    local function data()
        local ok,x=pcall(function() return Http:JSONDecode(player:GetAttribute("TriviaClub") or "{}") end)
        return ok and type(x)=="table" and x or {}
    end
    local function render()
        clear()
        local x=data()
        viewport.Visible=selected=="showroom"
        scroll.Position=UDim2.fromScale(viewport.Visible and .43 or .04,.23)
        scroll.Size=UDim2.fromScale(viewport.Visible and .53 or .92,.73)
        for key,b in pairs(tabs) do b.BackgroundColor3=key==selected and C(94,76,44) or panelColor end
        if not x.daily then row("Loading your career","Your saved progress will appear here.");return end
        if selected=="missions" then
            row("LOGIN STREAK",tostring(x.loginStreak or 0).." days  •  best "..tostring(x.longestLogin or 0).."  •  rewards at 3, 7 and 14 days")
            for _,group in ipairs({{name="DAILY",defs=Club.Daily,bucket=x.daily},{name="WEEKLY",defs=Club.Weekly,bucket=x.weekly}}) do
                for _,m in ipairs(group.defs) do
                    local count=math.min(m.target,tonumber(group.bucket[m.field]) or 0);local done=group.bucket.claimed and group.bucket.claimed[m.id]
                    row(group.name.."  /  "..m.label,count.." / "..m.target.."  •  +"..m.xp.." XP"..(m.unlock and " + cosmetic" or "")..(done and "  •  EARNED" or ""),count/m.target,done)
                end
            end
            row("Automatic rewards","Public arena matches count. Missions reset at UTC midnight or Monday; no purchase or manual claim.")
        elseif selected=="stats" then
            local total=x.attempted or 0
            row("TRACKED CAREER",tostring(x.matches or 0).." matches  •  "..(x.correct or 0).."/"..total.." correct  •  "..(total>0 and math.floor((x.correct or 0)/total*100+.5) or 0).."%")
            row("BEST STREAK",tostring(x.bestStreak or 0).." consecutive correct answers")
            row("TEAM SHOWDOWN",tostring(x.teamWins or 0).." team wins  /  "..tostring(x.teamMatches or 0).." team matches")
            for _,mode in ipairs({"survival","rapid"}) do
                local s=(x.modes or {})[mode] or {}
                row(mode=="survival" and "SURVIVAL SHOWDOWN" or "RAPID FIRE",tostring(s.wins or 0).." wins / "..tostring(s.matches or 0).." played • best "..tostring(s.best or 0))
            end
            local cats={}
            for name,stat in pairs(x.categories or {}) do table.insert(cats,{name=name,attempted=stat.attempted,correct=stat.correct}) end
            table.sort(cats,function(a,b) return a.name<b.name end)
            for _,c in ipairs(cats) do
                local ratio=c.attempted>0 and c.correct/c.attempted or 0
                row(c.name,c.correct.." / "..c.attempted.." correct  •  "..math.floor(ratio*100+.5).."%",ratio)
            end
            row("RECENT ARENA MATCHES","Up to your last 20 completed public matches; tracking starts with this update.")
            for _,r in ipairs(x.history or {}) do row((r.mode=="team" and "Team / " or "")..(r.event or "Showdown"),r.points.." points  •  "..r.correct.."/"..r.attempts.."  •  "..(r.won and "WIN" or "FINISHED").."  •  "..os.date("!%b %d",r.day*86400)) end
        elseif selected=="season" then
            row("FREE FOUR-WEEK REWARD TRACK","Complete public arena matches. Earned cosmetics stay unlocked after the season.")
            for _,reward in ipairs(Club.Track) do
                local count=math.min(reward.target,x.season.matches or 0);local done=x.unlocks and x.unlocks[reward.id]==true
                row(reward.name,count.." / "..reward.target.." matches"..(done and "  •  UNLOCKED" or ""),count/reward.target,done)
            end
        elseif selected=="prizes" then
            local count=Prizes.starCount(x.stars or {})
            row("HIDDEN STARS",count.." / 5 discovered around the studio",count/5,count==5)
            local secrets=x.secrets or {};row("SECRET ROOMS",(secrets.backstage and "1" or "0").." backstage  /  "..(secrets.vault and "1" or "0").." vault",((secrets.backstage and 1 or 0)+(secrets.vault and 1 or 0))/2,secrets.backstage and secrets.vault)
            for _,prize in ipairs(Prizes.Items) do
                local earned=x.unlocks and x.unlocks[prize.id]==true
                row((earned and "UNLOCKED / " or "LOCKED / ")..prize.name,prize.description,nil,earned)
            end
            row("EQUIP YOUR PRIZES","Open Career between matches to equip an earned pet, trail, buzzer or entrance.")
        else
            showAvatar()
            local owned={}
            for _,id in ipairs(string.split(player:GetAttribute("TriviaTrophies") or "",",")) do owned[id]=true end
            row("TROPHY CABINET","Your current avatar and earned collection.")
            for _,t in ipairs(Career.Trophies) do row((owned[t.id] and "EARNED  /  " or "LOCKED  /  ")..t.name,owned[t.id] and "In your cabinet" or "Keep playing to unlock",nil,owned[t.id]) end
            for _,r in ipairs(Club.Track) do if x.unlocks and x.unlocks[r.id] then row(r.name,"Season collection",nil,true) end end
            if x.unlocks and x.unlocks.leagueMedal then row("League Medal","Weekly mission reward",nil,true) end
            if x.unlocks and x.unlocks.sunrise then row("Sunrise Jacket","3-day login milestone",nil,true) end
            if x.unlocks and x.unlocks.streakHalo then row("Streak Halo","7-day login milestone",nil,true) end
        end
    end
    for i,item in ipairs({{"missions","MISSIONS"},{"stats","STATS"},{"showroom","SHOWROOM"},{"season","SEASON"},{"prizes","PRIZES"}}) do
        local b=button(p,item[1],item[2],.04+(i-1)*.185,.125,.177,.087)
        tabs[item[1]]=b;b.Activated:Connect(function() selected=item[1];scroll.CanvasPosition=Vector2.zero;render() end)
    end
    local api={}
    function api.hide()
        p.Visible=false;preview:ClearAllChildren()
        if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(p) then GuiService.SelectedObject=nil end
    end
    function api.open(tab)
        if tab and tabs[tab] then selected=tab;scroll.CanvasPosition=Vector2.zero elseif p.Visible then api.hide();return end
        p.Visible=true;render();if gamepad() then GuiService.SelectedObject=tabs[selected] end
    end
    close.Activated:Connect(api.hide)
    for _,attr in ipairs({"TriviaClub","TriviaTrophies","TriviaOutfit","TriviaAccessory","TriviaPet","TriviaTrail"}) do player:GetAttributeChangedSignal(attr):Connect(function() if p.Visible then render() end end) end
    return api
end
return M
