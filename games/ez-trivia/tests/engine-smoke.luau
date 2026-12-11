-- Read-only test of the actual published place's Luau modules in an isolated engine task.
-- Does not execute Main.server, touch DataStores, make purchases or save the place.
local RS=game:GetService("ReplicatedStorage")
local Server=game:GetService("ServerScriptService"):WaitForChild("GameServer")
local R=require(RS.Shared.Rules)
local Modes=require(RS.Shared.Modes)
local L=require(RS.Shared.LobbyLayout)
local Stage=require(Server.Stage)
local Effects=require(Server.AnswerEffects)
local Pass=require(RS.Shared.PassConfig)
assert(game.PlaceId==104059448588974 and game.GameId==10780773350,"wrong place")
assert(Pass.id==2110738456,"unexpected pass id")
local stage=Stage.new()
assert(stage.lobby.model.Name=="Showtime Studio Lobby")
assert(stage.lobby.liveTitle and stage.lobby.liveBody and stage.lobby.liveClock and stage.lobby.liveScores)
local n=0
for _,obj in ipairs(stage.lobby.model:GetDescendants()) do
    if obj:IsA("BasePart") then
        n+=1
        assert(obj.Anchored and not obj.CanTouch,"unexpected moving/touching lobby geometry")
    end
end
assert(n>150,"lobby geometry missing")
for _,folder in ipairs({stage.model:FindFirstChild("Broadcast set dressing"),stage.lobby.model:FindFirstChild("Studio finish details")}) do
    assert(folder and #folder:GetChildren()>=20,"set dressing missing")
    for _,obj in ipairs(folder:GetDescendants()) do
        if obj:IsA("BasePart") then assert(obj.Anchored and not obj.CanCollide and not obj.CanTouch and not obj.CanQuery,"decor obstructs play") end
    end
end
print("EZ_BROADCAST_POLISH_PASS")
-- Verify actual built geometry, not merely the constants in the layout.
do
    local lobby=stage.lobby.model
    local main=assert(lobby:FindFirstChild("Live show cinema"))
    local arch=assert(lobby:FindFirstChild("Marquee crown"))
    local function angles(part,eye,axis)
        local min,max=math.huge,-math.huge
        for _,x in ipairs({-.5,.5}) do for _,y in ipairs({-.5,.5}) do for _,z in ipairs({-.5,.5}) do
            local v=part.CFrame:PointToWorldSpace(Vector3.new(x*part.Size.X,y*part.Size.Y,z*part.Size.Z))-eye
            local angle=math.atan2(v.Y,math.max(.01,v:Dot(axis)))
            min=math.min(min,angle);max=math.max(max,angle)
        end end end
        return min,max
    end
    assert(main.Position.Y>=20 and math.abs(main.Position.X)<.01 and main.CFrame.LookVector.Z>.95 and main.CFrame.LookVector.Y<0)
    assert(not main.CanCollide and main:FindFirstChildOfClass("SurfaceGui"))
    for _,z in ipairs({114,126,133,140}) do for _,y in ipairs({3.5,6,9}) do
        local eye=Vector3.new(0,y,z)
        local low=angles(main,eye,-Vector3.zAxis)
        local _,top=angles(arch,eye,-Vector3.zAxis)
        assert(low>top,"entrance header obscures main vote screen")
    end end
    local frontNames={practice="Arcade quiz screen",daily="Daily challenge clock",club="Club mission board"}
    for _,s in ipairs(L.Stations) do
        local rear=assert(lobby:FindFirstChild(s.name.." marquee"))
        assert(rear:GetAttribute("StationId")==s.id and rear.Position.Y>=10.5 and rear.CFrame.LookVector.Y<0 and not rear.CanCollide)
        assert(rear:FindFirstChildOfClass("SurfaceGui") and lobby:FindFirstChild(s.name.." counter label") and lobby:FindFirstChild(s.name.." approach marker"))
        if frontNames[s.id] then
            local front=assert(lobby:FindFirstChild(frontNames[s.id]))
            local side=s.x>0 and 1 or -1
            for _,distance in ipairs({7,12,20}) do for _,y in ipairs({3.5,6,9}) do
                local eye=Vector3.new(s.x-side*distance,y,s.z)
                local axis=Vector3.new(side,0,0)
                local low=angles(rear,eye,axis)
                local _,top=angles(front,eye,axis)
                assert(low>top,s.id.." front display blocks rear marquee")
            end end
        end
    end
    local Season=require(RS.Shared.Season)
    local wrongWhileOtherRight=0;local rng=Random.new(8801)
    for _=1,1000 do
        local choices=Season.botChoices({-1,-2,-3},"medium",2,rng)
        if choices[-3]~=2 and (choices[-1]==2 or choices[-2]==2) then wrongWhileOtherRight+=1 end
    end
    assert(wrongWhileOtherRight>100)
end
print("EZ_LOBBY_SIGHTLINES_PASS")
print("EZ_BOT_INDEPENDENCE_PASS")
assert(stage.lobby.model:FindFirstChild("backstage foundation") and stage.lobby.model:FindFirstChild("vault foundation"))
local spawn=stage.model:FindFirstChild("Studio arrival")
assert(spawn and spawn:IsA("SpawnLocation") and L.contains(spawn.Position.X,spawn.Position.Z))
for i,zone in ipairs(R.Zones) do
    local pad=stage.pads[i]
    assert(R.zone(zone[1],4,zone[2])==i and pad.CanCollide)
    assert((pad.Position-Vector3.new(zone[1],.57,zone[2])).Magnitude<.001 and pad.Size==Vector3.new(24,.16,24),"answer footprint changed")
    assert(pad.CFrame.LookVector:Dot(Vector3.xAxis)>.9999 and pad.CFrame.RightVector:Dot(Vector3.zAxis)>.9999 and pad.CFrame.UpVector:Dot(Vector3.yAxis)>.9999,"answer canvas orientation incorrect")
    local surface=pad:FindFirstChildOfClass("SurfaceGui")
    assert(surface and surface.Face==Enum.NormalId.Top,"answers no longer flat on platform")
end
local q={id="smoke",tier="easy",category="Test",prompt="Two plus two?",answers={"One","Two","Three","Four"},correct=4,explanation="Four."}
stage:phase("question",q,1,"rapid")
for i,answer in ipairs(q.answers) do
    assert(stage.captions[i].Text==R.answerLabel(i).."  /  "..answer,"floor answer mapping changed")
end
print("EZ_ANSWER_ORIENTATION_PASS",#stage.pads)
stage:showLobby({mode="rapid",phase="question",question=R.public(q,false),standings={}})
assert(stage.lobby.liveBody.Text:find("Two plus two?",1,true))
assert(not stage.lobby.liveBody.Text:find("ANSWER:",1,true))
stage:phase("reveal",q,1,"survival")
stage:distribution({1,0,1,2},0,4)
stage:showLobby({mode="survival",phase="reveal",question=R.public(q,true),standings={{name="Sample",active=true,lives=2,points=100}}})
assert(stage.lobby.liveBody.Text:find("ANSWER: Four",1,true))
Effects.reveal(stage.model,{1,0,1,2},4)
local effects=stage.model:FindFirstChild("Answer reaction effects")
assert(effects and #effects:GetChildren()>0)
for _,obj in ipairs(effects:GetDescendants()) do if obj:IsA("BasePart") then assert(not obj.CanCollide and not obj.CanTouch and obj.Anchored) end end
Effects.clear()
local lives=Modes.initLives({1,2})
for _=1,3 do Modes.lose(lives,1,1,4) end
assert(lives[1]==0 and lives[2]==3)
local catalog={}
for _,module in ipairs(Server.Questions:GetChildren()) do if module:IsA("ModuleScript") then table.insert(catalog,require(module)) end end
for _,group in ipairs(require(Server.VisualPuzzles).groups) do table.insert(catalog,group) end
assert(#catalog==23 and #assert(Modes.rapidQuestions(catalog,Random.new(1734)))==5)
local names={};local questionCount=0
for _,group in ipairs(catalog) do names[group.name]=#group.questions;questionCount+=#group.questions end
assert(questionCount==5033 and names.Roblox==24 and names["Gaming Culture"]==24 and names["Internet Culture"]==24,"new categories missing")
print("EZ_EXPANDED_CATALOG_PASS",questionCount)
local Shop=require(RS.Shared.ShopConfig)
local Career=require(RS.Shared.Career)
local Credits=require(RS.Shared.PartyCredits)
assert(#Shop.Passes==4)
for _,item in ipairs(Shop.Passes) do assert(item.id>0) end
for _,spec in pairs(Career.CosmeticFields) do
    for _,item in ipairs(spec.list) do if item.pass then
        assert(not Career.allowed(spec.list,item.id,100,true,{}))
        assert(Career.allowed(spec.list,item.id,1,false,{},{[item.pass]=true}))
    end end
end
local credit=Credits.grant(nil,"engine-fixture");credit=Credits.grant(credit,"engine-fixture");assert(credit.balance==1)
credit=Credits.redeem(credit,"engine-redeem");credit=Credits.redeem(credit,"engine-redeem");assert(credit.balance==0)
assert(require(Server.Premium) and require(Server.TriviaBadges) and require(Server.PartyCredits))
assert(Shop.Product.id==3740193818 and Shop.Product.price==19 and Shop.Product.name=="Confetti Celebration","unexpected confetti product")
print("EZ_CONFETTI_ENGINE_PASS")
local expectedBadges={first=2850717790431586,perfect=2728831870847209,team=3182158351785542,stars=3343281350532911,arcade=2086476594038696}
local seenBadges={}
for key,id in pairs(expectedBadges) do
    assert(Shop.Badges[key]==id and not seenBadges[id],"unexpected native badge ID: "..key)
    seenBadges[id]=true
end
for key in pairs(Shop.Badges) do assert(expectedBadges[key],"unverified badge key") end
print("EZ_NATIVE_BADGES_ENGINE_PASS")
local Pets=require(Server.PetPresentation)
local fixture=Instance.new("Folder");fixture.Parent=workspace
local torso=Instance.new("Part");torso.Name="Pet test torso";torso.Anchored=true;torso.Size=Vector3.new(2,2,1);torso.Parent=fixture
local seenPets={}
for _,id in ipairs({"pixelPup","orbitBot","quizBot","starPet"}) do
    local pet=assert(Pets.build(fixture,torso,id,false))
    assert(pet.folder:GetAttribute("PetKind")==id and pet.joint.Part0==torso and pet.joint.Part1 and not seenPets[pet.folder.Name])
    seenPets[pet.folder.Name]=true
    local count=0;for _,obj in ipairs(pet.folder:GetDescendants()) do if obj:IsA("BasePart") then count+=1;assert(not obj.CanCollide and not obj.CanTouch and not obj.CanQuery and obj.Massless) end end
    assert(count>=7 and #pet.eyes==2)
    Pets.react(pet,"correct");Pets.react(pet,"miss")
end
fixture:Destroy()
print("EZ_ANIMATED_PETS_ENGINE_PASS")
print("EZ_SHOP_ENGINE_PASS")
-- Use real Roblox text metrics on the longest retained prompts and answer choices.
do
    local TextService=game:GetService("TextService")
    local Mobile=require(RS.Shared.MobileArenaLayout)
    local Fit=require(RS.Shared.ArenaFraming)
    local candidates={}
    for _,group in ipairs(catalog) do
        local prompt,answer=nil,nil
        local maxPrompt,maxAnswer=0,0
        for _,entry in ipairs(group.questions) do
            if #entry[3]>maxPrompt then prompt=entry;maxPrompt=#entry[3] end
            for _,a in ipairs(entry[4]) do if #a>maxAnswer then answer=entry;maxAnswer=#a end end
        end
        if prompt then table.insert(candidates,prompt) end
        if answer and answer~=prompt then table.insert(candidates,answer) end
    end
    for _,v in ipairs({{320,510},{390,780},{844,350}}) do
        for _,entry in ipairs(candidates) do
            local function measure(key,width,size)
                local content=key=="question" or key=="summaryQuestion"
                local value=content and entry[3] or key=="info" and entry[6] or entry[4][tonumber(string.match(key,"%d+")) or 1]
                local font=content and Enum.Font.GothamBlack or key=="info" and Enum.Font.GothamMedium or Enum.Font.GothamBold
                return math.ceil(TextService:GetTextSize(value,size,font,Vector2.new(math.max(20,width),10000)).Y)+3
            end
            local g=Mobile.compute(v[1],v[2],"question","compact",entry[7]~=nil,measure)
            for i=1,4 do local r=g.rects["answer"..i];assert(r.h-12>=measure("answer"..i,r.w-38,g.answerSize) and r.y+r.h<=g.canvas) end
            assert(g.rects.question.h>=measure("question",g.rects.question.w-4,g.questionSize))
            assert(g.overflow or g.canvas<=g.rects.scroll.h)
        end
        local g=Mobile.compute(v[1],v[2],"question","compact",false,function() return 24 end)
        local f=v[2]/(2*math.tan(math.rad(32)))
        local r=g.region
        local xmin,xmax=(r.left-v[1]/2)/f,(r.right-v[1]/2)/f
        local ymin,ymax=(v[2]/2-r.bottom)/f,(v[2]/2-r.top)/f
        local d,sx,sy=Fit.fit(xmin,xmax,ymin,ymax)
        for _,x in ipairs({-31,31}) do for _,z in ipairs({-31,31}) do
            local px,py=Fit.project(x,7,z,d,sx,sy)
            assert(px>=xmin-1e-5 and px<=xmax+1e-5 and py>=ymin-1e-5 and py<=ymax+1e-5)
        end end
    end
    local Queue=require(RS.Shared.LobbyLayout)
    local auto,once,skip=Queue.enrollment(false,false,false,"queue",true)
    assert(not auto and once and not skip and Queue.queued(auto,once,skip))
    once,skip=Queue.advance(once,skip,true);assert(not Queue.queued(auto,once,skip))
    auto,once,skip=Queue.enrollment(true,false,false,"queue",false)
    assert(auto and skip and not Queue.queued(auto,once,skip))
end
print("EZ_MOBILE_READABLE_ARENA_PASS")
print("EZ_QUEUE_INDEPENDENCE_PASS")
-- Full match rule checks use the release-pinned test function prepended by
-- verify-publication.sh and the real published modules and question bank.
local counts,cues
if type(MatchChecks)=="function" then
    counts,cues=MatchChecks(R,Modes,require(RS.Shared.TeamRules),require(RS.Shared.Season),Shop,Credits,require(RS.Shared.RoomRules),require(RS.Shared.AudioPlan),require(RS.Shared.TriviaAudioAssets),catalog,function(seed) return Random.new(seed) end)
    assert(counts.classic==24 and counts.team==24 and counts.survival==24 and counts.rapid==24 and cues>=15)
    print("EZ_COMPLETE_MATCH_RULES_PASS",counts.classic,counts.team,counts.survival,counts.rapid,cues)
end
-- Geometry and object counts are a server-side proxy, never an FPS benchmark.
local geometry={}
for _,key in ipairs({"studio","space","island","castle"}) do
    stage:theme(key)
    local total,parts,lights=0,0,0
    for _,obj in ipairs(stage.model:GetDescendants()) do
        total+=1
        if obj:IsA("BasePart") then parts+=1 end
        if obj:IsA("Light") then lights+=1 end
    end
    geometry[key]={instances=total,parts=parts,lights=lights}
    assert(parts<1200 and total<6500 and lights<90,"unexpected theme scene growth")
end
-- Actual published stage: labels agree with authoritative winners, effects
-- remain noncolliding, the winner burst is absent for a draw, and cleanup
-- removes the complete ceremony before another match.
do
    local Show=require(RS.Shared.ShowFlow)
    local Season=require(RS.Shared.Season)
    local rows={{id=101,name="A Winner",active=true,points=1250,attempts=10},{id=102,name="B Winner",active=true,points=1250,attempts=10},{id=103,name="Finalist",active=true,points=900,attempts=10}}
    local winners={101,102}
    local ranked=Season.podium(rows,winners,"classic",10)
    stage:phase("results",nil,10,"classic");stage:standings(rows,winners,"classic",10)
    assert(stage.podiumRankLabels[1].Text=="CO-WINNER" and stage.podiumRankLabels[2].Text=="CO-WINNER" and stage.podiumRankLabels[3].Text=="FINALIST")
    for i,slot in ipairs(Show.PodiumSlots) do
        local part=assert(stage.model:FindFirstChild("Podium "..i))
        assert(math.abs(part.Position.X-slot.x)<.01 and math.abs(part.Size.Y-slot.height)<.01)
        assert(stage.podiums[i].Text==ranked[i].name)
        assert(stage.podiums[i].Parent.Adornee.Position.Y>=7.5)
    end
    stage:ceremony(true,0,"crownPodium",ranked,winners,"classic")
    local folder=assert(stage.celebration)
    local emitters,lights=0,0
    for _,obj in ipairs(folder:GetDescendants()) do
        if obj:IsA("BasePart") then assert(not obj.CanCollide and not obj.CanTouch and not obj.CanQuery)
        elseif obj:IsA("ParticleEmitter") then assert(obj.Rate==0);emitters+=1
        elseif obj:IsA("PointLight") then lights+=1 end
    end
    assert(emitters==2 and lights==5)
    stage:phase("lobby",nil,0,"classic")
    assert(not folder.Parent and not stage.celebration)
    stage:phase("results",nil,10,"team");stage:standings(rows,{},"team",10)
    stage:ceremony(false,0,nil,Season.podium(rows,{},"team",10),{},"team")
    assert(stage.podiumRankLabels[1].Text=="TOP SCORER" and not stage.celebration:FindFirstChildWhichIsA("ParticleEmitter",true))
    stage:phase("lobby",nil,0,"classic");assert(not stage.celebration)
    assert(Show.tutorial(false,nil) and not Show.tutorial(true,nil) and Show.tutorial(true,true))
    assert(Show.choice(2,R.Letters,1):find("B SELECTED",1,true))
    assert(Show.reveal(2,1,0,R.Letters,"classic",nil,false)=="B LOCKED • ANSWER: A")
    for _,v in ipairs({{320,480},{390,780},{570,240},{844,350},{1920,1080}}) do
        local g=Show.resultLayout(v[1],v[2]);local r=g.region
        local focal=v[2]/(2*math.tan(math.rad(27)))
        local xmin,xmax=(r.left-v[1]/2)/focal,(r.right-v[1]/2)/focal
        local ymin,ymax=(v[2]/2-r.bottom)/focal,(v[2]/2-r.top)/focal
        local d,sx,sy=Show.fitPodium(xmin,xmax,ymin,ymax)
        for _,x in ipairs({-9.5,9.5}) do for _,y in ipairs({-4,5}) do for _,z in ipairs({-3.5,3.5}) do
            local px,py=Show.projectPodium(x,y,z,d,sx,sy)
            assert(px>=xmin-1e-5 and px<=xmax+1e-5 and py>=ymin-1e-5 and py<=ymax+1e-5)
        end end end
    end
end
print("EZ_FIRST_SHOW_GUIDE_PASS")
print("EZ_WINNER_CEREMONY_ENGINE_PASS")
stage:stopPulse();stage.model:Destroy()
print("EZ_ENGINE_SMOKE_PASS",n,game.PlaceVersion)
return "EZ_ENGINE_SMOKE_PASS",n,game.PlaceVersion,"EZ_SHOP_ENGINE_PASS","EZ_CONFETTI_ENGINE_PASS","EZ_NATIVE_BADGES_ENGINE_PASS","EZ_EXPANDED_CATALOG_PASS","EZ_ANIMATED_PETS_ENGINE_PASS","EZ_BROADCAST_POLISH_PASS","EZ_MOBILE_READABLE_ARENA_PASS","EZ_QUEUE_INDEPENDENCE_PASS","EZ_LOBBY_SIGHTLINES_PASS","EZ_BOT_INDEPENDENCE_PASS","EZ_GEOMETRY_BUDGET_PASS",geometry,"EZ_FIRST_SHOW_GUIDE_PASS","EZ_WINNER_CEREMONY_ENGINE_PASS",counts and "EZ_COMPLETE_MATCH_RULES_PASS" or "EZ_MATCH_CHECKS_NOT_REQUESTED",counts or {},cues and "EZ_AUDIO_PLAN_PASS" or "EZ_AUDIO_CHECKS_NOT_REQUESTED",cues or 0
