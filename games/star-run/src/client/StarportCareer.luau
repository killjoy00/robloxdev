-- Station interfaces use only confirmed server state. No client-derived reward or score submission.
local RS=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local MarketplaceService=game:GetService("MarketplaceService")
local shared=RS:WaitForChild("Shared")
local Career=require(shared:WaitForChild("Career"))
local Identity=Career.Identity
local Modes=require(shared:WaitForChild("FlightModes"))
local Campaign=require(shared:WaitForChild("Campaign"))
local Curve=require(shared:WaitForChild("Curve"))
local Meta=require(shared:WaitForChild("Meta"))
local Catalog=require(shared:WaitForChild("Abilities"))
local Build=require(shared:WaitForChild("Build"))
local Results=require(shared:WaitForChild("Results"))
local Product=require(shared:WaitForChild("CosmeticProduct"))
local Achievements=require(shared:WaitForChild("Achievements"))
local Panels={}
Panels.Kinds={assist=true,achievements=true,recordsMore=true,daily=true,difficulty=true,history=true,historyDetail=true,codex=true,boards=true,styles=true,preferences=true,intelligence=true,coop=true,observatory=true,identity=true,identityItem=true,graphics=true}
local boardKeys={"daily","campaign","endless","hop","coop"}
local boardLabels={daily="DAILY",campaign="CAMPAIGN",endless="ENDLESS",hop="GRAVITY HOP",coop="CONVOY"}
local groups={"enemies","bosses","abilities","fusions","weapons"}
local entries={}
for _,group in ipairs(groups) do entries[group]={} end
for id,e in pairs(Campaign.Enemies) do
    if id~="module" and not Campaign.isBoss(id) then
        table.insert(entries.enemies,{id="enemy:"..id,name=Results.enemyName(id,Campaign),description=string.format("Hull: %d\nDamage: %d\nShoots: %s%s",e[1],e[2],e[5] and (Results.TakenNames[e[5]] or e[5]) or "Nothing",e[6] and ("\nCauses: "..e[6]) or "")})
    end
end
table.sort(entries.enemies,function(a,b)return a.name<b.name end)
for i,world in ipairs(Campaign.Worlds) do table.insert(entries.bosses,{id="enemy:"..world.boss,name=world.bossName,description=world.name.."\n"..world.description.."\nHull: "..Curve.Sectors[i].bossHp..(world.modules and ("\nParts: "..table.concat(world.modules,", ")) or "\nWatch for the big beam.")}) end
table.insert(entries.bosses,{id="enemy:boss_warden",name="The Last Custodian",description="SILENT ARCHIVE\nUse any ability to stop its attacks and expose the core. It has three phases."})
for _,id in ipairs(Catalog.Order) do local a=Catalog.ById[id];table.insert(entries.abilities,{id="ability:"..id,name=a.name,description=a.description.."\nRecharge: "..string.format("%.1fs",Catalog.cooldown(id,1))}) end
for _,id in ipairs(Catalog.FusionOrder) do local a=Catalog.Fusions[id];local parts={};for _,key in ipairs(a.parts) do table.insert(parts,Catalog.ById[key] and Catalog.ById[key].name or key) end;table.insert(entries.fusions,{id="ability:"..id,name=a.name,description=a.description.."\nMade from: "..table.concat(parts," + ")}) end
for _,id in ipairs(Build.WeaponOrder) do local w=Build.Weapons[id];table.insert(entries.weapons,{id="weapon:"..id,name=w.name,description=w.description}) end
local function opt(title,fn) return {title,fn} end
local function nextIndex(i,count) return i%math.max(1,count)+1 end
local function score(n) return tostring(math.floor(n or 0)) end
local function rows(map,limit)
    local out={}
    for i,row in ipairs(Results.rows(map)) do
        if i>limit then break end
        table.insert(out,Results.name(row.id,Catalog,Build).." "..score(row.value))
    end
    return #out>0 and table.concat(out," · ") or "None"
end
local function rankRows(map,limit)
    local out={}
    for i,row in ipairs(Results.rows(map)) do if i>limit then break end;table.insert(out,Results.name(row.id,Catalog,Build).." rank "..score(row.value)) end
    return #out>0 and table.concat(out," · ") or "None"
end
function Panels.attach(client)
    client.career={historyIndex=1,detailPage=1,group=1,entry=1,styleIndex=1,boardIndex=1,boards={},prefIndex=1,identitySlot=1,identityItem=1}
    task.spawn(function()
        local channel=RS:WaitForChild("StarRunBoards",15)
        if not channel then return end
        client.career.channel=channel
        channel.OnClientEvent:Connect(function(kind,day,list,err)
            if not boardLabels[kind] then return end
            client.career.boards[kind]={day=day,list=list,error=err,at=client.clock}
            if client.custom=="boards" then Panels.render(client,"boards") end
        end)
    end)
end
function Panels.request(client,kind)
    if client.qaPreview then return end
    local c=client.career
    if c.channel and (not c.requestAt or client.clock-c.requestAt>2.2) then
        c.requestAt=client.clock
        c.channel:FireServer(kind)
    end
end
function Panels.open(client,kind)
    if not Panels.Kinds[kind] then return end
    local c=client.career
    if kind=="boards" then Panels.request(client,boardKeys[c.boardIndex]) end
    Panels.render(client,kind)
end
function Panels.render(client,kind)
    local s=client.state;local p=s.profile;local c=client.career
    local function open(k) client:openCustom(k) end
    local function send(k,v) client.send(k,v) end
    local function pref(k,v) send("preference",{key=k,value=v}) end
    local can=not s.busy and not s.loading and not s.blocked and not s.pendingPurchase
    local body,title,options
    if kind=="achievements" then
        title="BADGES"
        local eligible=Achievements.eligible(p);local lines={}
        local completed=0
        for _,key in ipairs(Achievements.Order) do
            local badge=Achievements.Specs[key]
            if eligible[key] then completed+=1 end
            table.insert(lines,(eligible[key] and "DONE: " or "")..badge.name.."\n"..badge.description)
        end
        body=completed.."/"..#Achievements.Order.." done. Badges show up on your Roblox profile after your progress saves."..(s.practice and "\nPractice doesn't count." or "").."\n\n"..table.concat(lines,"\n\n")
        options={opt("BACK TO RECORDS",function() open("records") end)}
    elseif kind=="recordsMore" then
        title="LEADERBOARDS & CODEX";body=""
        options={opt("LEADERBOARDS",function() open("boards") end),opt("CODEX",function() open("intelligence") end),opt("BACK TO RECORDS",function() open("records") end)}
    elseif kind=="daily" then
        local d=s.daily
        if not d then return client:content("DAILY","Loading...",{}) end
        title="DAILY · "..string.upper(Modes.dayLabel(d.day))
        body="Ship: "..Campaign.Ships[d.ship].name.."\nPilot: "..Meta.Pilots[d.pilot].name.."\n\nEveryone gets the same ship, pilot, upgrades and enemies today.\n\nYour best: "..score(d.best).."\n"..(d.paid and "You already earned today's Cores." or "Your first finish today earns Cores.")..(s.practice and "\nPractice: your score won't be saved." or "")
        options={}
        if can and not s.suspended and p.firstFlightSeen then table.insert(options,opt("PLAY TODAY'S DAILY",function() client:depart("daily") end))
        elseif not p.firstFlightSeen then table.insert(options,opt("START FIRST FLIGHT",function() client:depart("firstFlight") end))
        elseif s.suspended then body=body.."\nFinish your saved run first." end
        table.insert(options,opt("LEADERBOARD",function() c.boardIndex=1;open("boards") end))
        table.insert(options,opt("BACK TO MISSIONS",function() open("mission") end))
    elseif kind=="difficulty" then
        title="DIFFICULTY"
        body="Hard: enemies are tougher, hit harder and shoot faster. 1.25x Cores.\nInsane: everything is much tougher. 1.6x Cores.\n\nWorlds cleared: Normal "..p.difficultyBest.normal.." · Hard "..p.difficultyBest.hard.." · Insane "..p.difficultyBest.insane
        options={}
        for _,id in ipairs(Modes.Order) do local key=id;table.insert(options,opt(string.upper(Modes.Difficulties[key].name)..(p.settings.difficulty==key and " (SELECTED)" or ""),function() if can and not s.suspended then pref("difficulty",key) end end)) end
    elseif kind=="history" or kind=="historyDetail" then
        local list=p.history or {};c.historyIndex=math.clamp(c.historyIndex,1,math.max(1,#list))
        local row=list[c.historyIndex]
        title="RECENT RUNS"..(row and (" · "..c.historyIndex.."/"..#list) or "")
        if not row then body="Your runs will show up here.";options={opt("BACK TO RECORDS",function() open("records") end)}
        else
            local mode=(row.day~="" and "DAILY" or row.mode=="coop" and "CONVOY" or string.upper(row.mode)).." · "..Modes.dayLabel(row.day~="" and row.day or row.date)
            if kind=="historyDetail" then
                title=c.detailPage==1 and "BUILD" or "DAMAGE"
                if c.detailPage==1 then body=(row.mode=="coop" and "The team's shared build\n" or "")..Campaign.Ships[row.ship].name.." · "..Meta.Pilots[row.pilot].name.."\nWeapons: "..rankRows(row.weapons,4).."\nAbilities: "..rankRows(row.abilities,12).."\nUpgrades: "..rankRows(row.systems,12)
                else body="Dealt "..score(row.totalDealt).."\n"..rows(row.dealt,8).."\n\nTaken "..score(row.totalTaken).."\n"..rows(row.taken,8) end
                options={opt(c.detailPage==1 and "SEE DAMAGE" or "SEE BUILD",function() c.detailPage=nextIndex(c.detailPage,2);Panels.render(client,kind) end),opt("BACK TO THE RUN",function() open("history") end)}
            else
                body=mode.."\n"..Campaign.Ships[row.ship].name.." · "..string.upper(string.sub(row.difficulty,1,1))..string.sub(row.difficulty,2)..(row.role~="" and (" · "..row.role) or "").."\n\n"..row.reason.."\n"..row.world.."/4 worlds"..(row.endless>0 and " · "..row.endless.." Endless sectors" or "").." · "..math.floor(row.seconds/60).."m "..(row.seconds%60).."s\nLevel "..row.level.." · "..row.kills.." kills · +"..row.cores.." Cores\nScore "..score(row.score)
                options={opt("BUILD & DAMAGE",function() c.detailPage=1;open("historyDetail") end),opt("OLDER RUN  ›",function() c.historyIndex=nextIndex(c.historyIndex,#list);Panels.render(client,kind) end),opt("BACK TO RECORDS",function() open("records") end)}
            end
        end
    elseif kind=="codex" then
        local group=groups[c.group];local list=entries[group];c.entry=math.clamp(c.entry,1,#list);local e=list[c.entry]
        local known=(p.discovery or {})[e.id]
        local found=0;for _,entry in ipairs(list) do if (p.discovery or {})[entry.id] then found+=1 end end
        title=string.upper(group).." · "..found.."/"..#list.." FOUND"
        body=known and (e.name.."\n\n"..e.description) or ("???\n\nFinish a run where you "..((group=="enemies" or group=="bosses") and "meet it" or "use it").." to fill this in.")
        options={opt("NEXT ENTRY  ›",function() c.entry=nextIndex(c.entry,#list);Panels.render(client,kind) end),opt("NEXT CATEGORY  ›",function() c.group=nextIndex(c.group,#groups);c.entry=1;Panels.render(client,kind) end),opt("BACK TO CODEX",function() open("intelligence") end)}
    elseif kind=="intelligence" then
        title="CODEX";body="Everything you've met or used fills in here."
        options={opt("ENEMIES, WEAPONS & ABILITIES",function() open("codex") end),opt("RIVALS",function() client:catalog("rivals") end),opt("STRANGE SIGNAL",function() open("secret") end)}
    elseif kind=="boards" then
        local key=boardKeys[c.boardIndex];local data=c.boards[key]
        title=boardLabels[key].." LEADERBOARD"
        if data and data.error then body=data.error
        elseif not data or (key=="daily" and data.day~=(s.daily and s.daily.day)) then body="Loading scores..."
        else
            local lines={}
            for i,row in ipairs(data.list or {}) do
                local value=key=="hop" and string.format("%.2fs",row.value/1000) or score(row.value)
                table.insert(lines,string.format("%02d  %s   %s",i,row.name,value))
            end
            body=(#lines>0 and table.concat(lines,"\n") or "No scores yet.").."\n\nYour best: "..(key=="hop" and (p.bestHop>0 and string.format("%.2fs",p.bestHop/1000) or "none yet") or score(key=="daily" and s.daily.best or key=="campaign" and p.bestCampaign or key=="endless" and p.stats.maxEndless or p.bestCoop))
        end
        options={opt("NEXT BOARD  ›",function() c.boardIndex=nextIndex(c.boardIndex,#boardKeys);Panels.request(client,boardKeys[c.boardIndex]);Panels.render(client,kind) end),opt("REFRESH",function() Panels.request(client,key);Panels.render(client,kind) end),opt("BACK TO RECORDS",function() open("records") end)}
    elseif kind=="styles" then
        local id=Career.StyleOrder[c.styleIndex];local style=Career.Styles[id];local ship=s.selectedShip
        local owned=Career.styleOwned(p,id,s.premium)
        title="SHIP PAINT · "..style.name
        body=Campaign.Ships[ship].name.."\n"..style.description.."\n\n"..(owned and ((p.styles[ship] or "standard")==id and "Equipped" or "") or Identity.requirement(style))
        options={}
        if owned and can and not s.suspended and (p.styles[ship] or "standard")~=id then table.insert(options,opt("EQUIP "..string.upper(style.name),function() send("equipStyle",{ship=ship,style=id}) end))
        elseif style.premium and not owned and s.passId and s.passId>0 then table.insert(options,opt("SEE THE PAINT COLLECTION",function() MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer,s.passId) end))
        elseif style.premium and not owned then body=body.."\nIt's not on sale yet." end
        table.insert(options,opt("NEXT PAINT  ›",function() c.styleIndex=nextIndex(c.styleIndex,#Career.StyleOrder);Panels.render(client,kind) end))
        table.insert(options,opt("CHOOSE SHIP",function() client:open("ship:"..ship) end))
        if client.previewStyle then client:previewStyle(ship,id) end
    elseif kind=="identity" or kind=="identityItem" then
        local slot=Identity.Order[c.identitySlot]
        local list=Identity.Catalog[slot];c.identityItem=math.clamp(c.identityItem,1,#list)
        local item=list[c.identityItem]
        local equipped=(p.identity or {})[slot] or list[1].id
        local owned=Identity.owned(p,slot,item.id,s.premium)
        title=string.upper(Identity.Names[slot])
        if kind=="identity" then
            body="Equipped: "..Identity.BySlot[slot][equipped].name.."\n\n"..c.identitySlot.."/"..#Identity.Order
            options={opt("CHANGE IT",function() c.identityItem=1;open("identityItem") end),opt("NEXT CATEGORY  ›",function() c.identitySlot=nextIndex(c.identitySlot,#Identity.Order);c.identityItem=1;Panels.render(client,kind) end),opt("SHIP PAINT",function() open("styles") end)}
        else
            body=item.name.."\n"..(equipped==item.id and "Equipped" or owned and "" or Identity.requirement(item)).."\n\n"..c.identityItem.."/"..#list
            options={}
            if can and not s.suspended and owned and equipped~=item.id then table.insert(options,opt("EQUIP "..string.upper(item.name),function() send("equipIdentity",{slot=slot,id=item.id}) end))
            elseif item.premium and not owned and s.passId and s.passId>0 then table.insert(options,opt("SEE THE PAINT COLLECTION",function() MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer,s.passId) end)) end
            table.insert(options,opt("NEXT  ›",function() c.identityItem=nextIndex(c.identityItem,#list);Panels.render(client,kind) end))
            table.insert(options,opt("BACK",function() open("identity") end))
        end
    elseif kind=="preferences" then
        title="SETTINGS"
        local keys={"music","effects"};local names={"OFF","LOW","MEDIUM","HIGH"}
        body="Music: "..names[p.settings.music+1].."\nSound effects: "..names[p.settings.effects+1]
        options={}
        for _,key in ipairs(keys) do local k=key;table.insert(options,opt(k=="effects" and "CHANGE SOUND EFFECTS" or "CHANGE MUSIC",function()
            if can and not s.suspended then pref(k,(p.settings[k]+1)%4) end
        end)) end
        table.insert(options,opt("GRAPHICS & ACCESSIBILITY",function() open("graphics") end))
    elseif kind=="graphics" then
        title="GRAPHICS & ACCESSIBILITY"
        local q=p.settings.quality or "auto"
        body="Detail: "..string.upper(q).."\nReduced motion: "..(p.settings.reduced and "ON" or "OFF").."\nHigh contrast warnings: "..(p.settings.highContrast and "ON" or "OFF").."\n\nAuto lowers the detail on slower devices."
        options={opt("CHANGE DETAIL",function() if can and not s.suspended then pref("quality",q=="auto" and "high" or q=="high" and "low" or "auto") end end),opt("TOGGLE REDUCED MOTION",function() if can and not s.suspended then pref("reduced",not p.settings.reduced) end end),opt("TOGGLE HIGH CONTRAST",function() if can and not s.suspended then pref("highContrast",not p.settings.highContrast) end end)}
    elseif kind=="coop" then
        local q=s.squad or {count=0}
        title="CONVOY  ·  "..q.count.."/4"
        local names={}
        for i,id in ipairs(q.roster or {}) do
            local pilot=Players:GetPlayerByUserId(id)
            table.insert(names,(pilot and pilot.DisplayName or "Pilot")..(i==1 and " (captain)" or ""))
        end
        local roster=#names>0 and table.concat(names,", ") or "Nobody's here yet."
        body=roster.."\n\nYou need 2 to 4 players. The captain picks the team's upgrades. You can't save and exit a Convoy."
        options={}
        if s.practice then body="You can't join a Convoy while your progress isn't saving."
        elseif s.suspended or s.pendingPurchase then body=s.suspended and "Finish your saved run first." or "Your last purchase needs to save first."
        elseif not p.firstFlightSeen then
            body="Finish First Flight or skip it to join. You can play it later."
            options={opt("FIRST FLIGHT",function() if can then client:depart("firstFlight") end end),
                opt("SKIP TRAINING",function() if can then send("skipFirstFlight") end end)}
        else
            if q.joined and q.captain and q.count>=2 then
                table.insert(options,opt("LAUNCH CONVOY",function() if can then send("coopLaunch") end end))
            elseif not q.joined and q.count<4 then
                table.insert(options,opt(q.count==0 and "START A CONVOY" or "JOIN CONVOY",function() if can then send("coopJoin") end end))
            elseif not q.joined then body="This Convoy is full. Wait for the next one.\n"..roster
            elseif not q.captain then body="Waiting for the captain to launch.\n"..roster end
            if q.joined and q.count<4 then
                table.insert(options,opt(c.inviting and "CHECKING…" or "INVITE FRIENDS",function()
                    if c.inviting then return end
                    c.inviting=true
                    task.spawn(function()
                        local social=game:GetService("SocialService")
                        local ok,allowed=pcall(function() return social:CanSendGameInviteAsync(Players.LocalPlayer) end)
                        local current=client.state.squad
                        c.inviting=false
                        if client.custom~="coop" or not current or not current.joined or current.count>=4 then return end
                        local opened=ok and allowed and pcall(function()
                            local invite=Instance.new("ExperienceInviteOptions")
                            invite.PromptMessage="Join my Convoy in Star/Run!"
                            invite.LaunchData="star-run-convoy-v1"
                            social:PromptGameInvite(Players.LocalPlayer,invite)
                        end)
                        c.inviteNote=not opened and "Invites didn't open. Friends can still join your server from Roblox." or nil
                        if client.custom=="coop" then Panels.render(client,"coop") end
                    end)
                end))
                if c.inviteNote then body=c.inviteNote.."\n"..body end
            end
            if q.joined then table.insert(options,opt("LEAVE CONVOY",function() send("coopLeave") end)) end
        end
    elseif kind=="observatory" then
        title="OBSERVATION DECK";body="Good spot to watch other players launch."
        options={opt("LEADERBOARDS",function() open("boards") end),opt("STRANGE SIGNAL",function() open("secret") end),opt("STATION MAP",function() open("map") end)}
    end
    if title then client:content(title,body,options) end
end
return Panels
