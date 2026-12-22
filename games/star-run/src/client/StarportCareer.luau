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
local boardLabels={daily="DAILY CHALLENGE",campaign="CAMPAIGN SCORE",endless="ENDLESS DEPTH",hop="GRAVITY HOP",coop="COOPERATIVE EXPEDITION"}
local groups={"enemies","bosses","abilities","fusions","weapons"}
local entries={}
for _,group in ipairs(groups) do entries[group]={} end
for id,e in pairs(Campaign.Enemies) do
    if id~="module" and not Campaign.isBoss(id) then
        table.insert(entries.enemies,{id="enemy:"..id,name=string.upper(string.gsub(id,"_"," ")),description=string.format("Base hull: %d\nAttack power: %d\nProjectile: %s\n%s",e[1],e[2],e[5] or "None",e[6] and ("Status: "..e[6]) or "Standard defenses")})
    end
end
table.sort(entries.enemies,function(a,b)return a.name<b.name end)
for i,world in ipairs(Campaign.Worlds) do table.insert(entries.bosses,{id="enemy:"..world.boss,name=world.bossName,description=world.name.."\n"..world.description.."\nBase hull: "..Curve.Sectors[i].bossHp..(world.modules and ("\nObjectives: "..table.concat(world.modules,", ")) or "\nWatch the heavy beam warning.")}) end
table.insert(entries.bosses,{id="enemy:boss_warden",name="The Last Custodian",description="SILENT ARCHIVE\nInterrupt locks with a ready ability. Expose the core and defeat all three phases."})
for _,id in ipairs(Catalog.Order) do local a=Catalog.ById[id];table.insert(entries.abilities,{id="ability:"..id,name=a.name,description=a.description.."\nBase cooldown: "..string.format("%.1fs",Catalog.cooldown(id,1))}) end
for _,id in ipairs(Catalog.FusionOrder) do local a=Catalog.Fusions[id];local parts={};for _,key in ipairs(a.parts) do table.insert(parts,Catalog.ById[key] and Catalog.ById[key].name or key) end;table.insert(entries.fusions,{id="ability:"..id,name=a.name,description=a.description.."\nComponents: "..table.concat(parts," + ")}) end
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
    for i,row in ipairs(Results.rows(map)) do if i>limit then break end;table.insert(out,Results.name(row.id,Catalog,Build).." R"..score(row.value)) end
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
        title="ROBLOX ACHIEVEMENTS"
        local eligible=Achievements.eligible(p);local lines={}
        local completed=0
        for _,key in ipairs(Achievements.Order) do
            local badge=Achievements.Specs[key]
            if eligible[key] then completed+=1 end
            table.insert(lines,(eligible[key] and "REQUIREMENT MET — " or "LOCKED — ")..badge.name.."\n"..badge.description)
        end
        body=completed.."/"..#Achievements.Order.." requirements met. Roblox grants badges after progress is saved. Check your Roblox profile for confirmed awards."..(s.practice and "\nPractice does not award badges." or "").."\n\n"..table.concat(lines,"\n\n")
        options={opt("BACK TO FLIGHT RECORDS",function() open("records") end)}
    elseif kind=="recordsMore" then
        title="RECORDS & INTELLIGENCE";body="Inspect your flight history, rankings, badge requirements and enemy intelligence."
        options={opt("LEADERBOARDS",function() open("boards") end),opt("INTELLIGENCE CENTER",function() open("intelligence") end),opt("BACK TO FLIGHT RECORDS",function() open("records") end)}
    elseif kind=="daily" then
        local d=s.daily
        if not d then return client:content("DAILY CHALLENGE","Waiting for the server's UTC challenge.",{}) end
        title="DAILY / "..d.day.." UTC"
        body=Campaign.Ships[d.ship].name.." + "..Meta.Pilots[d.pilot].name.."\n"..d.grade.." standardized Hangar ("..d.share.."% budget)\nNormal difficulty • fixed seed • same loadout for everyone\n\nPersonal best: "..score(d.best).."\n"..(d.paid and "First-completion Cores already claimed. Replay for score." or "First completed flight today earns Cores.")..(s.practice and "\nOffline practice: scores and rewards will not save." or "")
        options={}
        if can and not s.suspended and p.firstFlightSeen then table.insert(options,opt("LAUNCH TODAY'S DAILY",function() client:depart("daily") end))
        elseif not p.firstFlightSeen then table.insert(options,opt("BEGIN FIRST FLIGHT",function() client:depart("firstFlight") end))
        elseif s.suspended then body=body.."\nResume your saved flight first." end
        table.insert(options,opt("GLOBAL DAILY LEADERBOARD",function() c.boardIndex=1;open("boards") end))
        table.insert(options,opt("RETURN TO MISSION CONTROL",function() open("mission") end))
    elseif kind=="difficulty" then
        title="CAMPAIGN DIFFICULTY"
        body="Selected: "..string.upper(p.settings.difficulty).."\n\nNormal: standard campaign / 1x payout\nHard: tougher hulls, more damage and faster fire / 1.25x payout\nInsane: much tougher enemies and bosses / 1.6x payout\n\nBest worlds: "..p.difficultyBest.normal.." / "..p.difficultyBest.hard.." / "..p.difficultyBest.insane
        options={}
        for _,id in ipairs(Modes.Order) do local key=id;table.insert(options,opt((p.settings.difficulty==key and "SELECTED / " or "SELECT / ")..Modes.Difficulties[key].name,function() if can and not s.suspended then pref("difficulty",key) end end)) end
    elseif kind=="history" or kind=="historyDetail" then
        local list=p.history or {};c.historyIndex=math.clamp(c.historyIndex,1,math.max(1,#list))
        local row=list[c.historyIndex]
        title="FLIGHT RECORDS / "..(row and (c.historyIndex.."/"..#list) or "NO RECORDS")
        if not row then body="Your next settled campaign, Daily or cooperative expedition will appear here. Earlier runs are not reconstructed.";options={opt("LEADERBOARDS",function() open("boards") end),opt("RETURN",function() client:close() end)}
        else
            local mode=row.day~="" and ("DAILY "..row.day) or string.upper(row.mode)
            if kind=="historyDetail" then
                title="FLIGHT DETAIL / "..c.detailPage.."/3"
                if c.detailPage==1 then body=mode.." / "..row.date..(row.role~="" and (" / "..row.role) or "").."\n"..row.reason.."\n"..row.world.."/4 worlds • "..row.kills.." kills • level "..row.level.."\n"..math.floor(row.seconds/60).."m "..(row.seconds%60).."s • +"..row.cores.." Cores\nScore "..score(row.score)
                elseif c.detailPage==2 then body=(row.mode=="coop" and "SHARED FLAGSHIP BUILD\n" or "BUILD\n")..Campaign.Ships[row.ship].name.." / "..Meta.Pilots[row.pilot].name.."\nWeapons: "..rankRows(row.weapons,4).."\nAbilities: "..rankRows(row.abilities,12).."\nSystems: "..rankRows(row.systems,12)
                else body="DAMAGE\nDealt "..score(row.totalDealt).." / Taken "..score(row.totalTaken).."\n\nDealt: "..rows(row.dealt,8).."\n\nTaken: "..rows(row.taken,8) end
                options={opt("NEXT DETAIL PAGE",function() c.detailPage=nextIndex(c.detailPage,3);Panels.render(client,kind) end),opt("RETURN TO RECORD",function() open("history") end)}
            else
                body=mode.." / "..row.date.."\n"..Campaign.Ships[row.ship].name.." • "..string.upper(row.difficulty).."\n"..(row.win and "VICTORY" or "FLIGHT ENDED").." / "..row.world.."/4 worlds\nLevel "..row.level.." • "..row.kills.." kills • +"..row.cores.." Cores\nScore "..score(row.score)..(row.endless>0 and "\nEndless depth "..row.endless or "")
                options={opt("INSPECT BUILD & DAMAGE",function() c.detailPage=1;open("historyDetail") end),opt("OLDER FLIGHT  ›",function() c.historyIndex=nextIndex(c.historyIndex,#list);Panels.render(client,kind) end),opt("BACK TO FLIGHT RECORDS",function() open("records") end)}
            end
        end
    elseif kind=="codex" then
        local group=groups[c.group];local list=entries[group];c.entry=math.clamp(c.entry,1,#list);local e=list[c.entry]
        local known=(p.discovery or {})[e.id]
        local found=0;for _,entry in ipairs(list) do if (p.discovery or {})[entry.id] then found+=1 end end
        title=string.upper(group).." / "..found.."/"..#list.." DISCOVERED"
        body=known and (e.name.."\n\n"..e.description) or ("UNIDENTIFIED ENTRY "..c.entry.." / "..#list.."\n\nEncounter this enemy or use this upgrade in a settled flight to reveal its dossier.")
        options={opt("NEXT ENTRY  ›",function() c.entry=nextIndex(c.entry,#list);Panels.render(client,kind) end),opt("NEXT CATEGORY  ›",function() c.group=nextIndex(c.group,#groups);c.entry=1;Panels.render(client,kind) end),opt("INTELLIGENCE CENTER",function() open("intelligence") end)}
    elseif kind=="intelligence" then
        title="INTELLIGENCE CENTER";body="Review encountered enemy hulls, weapon systems, active abilities and fusion recipes. Rival dossiers remain separate. Archive transmissions are recovered during expeditions."
        options={opt("OPEN DISCOVERY CODEX",function() open("codex") end),opt("RIVAL CAPTAINS",function() client:catalog("rivals") end),opt("ARCHIVE TRANSMISSION",function() open("secret") end)}
    elseif kind=="boards" then
        local key=boardKeys[c.boardIndex];local data=c.boards[key]
        title="LEADERBOARD / "..boardLabels[key]
        if data and data.error then body=data.error
        elseif not data or (key=="daily" and data.day~=(s.daily and s.daily.day)) then body="Requesting verified global records..."
        else
            local lines={}
            for i,row in ipairs(data.list or {}) do
                local value=key=="hop" and string.format("%.2fs",row.value/1000) or score(row.value)
                table.insert(lines,string.format("%02d  %s   %s",i,row.name,value))
            end
            body=(key=="daily" and (data.day.." UTC\n") or "")..(#lines>0 and table.concat(lines,"\n") or "No recorded scores yet.").."\n\nPersonal: "..(key=="hop" and (p.bestHop>0 and string.format("%.2fs",p.bestHop/1000) or "—") or score(key=="daily" and s.daily.best or key=="campaign" and p.bestCampaign or key=="endless" and p.stats.maxEndless or p.bestCoop))
        end
        options={opt("NEXT BOARD  ›",function() c.boardIndex=nextIndex(c.boardIndex,#boardKeys);Panels.request(client,boardKeys[c.boardIndex]);Panels.render(client,kind) end),opt("REFRESH",function() Panels.request(client,key);Panels.render(client,kind) end),opt("RETURN TO RECORDS",function() open("records") end)}
    elseif kind=="styles" then
        local id=Career.StyleOrder[c.styleIndex];local style=Career.Styles[id];local ship=s.selectedShip
        local owned=Career.styleOwned(p,id,s.premium)
        title="LIVERY WORKSHOP / "..style.name
        body=Campaign.Ships[ship].name.."\n"..style.description.."\n\n"..(owned and ((p.styles[ship] or "standard")==id and "EQUIPPED" or "AVAILABLE") or style.premium and "Optional cosmetic game pass" or style.daily and ("Complete "..style.daily.." distinct Daily challenges") or ("Career requirement: "..style.stat.." "..style.target)).."\nNo damage, health, score or reward effects."
        options={}
        if owned and can and not s.suspended and (p.styles[ship] or "standard")~=id then table.insert(options,opt("EQUIP "..string.upper(style.name),function() send("equipStyle",{ship=ship,style=id}) end))
        elseif style.premium and not owned and s.passId and s.passId>0 then table.insert(options,opt("VIEW COSMETIC PASS",function() MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer,s.passId) end))
        elseif style.premium and not owned then body=body.."\nPass not yet available." end
        table.insert(options,opt("NEXT FINISH  ›",function() c.styleIndex=nextIndex(c.styleIndex,#Career.StyleOrder);Panels.render(client,kind) end))
        table.insert(options,opt("CHOOSE SHIP",function() client:open("ship:"..ship) end))
        if client.previewStyle then client:previewStyle(ship,id) end
    elseif kind=="identity" or kind=="identityItem" then
        local slot=Identity.Order[c.identitySlot]
        local list=Identity.Catalog[slot];c.identityItem=math.clamp(c.identityItem,1,#list)
        local item=list[c.identityItem]
        local equipped=(p.identity or {})[slot] or list[1].id
        local owned=Identity.owned(p,slot,item.id,s.premium)
        title="OUTFITTER / "..string.upper(Identity.Names[slot])
        if kind=="identity" then
            body="Selected: "..Identity.BySlot[slot][equipped].name.."\n\n"..Identity.Names[slot].." / "..c.identitySlot.." of "..#Identity.Order.." categories\nCustomize your look, call sign and flight effects. These never affect power."
            options={opt("BROWSE "..string.upper(Identity.Names[slot]),function() c.identityItem=1;open("identityItem") end),opt("NEXT CATEGORY  ›",function() c.identitySlot=nextIndex(c.identitySlot,#Identity.Order);c.identityItem=1;Panels.render(client,kind) end),opt("SHIP LIVERIES",function() open("styles") end)}
        else
            body=item.name.."\n"..(equipped==item.id and "EQUIPPED" or owned and "AVAILABLE" or Identity.requirement(item)).."\n\n"..c.identityItem.."/"..#list.." variants. Cosmetic only."
            options={}
            if can and not s.suspended and owned and equipped~=item.id then table.insert(options,opt("EQUIP "..string.upper(item.name),function() send("equipIdentity",{slot=slot,id=item.id}) end))
            elseif item.premium and not owned and s.passId and s.passId>0 then table.insert(options,opt("VIEW PAINT COLLECTION",function() MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer,s.passId) end)) end
            table.insert(options,opt("NEXT VARIANT  ›",function() c.identityItem=nextIndex(c.identityItem,#list);Panels.render(client,kind) end))
            table.insert(options,opt("BACK TO CATEGORIES",function() open("identity") end))
        end
    elseif kind=="preferences" then
        title="STATION SETTINGS"
        local keys={"music","effects"};local names={"OFF","LOW","MEDIUM","HIGH"}
        body="Saved to your profile when confirmed.\n\nMusic: "..names[p.settings.music+1].."\nEffects: "..names[p.settings.effects+1].."\nReduced effects: "..(p.settings.reduced and "ON" or "OFF").."\n\nShip, pilot, artifact and difficulty selections are also saved."
        options={}
        for _,key in ipairs(keys) do local k=key;table.insert(options,opt(k=="reduced" and "TOGGLE REDUCED EFFECTS" or ("CHANGE "..string.upper(k)),function()
            if can and not s.suspended then if k=="reduced" then pref(k,not p.settings.reduced) else pref(k,(p.settings[k]+1)%4) end end
        end)) end
        table.insert(options,opt("GRAPHICS / ACCESSIBILITY",function() open("graphics") end))
    elseif kind=="graphics" then
        title="GRAPHICS & ACCESSIBILITY"
        local q=p.settings.quality or "auto"
        body="Detail: "..string.upper(q).."\nReduced motion / effects: "..(p.settings.reduced and "ON" or "OFF").."\nHigh contrast warnings: "..(p.settings.highContrast and "ON" or "OFF").."\n\nAuto reduces decorative effects on slower devices. No gameplay changes."
        options={opt("CHANGE DETAIL",function() if can and not s.suspended then pref("quality",q=="auto" and "high" or q=="high" and "low" or "auto") end end),opt("TOGGLE REDUCED EFFECTS",function() if can and not s.suspended then pref("reduced",not p.settings.reduced) end end),opt("TOGGLE HIGH CONTRAST",function() if can and not s.suspended then pref("highContrast",not p.settings.highContrast) end end)}
    elseif kind=="assist" then
        title="AUTO UPGRADES"
        body="For long solo campaign runs. When every card is a simple stat upgrade or repair, one is taken for you. Upgrades are spaced out now, so this is rare. Any hand with a weapon, ability or milestone waits for you."
        options={opt("AUTO UPGRADES · "..(p.settings.autoRoutine and "ON" or "OFF"),function()
            if can and not s.suspended then pref("autoRoutine",not p.settings.autoRoutine) end
        end),opt("BACK",function() open("social") end)}
    elseif kind=="coop" then
        local q=s.squad or {count=0}
        title="CONVOY  ·  "..q.count.."/4"
        local names={}
        for i,id in ipairs(q.roster or {}) do
            local pilot=Players:GetPlayerByUserId(id)
            table.insert(names,(pilot and pilot.DisplayName or "Pilot")..(i==1 and " (captain)" or ""))
        end
        local roster=#names>0 and table.concat(names,", ") or "Start a crew or invite a friend."
        body=roster.."\n2–4 pilots here. The captain launches and picks shared upgrades. No suspend."
        options={}
        if s.practice then body="Convoys need a saved profile in a live server."
        elseif s.suspended or s.pendingPurchase then body="Finish your saved flight or pending purchase first."
        elseif not p.firstFlightSeen then
            body="Finish First Flight or skip it to join your crew. You can replay training later."
            options={opt("FIRST FLIGHT",function() if can then client:depart("firstFlight") end end),
                opt("SKIP TRAINING",function() if can then send("skipFirstFlight") end end)}
        else
            if q.joined and q.captain and q.count>=2 then
                table.insert(options,opt("LAUNCH CONVOY",function() if can then send("coopLaunch") end end))
            elseif not q.joined and q.count<4 then
                table.insert(options,opt(q.count==0 and "START A CREW" or "JOIN CREW",function() if can then send("coopJoin") end end))
            elseif not q.joined then body="Crew full. Wait for the next launch.\n"..roster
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
                            invite.PromptMessage="Join my Star/Run convoy!"
                            invite.LaunchData="star-run-convoy-v1"
                            social:PromptGameInvite(Players.LocalPlayer,invite)
                        end)
                        c.inviteNote=not opened and "Invites unavailable. Ask friends to join your server from Roblox." or nil
                        if client.custom=="coop" then Panels.render(client,"coop") end
                    end)
                end))
                if c.inviteNote then body=c.inviteNote.."\n"..body end
            end
            if q.joined then table.insert(options,opt("LEAVE QUEUE",function() send("coopLeave") end)) end
        end
    elseif kind=="observatory" then
        title="OBSERVATION LOUNGE";body="Look down on the flight deck and watch departing ships. The live traffic board is linked to this server's pilots. Browse global records or read the recovered transmission."
        options={opt("GLOBAL LEADERBOARDS",function() open("boards") end),opt("ARCHIVE TRANSMISSION",function() open("secret") end),opt("STATION MAP",function() open("map") end)}
    end
    if title then client:content(title,body,options) end
end
return Panels
