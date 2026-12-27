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
local Choices=require(shared:WaitForChild("Choices"))
local Progression=require(shared:WaitForChild("Progression"))
local Catalog=require(shared:WaitForChild("Abilities"))
local Build=require(shared:WaitForChild("Build"))
local Results=require(shared:WaitForChild("Results"))
local Product=require(shared:WaitForChild("CosmeticProduct"))
local Achievements=require(shared:WaitForChild("Achievements"))
local Panels={}
Panels.Kinds={assist=true,achievements=true,recordsMore=true,daily=true,difficulty=true,history=true,historyDetail=true,codex=true,boards=true,styles=true,shop=true,hangar=true,preferences=true,intelligence=true,coop=true,convoyOffer=true,wingmate=true,observatory=true,identity=true,graphics=true}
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
    client.career={historyIndex=1,detailPage=1,group=1,entry=1,boardIndex=1,boards={},prefIndex=1,look={},slot="title",pack="collection",prices={}}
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
-- Asks Roblox what this player would pay. A failed request is tried again on the next look.
local function loadPrices(client)
    local c=client.career;local passes=client.state.passes or {}
    for _,pack in ipairs(Product.Order) do
        local id=passes[pack] or 0
        if id>0 and not c.prices[pack] then
            c.prices[pack]={loading=true}
            task.spawn(function()
                local ok,info=pcall(function() return MarketplaceService:GetProductInfoAsync(id,Enum.InfoType.GamePass) end)
                c.prices[pack]=ok and info and {robux=info.IsForSale and info.PriceInRobux or nil} or {failed=true}
                if client.custom=="shop" then Panels.render(client,"shop") end
            end)
        end
    end
end
local slotNotes={
    style="",decal="",
    callsign="Shows above your pilot.",title="Shows under your pilot's name.",uniform="Your pilot wears it in the station.",helmet="Your pilot wears it in the station.",
    badge="Your pilot wears it in the station.",emote="Use it from Settings & Emote in the Lounge.",departure="Colors your engines at launch.",
    pod="Brings you home when your ship is destroyed.",celebration="Plays when a run ends.",
}
local function sentence(text) return text~="" and string.sub(text,-1)~="." and text.."." or text end
-- Everything the grids need to know about one look for this player and ship.
local function lookup(s,key,ship)
    local p=s.profile;local spec,slot,id=Career.look(key)
    local owned=Identity.unlocked(p,spec,s.premium,key,ship)
    local worn=slot=="style" and (p.styles[ship] or "standard") or slot~="style" and ((p.identity or {})[slot] or Identity.Catalog[slot][1].id)
    local colors
    if slot=="style" then
        local base=spec.color or Campaign.Ships[ship].color
        colors={base,spec.stripe,spec.trail or {120,214,255}}
        if not spec.stripe then colors={base,spec.trail or {120,214,255}} end
    elseif spec.color then colors={spec.color} end
    return {key=key,spec=spec,slot=slot,id=id,owned=owned,on=owned and worn==id,colors=colors}
end
local function tile(look,named)
    local status=look.on and "Equipped" or named or look.owned and "" or look.spec.cores and look.spec.cores.." Cores" or look.spec.pack and Product.Packs[look.spec.pack].short.." pack" or "Locked"
    return {id=look.key,title=look.spec.name,status=status,colors=look.colors,done=look.on,dim=not look.owned and not named}
end
-- The one button under a selected look: wear it, buy it with Cores, or see its pack.
local function lookAction(client,look,ship,can)
    local s=client.state;local spec=look.spec
    if look.on then return nil end
    if look.owned then
        return {"EQUIP",can and function()
            if look.slot=="style" then client.send("equipStyle",{ship=ship,style=look.id}) else client.send("equipIdentity",{slot=look.slot,id=look.id}) end
        end or nil}
    elseif spec.cores then
        local short=spec.cores-s.profile.cores
        if short>0 then return {short.." MORE CORES TO GO"} end
        return {"BUY FOR "..spec.cores.." CORES",can and function() client.send("buyLook",{key=look.key,ship=ship}) end or nil}
    end
    return nil
end
local function describe(s,look,ship)
    local text=sentence(look.spec.description or slotNotes[look.slot] or "")
    if not look.owned and not look.spec.cores then
        -- The ship beside the panel shows the paint. A small phone only has room for how to get it.
        local how=Identity.requirement(look.spec,s.profile,ship)
        text=look.slot=="style" and how or text.." "..how
    end
    if s.message and s.message~="" and not s.busy and s.pendingPurchase then text=s.message end
    return text
end
local function count(list,owned)
    local n=0;for _,id in ipairs(list) do if owned(id) then n+=1 end end
    return n,#list
end
local function counted(id,title,n,total) return {id=id,title=title,status=n.." of "..total,progress=n/total} end
local function hangarTiles(s)
    local p=s.profile;local bought,total=0,0
    for _,u in ipairs(Meta.Hangar) do bought+=p.hangar[u.id] or 0;total+=u.max end
    local outfits,have=0,0
    for _,slot in ipairs(Identity.Order) do for _,spec in ipairs(Identity.Catalog[slot]) do outfits+=1;if Identity.owned(p,slot,spec.id,s.premium) then have+=1 end end end
    return {
        counted("upgrades","Upgrades",bought,total),
        counted("fleet","Ships",count(Campaign.ShipOrder,function(id) return Campaign.owned(p,id) end)),
        counted("pilots","Pilots",count(Meta.PilotOrder,function(id) return Meta.pilotOwned(p,id) end)),
        counted("artifacts","Artifacts",count(Choices.ArtifactOrder,function(id) return Choices.owned(p,id) end)),
        counted("styles","Ship paint",count(Career.StyleOrder,function(id) return Career.styleOwned(p,id,s.premium,s.selectedShip) end)),
        counted("identity","Outfits & effects",have,outfits),
    }
end
-- Opens Roblox's invite window from the panel `kind`, if the player is still there.
local function invite(client,kind,message,link,wanted)
    local c=client.career
    if c.inviting then return end
    c.inviting=true
    task.spawn(function()
        local social=game:GetService("SocialService")
        local ok,allowed=pcall(function() return social:CanSendGameInviteAsync(Players.LocalPlayer) end)
        c.inviting=false
        if client.custom~=kind or (wanted and not wanted()) then return end
        local opened=ok and allowed and pcall(function()
            local options=Instance.new("ExperienceInviteOptions")
            options.PromptMessage=message
            options.LaunchData=link
            social:PromptGameInvite(Players.LocalPlayer,options)
        end)
        c.inviteNote=not opened and "Invites didn't open. Friends can still join your server from Roblox." or nil
        if client.custom==kind then Panels.render(client,kind) end
    end)
end
function Panels.gallery(client,kind)
    local s=client.state;local p=s.profile;local c=client.career
    local can=not s.busy and not s.loading and not s.blocked and not s.pendingPurchase and not s.suspended
    local function again() Panels.render(client,kind) end
    local ship=s.selectedShip
    if kind=="hangar" then
        client:gallery({view="hangar",title="HANGAR · "..p.cores.." CORES",tiles=hangarTiles(s),onTile=function(id)
            if id=="upgrades" then local goal=Progression.starter(p,Meta);client:catalog("upgrades",goal and goal.id)
            elseif id=="styles" or id=="identity" then client:openCustom(id)
            else client:catalog(id,id=="fleet" and s.selectedShip or id=="pilots" and s.selectedPilot or s.selectedArtifact) end
        end})
        return
    end
    local tabs,tiles,tab,look,note,action,title,selected={},{},nil,nil,nil,nil,nil,nil
    local function pick(key) c.look[kind]=key;again() end
    local function choose(id) c.look[kind]=nil;if kind=="styles" then c.ship=id elseif kind=="identity" then c.slot=id else c.pack=id;if c.prices[id] and c.prices[id].failed then c.prices[id]=nil end end;again() end
    if kind=="styles" then
        title="SHIP PAINT"
        if not c.ship or not Campaign.owned(p,c.ship) then c.ship=ship end
        ship=c.ship;tab=ship
        for _,id in ipairs(Campaign.ShipOrder) do if Campaign.owned(p,id) then table.insert(tabs,{id,Campaign.Ships[id].name}) end end
        selected=c.look[kind] or "style:"..(p.styles[ship] or "standard")
        for _,id in ipairs(Career.StyleOrder) do table.insert(tiles,tile(lookup(s,"style:"..id,ship))) end
    elseif kind=="identity" then
        title="OUTFITS & EFFECTS";tab=c.slot
        for _,slot in ipairs(Identity.Order) do table.insert(tabs,{slot,Identity.Names[slot]}) end
        selected=c.look[kind] or tab..":"..((p.identity or {})[tab] or Identity.Catalog[tab][1].id)
        for _,spec in ipairs(Identity.Catalog[tab]) do table.insert(tiles,tile(lookup(s,tab..":"..spec.id,ship))) end
    else
        title="SHOP · "..p.cores.." CORES";tab=c.pack;selected=c.look[kind]
        for _,pack in ipairs(Product.Order) do table.insert(tabs,{pack,Product.Packs[pack].short}) end
        table.insert(tabs,{"cores","For Cores"})
        local function add(key,spec,slotName)
            if (tab=="cores" and spec.cores) or spec.pack==tab then
                table.insert(tiles,tile(lookup(s,key,ship),tab=="cores" and (Identity.unlocked(p,spec,s.premium,key,ship) and slotName or spec.cores.." Cores") or slotName))
            end
        end
        for _,id in ipairs(Career.StyleOrder) do add("style:"..id,Career.Styles[id],"Ship paint") end
        for _,slot in ipairs(Identity.Order) do for _,spec in ipairs(Identity.Catalog[slot]) do add(slot..":"..spec.id,spec,Identity.Names[slot]) end end
        if tab=="supporter" then for _,pack in ipairs({"collection","cosmic"}) do table.insert(tiles,{id="pack:"..pack,title=Product.Packs[pack].name,status="Included"}) end end
    end
    if selected then
        look=lookup(s,selected,ship);note=describe(s,look,ship);action=lookAction(client,look,ship,can)
    end
    local pack=kind=="shop" and Product.Packs[tab]
    if pack then
        local owns=Product.owns(s.premium,tab)
        if not look then note=owns and "You own this pack. Pick a look to equip it." or pack.summary
        else note=Identity.Names[look.slot] and slotNotes[look.slot]~="" and slotNotes[look.slot] or sentence(look.spec.description or "Painted on your ship") end
        if not owns then
            loadPrices(client)
            local id=(s.passes or {})[tab] or 0;local price=c.prices[tab]
            local buy=function() MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer,id) end
            if id==0 then action={pack.price.." ROBUX"} -- Practice, or a pass that isn't set up.
            elseif not price or price.loading then action={"LOADING PRICE..."}
            elseif price.failed then action={"BUY THIS PACK",buy}
            elseif price.robux then action={"BUY FOR "..price.robux.." ROBUX",buy}
            else action={"NOT ON SALE"} end
        end
    elseif kind=="shop" and not look then note="Looks you can buy with the Cores you earn." end
    if look and not look.owned and look.spec.pack and kind~="shop" then
        action={"SEE THE "..string.upper(Product.Packs[look.spec.pack].short).." PACK",function() c.pack=look.spec.pack;c.look.shop=selected;client:openCustom("shop") end}
    end
    if look and not look.owned and look.spec.referral then
        if c.inviteNote then note=c.inviteNote end
        action={"INVITE A FRIEND",function() invite(client,kind,"Fly with me in Star/Run!","friend_invite") end}
    end
    if s.pendingPurchase and not s.busy then action={"TRY SAVING AGAIN",function() client.send("retryPurchase") end}
    elseif s.busy then action={"SAVING..."}
    elseif s.suspended and action and action[1]=="EQUIP" then note="Finish your saved run first." end
    client:gallery({view=kind,title=title,tabs=tabs,tab=tab,onTab=choose,tiles=tiles,selected=selected,note=note,action=action,onTile=function(id)
        local included=string.match(id,"^pack:(%w+)$")
        if included then choose(included) else pick(id) end
    end})
    -- Show the look on the real ship. Outfits that only the pilot wears leave the ship alone.
    if kind~="identity" or look.slot=="decal" or look.slot=="departure" then
        client:previewLook(ship,look and {[look.slot]=look.id} or pack and {style=tab=="collection" and "royal" or tab=="cosmic" and "nebula" or "supernova"} or {})
    else client:clearStylePreview();client:leaveInspection() end
end
function Panels.render(client,kind)
    if kind=="styles" or kind=="identity" or kind=="shop" or kind=="hangar" then return Panels.gallery(client,kind) end
    local s=client.state;local p=s.profile;local c=client.career
    local function open(k) client:openCustom(k) end
    local function send(k,v) client.send(k,v) end
    local function pref(k,v) send("preference",{key=k,value=v}) end
    local can=not s.busy and not s.loading and not s.blocked and not s.pendingPurchase
    local body,title,options,cells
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
        local left=86400-math.floor(workspace:GetServerTimeNow())%86400
        cells=Panels.streak(d)
        body="Finish the Daily every day for a bigger bonus. Miss a day and you start over. Seven days in a row unlocks Streak paint.\n\nShip: "..Campaign.Ships[d.ship].name.."\nPilot: "..Meta.Pilots[d.pilot].name.."\nEveryone gets the same upgrades and enemies.\n\nYour best today: "..score(d.best).."\nNext Daily in "..math.floor(left/3600).."h "..math.floor(left%3600/60).."m"..(s.practice and "\nPractice: your score won't be saved." or "")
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
                body=mode.."\n"..Campaign.Ships[row.ship].name.." · "..string.upper(string.sub(row.difficulty,1,1))..string.sub(row.difficulty,2)..(row.role~="" and (" · "..row.role) or "").."\n\n"..row.reason.."\n"..row.world.."/4 worlds"..(row.endless>0 and " · "..row.endless.." Endless sectors" or "").." · "..math.floor(row.seconds/60).."m "..(row.seconds%60).."s\nLevel "..row.level.." · "..row.destroyed.." kills · +"..row.cores.." Cores\nScore "..score(row.score)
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
                    invite(client,"coop","Join my Convoy in Star/Run!","star-run-convoy-v1",function()
                        local current=client.state.squad
                        return current and current.joined and current.count<4
                    end)
                end))
                if not p.wingmate then body=body.."\n\nInvite a friend who's new to Star/Run. When they finish a run, you both get Wingmate paint." end
                if c.inviteNote then body=c.inviteNote.."\n"..body end
            end
            if q.joined then table.insert(options,opt("LEAVE CONVOY",function() send("coopLeave") end)) end
        end
    elseif kind=="convoyOffer" then
        title="FLY WITH FRIENDS"
        body="You beat World 1! Bring up to 3 friends on your next run. Everyone flies their own ship in a Convoy."
        options={opt("OPEN CONVOY",function() open("coop") end),opt("NOT NOW",function() client:close() end)}
    elseif kind=="wingmate" then
        title="WINGMATE PAINT UNLOCKED"
        body="You and a friend both earned this with an invite. It fits every ship."
        options={opt("SEE THE PAINT",function() c.look.styles="style:wingmate";open("styles") end),opt("CLOSE",function() client:close() end)}
    elseif kind=="observatory" then
        title="OBSERVATION DECK";body="Good spot to watch other players launch."
        options={opt("LEADERBOARDS",function() open("boards") end),opt("STRANGE SIGNAL",function() open("secret") end),opt("STATION MAP",function() open("map") end)}
    end
    if title then client:content(title,body,options);client:showStreak(cells) end
end
-- Seven days at a time: done, today, and what is still ahead.
function Panels.streak(d)
    local today=d.paid and d.streak or (d.streak or 0)+1
    local first=math.floor((today-1)/7)*7
    local cells={}
    for i=1,7 do
        local day=first+i
        cells[i]={day=day,cores=Career.streakCores(day),done=day<today or (day==today and d.paid),now=day==today and not d.paid}
    end
    return cells
end
return Panels
