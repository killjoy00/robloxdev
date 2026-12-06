-- LOCAL QA BUILD ONLY. This file is excluded from default.project.json.
-- It deliberately does not require Main, persistence, premium, badge, analytics,
-- or teleport modules. No DataStore, MemoryStore, purchase, award or network writes.
local Run=game:GetService("RunService")
assert(Run:IsStudio() and game.PlaceId==0 and game.GameId==0,"Open the unpublished local QA file in Studio; never publish it")
local RS=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local R=require(RS.Shared.Rules)
local Modes=require(RS.Shared.Modes)
local Season=require(RS.Shared.Season)
local Show=require(RS.Shared.ShowFlow)
local Layout=require(RS.Shared.LobbyLayout)
local Shop=require(RS.Shared.ShopConfig)
local stage=require(script.Parent.Stage).new()
local host=require(script.Parent.Host).new(stage.model)
local Bots=require(script.Parent.Bots)
local Effects=require(script.Parent.AnswerEffects)
local visual=require(script.Parent.VisualPuzzles)
local flags=require(script.Parent.FlagPixels)
local groups={}
for _,m in ipairs(script.Parent.Questions:GetChildren()) do if m:IsA("ModuleScript") then table.insert(groups,require(m)) end end
for _,g in ipairs(visual.groups) do table.insert(groups,g) end
table.sort(groups,function(a,b) return a.name<b.name end)
local bank={}
local long,flag,diagram
local maxLength=-1
for _,g in ipairs(groups) do
    for _,row in ipairs(g.questions) do
        local q={id=row[1],tier=row[2],category=g.name,prompt=row[3],answers=row[4],correct=row[5],explanation=row[6],visualKey=row[7]}
        if row[7] then q.visual=flags[row[7]] or visual.visuals[row[7]]
            if flags[row[7]] then flag=flag or q else diagram=diagram or q end
        else
            local size=#q.prompt
            for _,a in ipairs(q.answers) do size+=#a end
            if size>maxLength then maxLength=size;long=q end
        end
        table.insert(bank,q)
    end
end
assert(long and flag and diagram)
RS:SetAttribute("EZTriviaLocalQA",true)
local snapshot=Instance.new("StringValue");snapshot.Name="EZTriviaState";snapshot.Value="{}";snapshot.Parent=RS
local function remote(name) local e=Instance.new("RemoteEvent");e.Name=name;e.Parent=RS;return e end
local action=remote("EZTriviaAction")
local daily=remote("EZTriviaDaily")
local lobby=remote("EZTriviaLobby")
local rooms=remote("EZTriviaRooms")
local qa=remote("EZTriviaQA")
local fixtureNames={"First welcome","First intro","First question","First correct","First missed","First no pick","Shared victory","No winner","Team draw","Survival results","Lobby","Vote","Classic intro","Long question","Flag question","Diagram question","Correct reveal","Wrong reveal","Classic results","Team question","Team results","Survival question","Eliminated","Rapid question","Rapid results","Daily home","Daily question","Daily reveal","Daily finished","Practice question","Lightning question","Flag Quest","Arcade complete","Career","Club","Gallery","Friends","Private practice"}
local allowed={};for _,name in ipairs(fixtureNames) do allowed[name]=true end
local serial=0
local current="Lobby"
local function setup(p)
    p:SetAttribute("TriviaInLobby",true);p:SetAttribute("TriviaQueued",true);p:SetAttribute("TriviaAutoJoin",false)
    p:SetAttribute("TriviaXP",4800);p:SetAttribute("TriviaLevel",7);p:SetAttribute("TriviaSave","Local QA • no saves")
    p:SetAttribute("TriviaWins",4);p:SetAttribute("TriviaBotWins",9);p:SetAttribute("TriviaBest",1850)
    p:SetAttribute("TriviaTrophies","first,streak");p:SetAttribute("TriviaClub","{}");p:SetAttribute("TriviaPassId",2110738456)
    p:SetAttribute("TriviaPartyCredits",1);p:SetAttribute("TriviaTutorialSeen",true)
    p:SetAttribute("TriviaBuzzer","classic")
    for _,item in ipairs(Shop.Passes) do p:SetAttribute(Shop.attribute(item.key),false) end
end
Players.PlayerAdded:Connect(setup);for _,p in ipairs(Players:GetPlayers()) do setup(p) end
local function move(p,inside,i)
    p:SetAttribute("TriviaInLobby",inside)
    local char=p.Character
    if char then
        local x,z=Layout.spawn(i)
        local pos=inside and Vector3.new(x,3.5,z) or Vector3.new((i-1)*3,4,0)
        char:PivotTo(CFrame.lookAt(pos,pos+Vector3.new(0,0,-1)))
    end
end
local function sendHome(p)
    daily:FireClient(p,{phase="home",date="2026-12-06 • LOCAL FIXTURE",used=false,week=920,season=1740})
end
local function sendRoom(p,private)
    local list={}
    for _,other in ipairs(Players:GetPlayers()) do if other~=p then table.insert(list,{id=other.UserId,name=other.DisplayName}) end end
    if #list==0 then list={{id=-100,name="QA Friend (fixture)"}} end
    rooms:FireClient(p,{kind="room",private=private==true,players=list,accepted={},settings={event=1,pace="normal",bots=true}})
end
local function show(name)
    current=name;serial+=1
    local first=name:sub(1,6)=="First "
    local finale=name=="Shared victory" or name=="No winner" or name=="Team draw" or name=="Survival results"
    local isArena=finale or (first and name~="First welcome") or string.find(name,"question",1,true)~=nil and not (name=="Daily question" or name=="Practice question" or name=="Lightning question") or string.find(name,"results",1,true)~=nil or name=="Classic intro" or name=="Correct reveal" or name=="Wrong reveal" or name=="Eliminated" or name=="Private practice"
    local mode=string.find(name,"Team",1,true) and "team" or (string.find(name,"Survival",1,true) or name=="Eliminated") and "survival" or string.find(name,"Rapid",1,true) and "rapid" or "classic"
    local phase=(name=="Vote" or name=="First welcome") and "lobby" or isArena and ((name=="Classic intro" or name=="First intro") and "intro" or (finale or string.find(name,"results",1,true)) and "results" or (name=="Correct reveal" or name=="Wrong reveal" or name=="Eliminated" or name=="First correct" or name=="First missed" or name=="First no pick") and "reveal" or "question") or "waiting"
    local q=name=="Flag question" and flag or name=="Diagram question" and diagram or long
    local index=first and 1 or phase=="results" and Modes.rounds(mode) or mode=="rapid" and 3 or 6
    local data={phase=phase,mode=mode,deadline=workspace:GetServerTimeNow()+120,number=isArena and index or 0,total=Modes.rounds(mode),played=index,standings={},winners={},matchId="local-qa-"..serial,event=Season.Events[1].name,theme="studio",private=name=="Private practice",spec=Modes.spec(mode,index,R.roundSpec(index))}
    if phase=="lobby" then data.voteOptions={{id=1,name=Season.Events[1].name},{id=3,name=Season.Events[3].name},{id=4,name=Season.Events[4].name}};data.modeOptions={};for _,id in ipairs(Modes.Order) do table.insert(data.modeOptions,{id=id,name=Modes.Names[id]}) end end
    if isArena and phase~="results" then data.question=phase=="intro" and {tier=q.tier,category=q.category} or R.public(q,phase=="reveal") end
    if phase=="reveal" then data.results={};data.distribution={1,1,0,2};data.skipped=0 end
    for i,p in ipairs(Players:GetPlayers()) do
        p:SetAttribute("TriviaTutorialSeen",not first)
        move(p,not isArena,i)
        local row={id=p.UserId,name=p.DisplayName,points=phase=="results" and 1480 or 625,correct=phase=="results" and 8 or 4,streak=3,attempts=phase=="results" and index or index-1,active=isArena,competing=isArena and (phase=="question" or phase=="intro" or phase=="reveal"),team=i%2+1,lives=name=="Eliminated" and 0 or 2,eliminated=name=="Eliminated"}
        table.insert(data.standings,row)
        if phase=="results" and name~="No winner" and name~="Team draw" then table.insert(data.winners,p.UserId) end
        if phase=="reveal" then local right=name=="Correct reveal" or name=="First correct";data.results[tostring(p.UserId)]={selection=right and q.correct or name=="First no pick" and 0 or q.correct%4+1,earned=right and 150 or 0} end
        -- Close prior mock activity before sending a different fixture.
        daily:FireClient(p,{phase="finished",score=0,correct=0,saved=false,message="LOCAL QA — no save"})
        lobby:FireClient(p,{phase="closed"})
        qa:FireClient(p,"closeDialogs",serial)
    end
    if isArena then
        if mode~="team" then
            Bots.spawn()
            for _,b in ipairs(Season.Bots) do table.insert(data.standings,{id=b.id-1000,name=b.name.." (AI)",points=450-b.id*25,correct=3,streak=1,attempts=phase=="results" and index or index-1,active=true,competing=phase=="question",bot=true,lives=2}) end
            if phase=="reveal" then local picks={[ -1 ]=q.correct,[-2]=q.correct%4+1,[-3]=q.correct};Bots.reveal(picks,q.correct) end
            if name=="Shared victory" then table.insert(data.winners,Season.Bots[1].id-1000);for _,r in ipairs(data.standings) do if r.id==Season.Bots[1].id-1000 then r.points=1480 end end end
        else Bots.clear();data.team={{average=625,size=2,points=1250,finishers=2},{average=490,size=1,points=490,finishers=1}};data.teamWinner=name=="Team draw" and 0 or 1;data.teamResult=name=="Team draw" and "draw" or "win" end
    else Bots.clear() end
    stage:phase(phase,isArena and q or nil,isArena and index or 0,mode)
    if phase=="reveal" then stage:distribution(data.distribution,0,q.correct) end
    stage:standings(data.standings,phase=="results" and data.winners or nil,mode,index)
    if data.team then stage:teamScore(data.team,phase,data.teamWinner,data.teamResult,nil) end
    if phase=="results" then
        local ranked=Season.podium(data.standings,data.winners,mode,index)
        for i=1,math.min(3,#ranked) do
            local row,slot=ranked[i],Show.PodiumSlots[i]
            if row.bot then Bots.podium(row.id+1000,Vector3.new(slot.x,slot.height+2.65,33),table.find(data.winners,row.id)~=nil)
            else local p=Players:GetPlayerByUserId(row.id);if p and p.Character then p.Character:PivotTo(CFrame.lookAt(Vector3.new(slot.x,slot.height+3.2,33),Vector3.new(slot.x,slot.height+3.2,25))) end end
        end
        stage:ceremony(#data.winners>0,data.teamWinner,nil,ranked,data.winners,mode)
    end
    stage:showLobby(data);stage:clock(120)
    snapshot.Value=Http:JSONEncode(data)
    -- Let the client process the explicit dialog reset before opening a new
    -- fixture. A rapid newer selection supersedes this delivery.
    local token=serial;task.wait(.20);if token~=serial then return end
    for _,p in ipairs(Players:GetPlayers()) do
        if name=="Daily home" then sendHome(p)
        elseif name=="Daily question" then daily:FireClient(p,{phase="question",question=R.public(long,false),index=4,score=450,deadline=data.deadline,token="qa",spec=R.roundSpec(4)})
        elseif name=="Daily reveal" then daily:FireClient(p,{phase="reveal",question=R.public(long,true),index=4,score=550,selected=long.correct,earned=100,deadline=data.deadline})
        elseif name=="Daily finished" then daily:FireClient(p,{phase="finished",score=1480,correct=8,saved=false,message="LOCAL QA — no result saved"})
        elseif name=="Practice question" or name=="Lightning question" or name=="Flag Quest" then
            local question=name=="Flag Quest" and flag or long
            lobby:FireClient(p,{phase="question",question=R.public(question,false),index=1,total=name=="Lightning question" and 5 or 3,game=name=="Flag Quest" and "flags" or name=="Lightning question" and "lightning" or "practice",token="qa",deadline=data.deadline})
        elseif name=="Arcade complete" then lobby:FireClient(p,{phase="complete",correct=3,total=3,perfect=true,game="practice"})
        elseif name=="Career" then lobby:FireClient(p,{phase="station",station="career"})
        elseif name=="Club" then lobby:FireClient(p,{phase="station",station="club"})
        elseif name=="Gallery" then lobby:FireClient(p,{phase="prizes"})
        elseif name=="Friends" then lobby:FireClient(p,{phase="station",station="friends"});sendRoom(p,false) end
        qa:FireClient(p,"fixture",name,serial)
    end
end
qa.OnServerEvent:Connect(function(p,name) if allowed[name] then show(name) end end)
action.OnServerEvent:Connect(function(p,kind,a,b)
    if kind=="vote" then p:SetAttribute("TriviaVoteMatch",a);p:SetAttribute("TriviaVote",b)
    elseif kind=="modeVote" then p:SetAttribute("TriviaModeVoteMatch",a);p:SetAttribute("TriviaModeVote",b)
    elseif kind=="cosmetic" then local spec=require(RS.Shared.Career).CosmeticFields[a];if spec then p:SetAttribute(spec.attribute,b) end
    elseif kind=="partyRedeem" then p:SetAttribute("TriviaPartyCredits",0) end
end)
lobby.OnServerEvent:Connect(function(p,kind,value)
    if kind=="queue" then p:SetAttribute("TriviaQueued",value==true)
    elseif kind=="autoJoin" then p:SetAttribute("TriviaAutoJoin",value==true)
    elseif kind=="open" then show("Practice question")
    elseif kind=="answer" then show("Arcade complete") end
end)
daily.OnServerEvent:Connect(function(p,kind)
    if kind=="open" then sendHome(p)
    elseif kind=="start" then show("Daily question")
    elseif kind=="answer" then show("Daily reveal")
    elseif kind=="board" then daily:FireClient(p,{phase="board",kind="day",available=true,rows={{name="QA Example",score=1480}}}) end
end)
rooms.OnServerEvent:Connect(function(p,kind)
    if kind=="open" or kind=="configure" then sendRoom(p,false)
    elseif kind=="start" then show("Private practice")
    elseif kind=="leave" then show("Lobby") end
end)
task.wait(1);show(current)
