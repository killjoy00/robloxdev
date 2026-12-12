local R=require("../src/shared/Rules")
local categories={
    require("../src/server/Questions/Animals"),
    require("../src/server/Questions/ArtArchitecture"),
    require("../src/server/Questions/Basketball"),
    require("../src/server/Questions/BooksLiterature"),
    require("../src/server/Questions/FoodDrink"),
    require("../src/server/Questions/Football"),
    require("../src/server/Questions/Geography"),
    require("../src/server/Questions/History"),
    require("../src/server/Questions/InventionsTechnology"),
    require("../src/server/Questions/Movies"),
    require("../src/server/Questions/Music"),
    require("../src/server/Questions/MythologyLegends"),
    require("../src/server/Questions/Science"),
    require("../src/server/Questions/Soccer"),
    require("../src/server/Questions/TV"),
    require("../src/server/Questions/VideoGames"),
    require("../src/server/Questions/WordplayLanguage"),
    require("../src/server/Questions/WorldFlags"),
}
local removed=require("./removed-question-review")
local seen, count={},0
local excludedCount=0;for _ in pairs(removed.ids) do excludedCount+=1 end
assert(excludedCount==160 and removed.total==160)
for _,group in ipairs(categories) do
    local tiers={easy=0,medium=0,hard=0}
    for _,q in ipairs(group.questions) do
        assert(not seen[q[1]],"duplicate id")
        assert(not removed.ids[q[1]],"owner-excluded question still present: "..q[1])
        seen[q[1]]=true;count+=1;tiers[q[2]]+=1
        assert(#q[4]==4 and q[5]>=1 and q[5]<=4 and #q[3]>0 and #q[6]>0)
        local answers={}
        for _,a in ipairs(q[4]) do assert(#a>0 and not answers[a]);answers[a]=true end
    end
    if group.name=="World Flags" then assert(tiers.easy==51 and tiers.medium==91 and tiers.hard==99)
    else
        local expected=assert(removed.counts[group.name],"unreviewed original category "..group.name)
        assert(tiers.easy==expected.easy and tiers.medium==expected.medium and tiers.hard==expected.hard,group.name)
        assert(tiers.easy>=72 and tiers.medium>=72 and tiers.hard>=72,"insufficient difficulty pool")
    end
end
assert(#categories==18 and count==4841)
for id in pairs(removed.ids) do assert(not seen[id],id) end
local flags=require("../src/server/FlagPixels")
local flagCount=0
for _,q in ipairs(categories[#categories].questions) do
    local image=assert(flags[q[7]])
    assert(image.w<=96 and image.h<=64 and #image.rects>0 and #image.rects<=6144)
    local area=0
    for _,r in ipairs(image.rects) do
        assert(r[1]>=0 and r[2]>=0 and r[3]>0 and r[4]>0 and r[1]+r[3]<=image.w and r[2]+r[4]<=image.h)
        for k=5,7 do assert(r[k]>=0 and r[k]<=255) end
        area+=r[3]*r[4]
    end
    assert(area==image.w*image.h);flagCount+=1
end
assert(flagCount==241)
local puzzles=require("../src/server/VisualPuzzles")
local puzzleCount=0
for _,group in ipairs(puzzles.groups) do
    local tiers={easy=0,medium=0,hard=0}
    for _,q in ipairs(group.questions) do
        assert(not seen[q[1]]);seen[q[1]]=true;tiers[q[2]]+=1;puzzleCount+=1
        assert(#q[4]==4 and q[5]==1 and q[3]~="" and q[6]~="")
        local unique={};for _,a in ipairs(q[4]) do assert(not unique[a]);unique[a]=true end
        local img=assert(puzzles.visuals[q[7]])
        assert(img.w==96 and img.h==64 and #img.rects>0)
        local covered={}
        for _,r in ipairs(img.rects) do
            assert(r[1]>=0 and r[2]>=0 and r[3]>0 and r[4]>0 and r[1]+r[3]<=img.w and r[2]+r[4]<=img.h)
            for y=r[2],r[2]+r[4]-1 do for x=r[1],r[1]+r[3]-1 do local key=y*img.w+x+1;assert(not covered[key]);covered[key]=true end end
        end
        assert(#covered==img.w*img.h)
    end
    assert(tiers.easy==20 and tiers.medium==20 and tiers.hard==20)
    table.insert(categories,group)
end
assert(puzzleCount==120 and #categories==20)
print("120 original visual math and chart questions passed")
local legacyDailyCatalog=table.clone(categories)
local additions={
    require("../src/server/Questions/Roblox"),
    require("../src/server/Questions/GamingCulture"),
    require("../src/server/Questions/InternetCulture"),
}
local added=0
for _,group in ipairs(additions) do
    local tiers={easy=0,medium=0,hard=0}
    for _,q in ipairs(group.questions) do
        assert(not seen[q[1]] and #q[4]==4 and q[5]>=1 and q[5]<=4 and q[3]~="" and q[6]~="")
        seen[q[1]]=true;tiers[q[2]]+=1;added+=1
        local unique={};for _,answer in ipairs(q[4]) do assert(answer~="" and not unique[answer]);unique[answer]=true end
    end
    assert(tiers.easy==8 and tiers.medium==8 and tiers.hard==8)
    table.insert(categories,group)
end
assert(added==72 and #categories==23 and #legacyDailyCatalog==20 and count+puzzleCount+added==5033)
for id in pairs(removed.ids) do assert(not seen[id],id) end
print("72 additive Roblox, Gaming Culture and Internet Culture questions passed")
local rng={seed=17}
function rng:NextInteger(a,b)
    self.seed=(self.seed*48271)%2147483647
    return a+self.seed%(b-a+1)
end
for n=1,100 do
    local match=R.match(categories,rng)
    local used={}
    for i,q in ipairs(match) do
        assert(not used[q.category] and q.tier==R.Tiers[i])
        used[q.category]=true
        local source
        for _,cat in ipairs(categories) do
            if cat.name==q.category then
                for _,entry in ipairs(cat.questions) do if entry[1]==q.id then source=entry;break end end
            end
        end
        assert(source and q.answers[q.correct]==source[4][source[5]])
        if q.visualKey then q.visual=flags[q.visualKey] or puzzles.visuals[q.visualKey];local public=R.public(q,false);assert(public.id==nil and public.visual and public.visualKey==nil) end
        assert(R.public(q,false).correct==nil and R.public(q,false).explanation==nil)
        assert(R.public(q,true).correct==q.correct and R.public(q,true).explanation==source[6])
        assert(R.duration(q)>=14 and R.duration(q)<=22)
        assert(R.duration(q,i)>=12 and R.duration(q,i)<=22)
    end
    assert(used["World Flags"] and (used["Visual Math"] or used["Chart Reading"]))
end
for i,c in ipairs(R.Zones) do assert(R.zone(c[1],4,c[2])==i) end
assert(R.zone(0,4,0)==nil and R.zone(-15,20,-15)==nil and R.zone(15,3,30)==nil)
assert(R.zone(-29,4,-17)==1 and R.zone(-30,4,-17)==nil)
local s=R.newScore()
assert(R.grade(s,1,1)==100 and R.grade(s,1,1)==125 and R.grade(s,1,1)==150)
assert(R.grade(s,2,1)==0 and s.streak==0)
assert(R.grade(s,nil,1)==0 and s.attempts==5)
for i=6,10 do R.grade(s,1,1) end
assert(s.bestStreak==5 and s.correct==8)
local t=table.clone(s)
local w=R.winners({[1]=s});assert(#w==0)
w=R.winners({[1]=s,[2]=t});assert(#w==2 and w[1]==1 and w[2]==2)
t.attempts=9;w=R.winners({[1]=s,[2]=t});assert(#w==0)
assert(R.roundSpec(7).speed and R.roundSpec(8).speed and not R.roundSpec(6).speed)
assert(R.roundSpec(9).multiplier==2 and R.roundSpec(10).multiplier==3 and R.roundSpec(11).tiebreak)
local perfect=R.newScore()
for i=1,10 do R.grade(perfect,1,1,i) end
assert(perfect.points==2350 and perfect.correct==10 and perfect.streak==10)
local bonus=R.newScore()
assert(R.grade(bonus,2,2,9)==200 and R.grade(bonus,2,2,10)==375)
assert(R.grade(bonus,nil,2,10)==0)
local used={}
for _,q in ipairs(R.match(categories,rng)) do used[q.id]=true end
for i=1,3 do
    local q=R.extraQuestion(categories,used,rng)
    assert(q and q.tier=="hard" and used[q.id])
    assert(R.public(q,false).correct==nil)
end
local tied=R.resolveTie({1,2,3},{[1]=2,[2]=2,[3]=1},2);assert(#tied==2 and tied[1]==1 and tied[2]==2)
tied=R.resolveTie(tied,{[1]=1,[2]=3},2);assert(#tied==2)
tied=R.resolveTie(tied,{[1]=1,[2]=2},2);assert(#tied==1 and tied[1]==2)
assert(#R.resolveTie({}, {}, 2)==0)
local q={prompt="Short?",answers={"a","b","c","d"},explanation="Short."}
assert(R.duration(q,7)==12 and R.duration(q,1)==14)
assert(R.revealDuration(q)==R.RevealSeconds)
q.explanation=string.rep("x",500);assert(R.revealDuration(q)==6)
print("EZ Trivia: 4,841 retained source questions, tiers, shuffles, hidden answer, zones, score and eligibility passed")

-- Viewport geometry regression: no floating center overlays, no card overlap,
-- compact default leaves the play field open, and hide mode is a thin strip.
local L=require("../src/shared/ArenaLayout")
for _,v in ipairs({{1920,1080},{1280,720},{844,390},{640,360},{360,780},{390,844},{1024,768},{320,568}}) do
    local w,h=v[1],v[2]
    for _,phase in ipairs({"question","intro","reveal","results"}) do
        for _,mode in ipairs({"compact","expanded","collapsed"}) do
            local g=L.compute(w,h,phase,mode)
            assert(g.width<=w-12 and g.height<h)
            for _,r in pairs(g.rects) do
                assert(r.x>=0 and r.y>=0 and r.w>=0 and r.h>=0)
                assert(r.x+r.w<=g.width+.01)
            end
            if g.collapsed then
                assert(g.height<=48)
            else
                for _,key in ipairs({"eyebrow","chip","timer","toggle","expand","track","category","question","answer1","answer2","answer3","answer4","summaryQuestion","info","progress","status"}) do
                    local r=g.rects[key];assert(r.y+r.h<=g.height+.01,key.." out of bounds")
                end
                local a,b=g.rects.answer1,g.rects.answer2
                assert(a.x+a.w<b.x and a.y==b.y)
                for i=1,4 do
                    local card=g.rects["answer"..i]
                    assert(card.y>=g.rects.question.y+g.rects.question.h)
                    assert(card.y+card.h<=g.rects.status.y)
                    assert(card.h>=14)
                end
            end
            if phase=="question" and mode=="compact" then
                assert(g.height/h<=.28)
                assert(g.rects.question.h>=14)
            end
        end
    end
end
print("Arena HUD: desktop, tablet and phone layouts, focus strip and expanded question geometry passed")
do
    local Mobile=require("../src/shared/MobileArenaLayout")
    local Fit=require("../src/shared/ArenaFraming")
    local sizes={{320,500},{360,640},{390,780},{430,870},{640,300},{844,350},{1024,700},{280,400}}
    for _,v in ipairs(sizes) do
        local w,h=v[1],v[2]
        for _,phase in ipairs({"question","intro","reveal"}) do
            for _,mode in ipairs({"compact","expanded","collapsed"}) do
                for _,visual in ipairs({false,true}) do
                    for _,long in ipairs({false,true}) do
                        local function measure(key,width,size)
                            assert(width>0 and size>=14)
                            local n=long and (key=="question" and 310 or 190) or 18
                            return math.ceil(n*size*.56/width)*(size+3)
                        end
                        local g=Mobile.compute(w,h,phase,mode,visual,measure)
                        assert(g.height<h and g.width<=w-12)
                        assert(g.rects.scroll.h<=g.canvas and g.region.bottom>g.region.top)
                        assert(g.region.right>g.region.left and g.region.bottom<=h)
                        if not g.collapsed then
                            assert(g.questionSize>=15 and g.answerSize>=14)
                            local body=g.rects.scroll
                            assert(body.y+body.h<=g.rects.progress.y)
                            assert(g.overflow==(g.canvas>body.h))
                            if phase=="question" then
                                for i=1,4 do
                                    local a=g.rects["answer"..i]
                                    assert(a.x+a.w<=g.width and a.y+a.h<=g.canvas and a.h>=38)
                                    assert(a.h-12>=measure("answer"..i,a.w-38,g.answerSize))
                                    assert(a.y>=g.rects.question.y+g.rects.question.h)
                                end
                            end
                            assert(g.rects.question.h>=measure(phase=="question" and "question" or "summaryQuestion",g.rects.question.w-4,g.questionSize))
                        end
                        local focal=h/(2*math.tan(math.rad(32)))
                        local r=g.region
                        local xmin,xmax=(r.left-w/2)/focal,(r.right-w/2)/focal
                        local ymin,ymax=(h/2-r.bottom)/focal,(h/2-r.top)/focal
                        local d,sx,sy=Fit.fit(xmin,xmax,ymin,ymax)
                        for _,x in ipairs({-31,31}) do for _,z in ipairs({-31,31}) do for _,y in ipairs({0,7}) do
                            local px,py=Fit.project(x,y,z,d,sx,sy)
                            assert(px>=xmin-1e-5 and px<=xmax+1e-5 and py>=ymin-1e-5 and py<=ymax+1e-5,"answer platform outside unobstructed arena region")
                        end end end
                    end
                end
            end
        end
    end
    print("EZ_MOBILE_READABLE_ARENA_PASS")
end

do
    local Lobby=require("../src/shared/LobbyLayout")
    for _,v in ipairs({{280,240},{320,510},{360,640},{390,780},{430,870},{570,240},{640,300},{844,350},{480,300},{1024,700},{1920,1080}}) do
        local w,h=v[1],v[2]
        local dock=Lobby.quickGeometry(w,h,9,true,false)
        assert(dock.rowHeight-4>=44 and math.floor(dock.width/dock.cols)-4>=44)
        local g=Lobby.voteGeometry(w,h,dock.height)
        assert(g.width<=w-20 and g.height+g.bottom<=h and g.scroll.h>=44)
        assert(g.hideDock and g.bottom==8 or not g.hideDock and g.bottom>=dock.height+42)
        for name,r in pairs(g.rects) do
            local header=name=="title" or name=="close"
            local limit=header and g.scroll.y or g.canvas
            assert(r.x>=0 and r.y>=0 and r.w>0 and r.h>0 and r.x+r.w<=g.width and r.y+r.h<=limit,name.." outside ballot")
            if name=="close" or name:match("^theme") or name:match("^mode%d") then assert(r.w>=44 and r.h>=44,name.." touch target too small") end
            for other,s in pairs(g.rects) do
                local otherHeader=other=="title" or other=="close"
                if name~=other and header==otherHeader then
                    assert(r.x+r.w<=s.x or s.x+s.w<=r.x or r.y+r.h<=s.y or s.y+s.h<=r.y,name.." overlaps "..other)
                end
            end
        end
    end
    local sign=Lobby.Signage
    assert(sign.stationY-sign.stationHeight/2>8.8 and sign.showY-sign.showHeight/2>15.5)
    -- Angles from the central aisle: even the tallest front display (6.5
    -- studs) cannot cover the lower edge of the new rear marquee.
    for _,distance in ipairs({7,12,20,25}) do
        for _,eye in ipairs({3.5,6,9,12}) do
            local rear=math.atan2(sign.stationY-sign.stationHeight/2-.2-eye,distance+sign.stationDepth+.6)
            local front=math.atan2(6.5-eye,distance-.6)
            assert(rear>front,"front kiosk obstructs rear signage")
        end
    end
    print("EZ_LOBBY_BALLOT_LAYOUT_PASS")
end
local Season=require("../src/shared/Season")
local Career=require("../src/shared/Career")
function rng:NextNumber() return self:NextInteger(0,99999)/100000 end
local allNames={}
for _,cat in ipairs(categories) do allNames[cat.name]=true end
for _,event in ipairs(Season.Events) do
    for _,name in ipairs(event.categories or {}) do assert(allNames[name],"unknown spotlight category "..name) end
    for trial=1,10 do
        local match=R.match(categories,rng,event);local ids,visualCount,featured,flagsInMatch={},0,0,0
        for i,q in ipairs(match) do
            assert(not ids[q.id] and q.tier==R.Tiers[i]);ids[q.id]=true
            if q.visualKey then visualCount+=1 end
            if q.category=="World Flags" then flagsInMatch+=1 end
            if event.categories and table.find(event.categories,q.category) then featured+=1 end
        end
        assert(visualCount==2 and flagsInMatch==1)
        if event.categories then assert(featured>=6) end
    end
end
do
    -- Exhaust all correctness combinations, for all correct answer indices.
    local ids={-1,-2,-3}
    for _,tier in ipairs({"easy","medium","hard"}) do
        for correct=1,4 do
            for bits=0,7 do
                local n=0
                local fixture={}
                function fixture:NextNumber()
                    n+=1
                    local right=math.floor(bits/2^(n-1))%2==1
                    return right and 0 or .999
                end
                function fixture:NextInteger(a,b) return b end
                local result=Season.botChoices(ids,tier,correct,fixture)
                assert(n==3)
                for i,id in ipairs(ids) do assert((result[id]==correct)==(math.floor(bits/2^(i-1))%2==1)) end
            end
        end
    end
    local localRng=require("../src/shared/Competition").rng(24170)
    function localRng:NextNumber() return self:NextInteger(0,99999)/100000 end
    local notLast=0
    local novaWhenOthersRight,novaWrongWhenOthersRight=0,0
    for _=1,4000 do
        local choices=Season.botChoices(ids,"medium",2,localRng)
        if choices[-1]==2 or choices[-2]==2 then
            novaWhenOthersRight+=1
            if choices[-3]~=2 then novaWrongWhenOthersRight+=1 end
        end
        local arrivals={}
        for i,bot in ipairs(Season.Bots) do
            local delay,travel=Season.botTiming(bot,9,localRng)
            assert(delay>=.65 and delay+travel<=8.01)
            arrivals[i]=delay+travel
        end
        if arrivals[3]<math.max(arrivals[1],arrivals[2]) then notLast+=1 end
    end
    local rate=novaWrongWhenOthersRight/novaWhenOthersRight
    assert(rate>.22 and rate<.36 and notLast>500)
    print("EZ_BOT_INDEPENDENCE_PASS",rate,notLast)
end
for _,bot in ipairs(Season.Bots) do
    assert(bot.id<0)
    for _,tier in ipairs({"easy","medium","hard"}) do
        local right=0
        for i=1,200 do local choice=Season.botChoice(bot,tier,2,rng);assert(choice>=1 and choice<=4);if choice==2 then right+=1 end end
        assert(right>0 and right<200)
    end
end
assert(Season.validPrediction("question",false,1,2,"r","r",1))
assert(not Season.validPrediction("question",true,1,2,"r","r",1))
assert(not Season.validPrediction("question",false,2,2,"r","r",1))
assert(not Season.validPrediction("question",false,1,2,"old","r",1))
assert(not Season.validPrediction("question",false,1,2,"r","r",5))
assert(not Season.validPrediction("reveal",false,1,2,"r","r",1))
local p=Career.profile({best=123,games=10})
assert(p.best==123 and p.outfit=="classic" and Career.level(p.xp)==1)
local updated,gain=Career.award(p,perfect,true,true,1)
assert(gain==215 and updated.xp==215 and updated.botWins==1 and updated.trophies.perfect and updated.trophies.robots and updated.trophies.veteran and not updated.trophies.champion)
assert(Career.level(480)==3 and Career.allowed(Career.Outfits,"neon",3) and not Career.allowed(Career.Outfits,"gold",3))
assert(Career.level(Career.threshold(8))==8 and Career.title(8)=="Quiz Master")
assert(Career.profile({xp=0,outfit="gold"}).outfit=="classic")
print("Season events, 241 original flag rasters, answer privacy, AI choices, career and spectator admission passed")

for _,v in ipairs({{1920,1080},{844,390},{360,780},{320,568}}) do
    for _,mode in ipairs({"compact","expanded","collapsed"}) do
        local g=L.compute(v[1],v[2],"question",mode,true)
        if not g.collapsed then
            local flag=g.rects.flag;local question=g.rects.question
            assert(flag.w>0 and flag.h>0 and flag.x+flag.w<question.x)
            for i=1,4 do
                local a=g.rects["answer"..i];assert(flag.x+flag.w<a.x and a.x+a.w<=g.width and a.y+a.h<=g.rects.status.y)
            end
        end
    end
end
print("Flag question HUD keeps image and answer cards disjoint")

local audio=require("../src/shared/TriviaAudioAssets")
local assetCount,assetIds=0,{}
for _,key in ipairs({"theme","intro","tick","correct","wrong","victory","choose","crowd","lounge"}) do
    local id=audio[key];assert(type(id)=="string" and id:match("^%d+$") and not assetIds[id])
    assetIds[id]=true;assetCount+=1
end
assert(assetCount==9 and audio.lounge=="108850333107201")
print("Nine distinct original Roblox audio asset IDs installed")

local Comp=require("../src/shared/Competition")
assert(Comp.day(0)==0 and Comp.day(86399)==0 and Comp.day(86400)==1)
assert(not Comp.catalogAvailable(20792) and Comp.catalogAvailable(20793) and Comp.catalogAvailable(20791))
assert(Comp.week(3)==0 and Comp.week(4)==1 and Comp.week(10)==1 and Comp.week(11)==2)
assert(Comp.season(24)==0 and Comp.season(25)==1)
local sorted=table.clone(legacyDailyCatalog);table.sort(sorted,function(a,b) return a.name<b.name end)
local d1=R.match(sorted,Comp.rng(20801));local d2=R.match(sorted,Comp.rng(20801))
for i=1,10 do assert(d1[i].id==d2[i].id and d1[i].correct==d2[i].correct and table.concat(d1[i].answers,"|")==table.concat(d2[i].answers,"|")) end
local dp=Comp.reserve(nil,20801,"first")
dp=Comp.reserve(dp,20801,"second");assert(dp.days["20801"].nonce=="first")
dp=Comp.complete(dp,20801,"second",2350,10);assert(dp.days["20801"].status=="started")
dp=Comp.complete(dp,20801,"first",1000,7);dp=Comp.complete(dp,20801,"first",2350,10)
assert(Comp.total(dp,"day",20801)==1000)
local options=Season.voteOptions(1);assert(#options==3 and options[1]~=options[2] and options[2]~=options[3])
local winner,counts=Season.voteWinner(options,{[1]=options[2],[2]=options[2],[3]=999})
assert(winner==options[2] and counts[options[2]]==2)
winner=Season.voteWinner(options,{});assert(winner==options[1])
local picks,skipped=Season.distribution({[1]=1,[2]=3,[99]=3},{1,2,3})
assert(picks[1]==1 and picks[3]==1 and skipped==1)
local podium=Season.podium({{id=1,active=true,attempts=10,points=100},{id=2,active=true,attempts=10,points=100},{id=3,active=false,attempts=10,points=999}},{2})
assert(#podium==2 and podium[1].id==2)
assert(Career.allowed(Career.Outfits,"velvet",1,true) and not Career.allowed(Career.Outfits,"velvet",100,false))
assert(Career.allowed(Career.Accessories,"halo",7,false) and not Career.allowed(Career.Accessories,"starpack",100,false))
assert(Career.profile({xp=0,outfit="velvet",accessory="starpack",victory="aurora"}).outfit=="velvet")
assert(Career.profile({xp=0,accessory="halo"}).accessory=="none")
print("Showtime daily seed, UTC periods, duplicate reservation, vote tally, reveal distribution, podium and cosmetic gates passed")

local Club=require("../src/shared/Club")
local Room=require("../src/shared/RoomRules")
local old={xp=0}
Club.login(old,20000);Club.login(old,20000);assert(old.xp==10 and old.club.loginStreak==1)
Club.login(old,20001);Club.login(old,20002);assert(old.club.loginStreak==3 and old.club.unlocks.sunrise)
Club.login(old,20004);assert(old.club.loginStreak==1 and old.club.longestLogin==3)
local profile={xp=0}
local day=20004
local entry={score={points=1200,correct=6,attempts=10,bestStreak=5},categories={Science={attempted=5,correct=3},History={attempted=5,correct=3}},event="Science Lab",featured={"Science"},won=false,solo=true}
Club.match(profile,day,entry)
assert(profile.club.daily.claimed.play and profile.club.daily.claimed.accuracy and profile.club.daily.claimed.focus)
assert(profile.club.categories.Science.correct==3 and profile.club.attempted==10 and profile.club.history[1].event=="Science Lab")
local initial=profile.xp
Club.match(profile,day,entry);assert(profile.xp==initial)
for i=3,15 do Club.match(profile,day,entry) end
assert(profile.club.unlocks.leagueMedal and profile.club.unlocks.seasonVisor and profile.club.unlocks.seasonJacket and profile.club.unlocks.seasonBurst)
assert(profile.club.weekly.claimed.play and profile.club.weekly.claimed.accuracy and profile.club.weekly.claimed.streak)
Club.profile(profile,day+1);assert(profile.club.daily.matches==0 and profile.club.unlocks.seasonBurst)
for i=1,24 do Club.match(profile,day+1,entry) end
assert(#profile.club.history==20)
assert(Career.allowed(Career.Outfits,"sunrise",1,false,{sunrise=true}))
assert(not Career.allowed(Career.Outfits,"sunrise",100,true,{}))
assert(Career.profile({xp=0,outfit="sunrise",club={unlocks={sunrise=true}}}).outfit=="sunrise")
assert(Career.profile({xp=0,outfit="sunrise"}).outfit=="classic")
assert(Room.settings(1,"relaxed",false,#Season.Events).pace=="relaxed")
assert(not Room.settings(999,"normal",true,#Season.Events) and not Room.settings(1,"exploit",true,#Season.Events) and not Room.settings(1,"normal","true",#Season.Events))
assert(Room.member({members={["123"]=true}},123) and not Room.member({members={["123"]=true}},456) and not Room.member(nil,123))
print("Clubhouse login idempotency, mission receipts, permanent season cosmetics, category history and private-room validation passed")

-- Team rotation and fair fixed-roster scoring; no change to Classic or daily score format.
do
    local T=require("../src/shared/TeamRules")
    local P=require("../src/shared/Prizes")
    local S=require("../src/shared/SessionRules")
    assert(T.mode(1,4,false)=="classic" and T.mode(2,4,false)=="team")
    assert(T.mode(2,1,false)=="classic" and T.mode(2,5,true)=="classic")
    for n=2,20 do
        local ids={};for i=1,n do ids[i]=i end
        local roster,slots=T.assign(ids,Comp.rng(20000+n))
        assert(slots[1]+slots[2]==n and math.abs(slots[1]-slots[2])<=1)
        for i=1,n do assert(roster[i]==1 or roster[i]==2) end
    end
    local roster={[1]=1,[2]=1,[3]=2}
    local scores={[1]={points=400,attempts=10},[2]={points=600,attempts=10},[3]={points=550,attempts=10}}
    local eligible={[1]=true,[2]=true,[3]=true}
    local totals=T.summary(roster,{2,1},scores,eligible)
    assert(totals[1].average==500 and totals[2].average==550 and T.result(totals)==2 and T.leader(totals)==2)
    scores[1].points=1000;assert(T.leader(T.summary(roster,{2,1},scores,eligible))==1);scores[1].points=400
    assert(#T.winners(roster,eligible,scores,2)==1)
    scores[3].points=500;assert(T.result(T.summary(roster,{2,1},scores,eligible))==0)
    eligible[2]=nil;assert(T.summary(roster,{2,1},scores,eligible)[1].size==2)
    eligible[3]=nil;local side,status=T.result(T.summary(roster,{2,1},scores,eligible));assert(side==0 and status=="incomplete")
    local p={xp=0,games=3};P.match(p,{});assert(p.club.unlocks.quizBot)
    assert(not P.discover(p,"fake") and P.starCount(p.club.stars)==0)
    for i,star in ipairs(P.Stars) do P.discover(p,star);P.discover(p,star);assert(P.starCount(p.club.stars)==i) end
    assert(p.club.unlocks.starTrail and p.xp==0)
    assert(not P.practice(p,2,3) and not P.practice(p,3,4))
    assert(P.practice(p,3,3) and p.club.unlocks.practiceBuzzer)
    for i=1,5 do P.match(p,{mode="team",won=true,score={correct=10}}) end
    assert(p.club.teamWins==5 and p.club.unlocks.starPet and p.club.unlocks.teamBuzzer and p.club.unlocks.victoryArch and p.club.unlocks.crownPodium)
    P.match(p,{mode="classic",won=true});assert(p.club.teamWins==5 and p.club.teamMatches==5)
    assert(not Career.allowed(Career.Pets,"starPet",100,true,{}) and Career.allowed(Career.Pets,"starPet",1,false,p.club.unlocks))
    p.pet="starPet";assert(Career.profile(p).pet=="starPet")
    assert(Career.profile({pet="starPet"}).pet=="none")
    local s=S.new(100,"session");assert(S.once(s,"answer",112)==12 and S.once(s,"answer",115)==nil)
    local first,rematch=S.start(s,"match1");assert(first and not rematch and S.complete(s,"match1"))
    assert(not S.complete(s,"match1"));first,rematch=S.start(s,"match2");assert(not first and rematch)
    first,rematch=S.start(s,"match2");assert(not first and not rematch)
    local new={};assert(S.classify(new,"s1")=="new" and S.classify(new,"s1")=="new" and S.classify(new,"s2")=="returning")
    assert(S.classify({games=1},"s1")=="returning" and S.classify({club={lastLogin=100}},"s1")=="returning")
    print("Team rotation, fixed-roster normalized scoring, prize gates, discovery idempotence and session metrics passed")
end

do
    local L=require("../src/shared/LobbyLayout")
    local P=require("../src/shared/Prizes")
    assert(L.Bounds.minZ>68 and L.Bounds.minZ>R.ZoneHalf+17)
    assert(L.contains(L.Spawn.x,L.Spawn.z) and L.contains(L.Gate.x,L.Gate.z))
    local names={}
    for _,s in ipairs(L.Stations) do
        assert(not names[s.id]);names[s.id]=true
        assert(L.contains(s.x,s.z) and math.abs(s.x)>=20 and math.abs(s.x)<=30)
        assert(L.contains(s.x-(s.x>0 and 3.1 or -3.1),s.z))
    end
    assert(#L.Stations==6 and names.practice and names.prizes and names.daily and names.club and names.career and names.friends)
    for _,id in ipairs(P.Stars) do local loc=L.Stars[id];assert(loc and L.contains(loc.x,loc.z)) end
    for i=1,100 do local x,z=L.spawn(i);assert(L.contains(x,z) and math.abs(x)<=6 and z>=133 and z<=137) end
    assert(L.canQueue("lobby",true) and L.canQueue("results",true) and L.canQueue("question",false))
    assert(not L.canQueue("question",true) and not L.canQueue("intro",true) and not L.canQueue("reveal",true))
    -- Manual and automatic enrollment are independent; private practice retains admission.
    local auto,once,skip=L.enrollment(false,false,false,"queue",true)
    assert(not auto and once and not skip and L.queued(auto,once,skip))
    assert(L.eligible(auto,once,skip,false,false,false,false,false))
    once,skip=L.advance(once,skip,true)
    assert(not L.queued(auto,once,skip),"manual entry was not consumed")
    auto,once,skip=L.enrollment(false,true,false,"autoJoin",true)
    assert(auto and once and not skip)
    auto,once,skip=L.enrollment(auto,once,skip,"autoJoin",false)
    assert(not auto and once and L.queued(auto,once,skip),"auto toggle canceled explicit entry")
    auto,once,skip=L.enrollment(true,false,false,"queue",false)
    assert(auto and not once and skip and not L.queued(auto,once,skip))
    once,skip=L.advance(once,skip,false)
    assert(auto and L.queued(auto,once,skip),"one-show skip disabled future auto-join")
    auto,once,skip=L.enrollment(true,false,true,"queue",true)
    assert(auto and once and not skip)
    once,skip=L.advance(once,skip,false)
    assert(once and not skip,"busy player's manual entry lost")
    assert(not L.eligible(false,false,false,false,false,false,false,false))
    assert(not L.eligible(true,false,false,true,false,false,false,false))
    assert(not L.eligible(true,false,false,false,true,false,false,false))
    assert(not L.eligible(true,false,false,false,false,true,false,false))
    assert(not L.eligible(true,false,false,false,false,false,true,false))
    assert(L.eligible(false,false,false,false,false,false,false,true))
    print("EZ_QUEUE_INDEPENDENCE_PASS")
    print("Studio lobby bounds, six accessible stations, discovery placement, safe spawns and optional enrollment passed")
end

do
    local M=require("../src/shared/Modes")
    local P=require("../src/shared/Prizes")
    local L=require("../src/shared/LobbyLayout")
    assert(#M.options(1)==4 and M.options(2)[1]=="team" and M.options(3)[1]=="survival" and M.options(4)[1]=="rapid")
    assert(M.choose(M.options(2),{[1]="team"},1,false)~="team")
    assert(M.choose(M.options(2),{[1]="team"},2,false)=="team")
    assert(M.choose(M.options(3),{[1]="rapid",[2]="rapid",[3]="classic"},2,false)=="rapid")
    assert(M.choose(M.options(1),{[1]="rapid"},2,true)=="classic")
    for n=1,60 do
        local qs=assert(M.rapidQuestions(categories,Comp.rng(24000+n),Season.Events[n%#Season.Events+1]),"short-question catalog exhausted")
        assert(#qs==5)
        local used={}
        for i,q in ipairs(qs) do
            assert(not q.visualKey and not used[q.category] and #q.answers==4 and q.correct>=1 and q.correct<=4)
            used[q.category]=true
            local chars=utf8.len(q.prompt) or #q.prompt
            for _,a in ipairs(q.answers) do local len=utf8.len(a) or #a;assert(len<=38);chars+=len end
            assert(chars<=130 and not R.public(q,false).correct)
            local source
            for _,group in ipairs(categories) do if group.name==q.category then for _,entry in ipairs(group.questions) do if entry[1]==q.id then source=entry;break end end end end
            assert(source and q.answers[q.correct]==source[4][source[5]])
        end
    end
    local lives=M.initLives({1,2,3})
    assert(M.lose(lives,1,1,1)==3)
    for i=1,3 do M.lose(lives,2,nil,1) end
    assert(lives[2]==0 and #M.survivors({1,2,3},lives)==2)
    assert(M.lose(lives,2,1,1)==0)
    local scores={[1]={attempts=3,points=200,correct=2},[2]={attempts=3,points=300,correct=3},[3]={attempts=3,points=200,correct=2}}
    local wins=M.survivalWinners({1,3},lives,scores,3);assert(#wins==2)
    M.lose(lives,3,2,1);wins=M.survivalWinners({1,3},lives,scores,3);assert(#wins==1 and wins[1]==1)
    assert(M.finish("survival",scores[2],lives,2,6) and not M.finish("rapid",scores[1],{},1,3))
    assert(#M.survivalWinners({1},lives,scores,1)==0)
    assert(#M.rapidWinners({[1]={attempts=5,points=500},[2]={attempts=4,points=800}})==0)
    local rapid=M.rapidWinners({[1]={attempts=5,points=500},[2]={attempts=5,points=600}})
    assert(#rapid==1 and rapid[1]==2)
    local old={xp=0,games=8,bestShowdown2=1200}
    M.record(old,"rapid",{attempts=5,points=300,correct=3},true)
    assert(old.games==8 and old.bestShowdown2==1200 and old.club.modes.rapid.wins==1 and old.xp==40)
    assert(P.secret(old,"backstage") and old.club.unlocks.backstagePass)
    assert(not P.secret(old,"vault"))
    for _,id in ipairs(P.Stars) do P.discover(old,id) end
    assert(P.secret(old,"vault") and old.club.unlocks.vaultHalo and old.club.secrets.vault)
    assert(not P.arcade(old,"lightning",4,5) and not P.arcade(old,"unknown",5,5))
    assert(P.arcade(old,"lightning",5,5) and P.arcade(old,"flags",3,3))
    assert(Career.allowed(Career.Accessories,"arcadeHalo",1,false,old.club.unlocks))
    assert(not Career.allowed(Career.Accessories,"vaultHalo",100,true,{}))
    for _,room in pairs(L.Secrets) do
        assert(L.contains(room.door.x,room.door.z) and L.contains(room.center.x,room.center.z) and L.contains(room.exit.x,room.exit.z) and L.contains(room.reward.x,room.reward.z))
        assert(room.center.z>150 and L.contains(room.returnTo.x,room.returnTo.z))
    end
    for _,a in ipairs(L.Arcades) do assert(L.contains(a.x,a.z) and math.abs(a.x)>=15) end
    print("Four mode voting, 300 short-question selections, life/elimination and tie logic, separate XP records, secret and arcade unlock gates passed")
end

do
    local Shop=require("../src/shared/ShopConfig")
    local Credits=require("../src/shared/PartyCredits")
    local byId={}
    assert(#Shop.Passes==4)
    for _,p in ipairs(Shop.Passes) do assert(p.id>0 and not byId[p.id]);byId[p.id]=true end
    for _,spec in pairs(Career.CosmeticFields) do
        for _,item in ipairs(spec.list) do
            if item.pass then
                assert(Shop.Keys[item.pass])
                assert(not Career.allowed(spec.list,item.id,100,true,{}))
                assert(Career.allowed(spec.list,item.id,1,false,{},{[item.pass]=true}))
            end
        end
    end
    local old=Career.profile({xp=0,trail="pinkPulse",pet="orbitBot",outfit="vipGold",entrance="vipEntrance",victory="candyBurst"})
    assert(old.trail=="pinkPulse" and old.pet=="orbitBot" and old.outfit=="vipGold" and old.entrance=="vipEntrance" and old.victory=="candyBurst")
    local c,ok=Credits.grant(nil,"receipt-1");assert(ok and c.balance==1)
    c,ok=Credits.grant(c,"receipt-1");assert(ok and c.balance==1)
    c,ok=Credits.grant(c,"receipt-2");assert(ok and c.balance==2)
    c,ok=Credits.redeem(c,"party-1");assert(ok and c.balance==1)
    c,ok=Credits.redeem(c,"party-1");assert(ok and c.balance==1)
    c,ok=Credits.redeem(c,"party-2");assert(ok and c.balance==0)
    c,ok=Credits.redeem(c,"party-3");assert(not ok and c.balance==0)
    c,ok=Credits.grant(c,"receipt-1");assert(ok and c.balance==0)
    local a=Shop.badgeEligible({});for _,earned in pairs(a) do assert(not earned) end
    a=Shop.badgeEligible({games=1,trophies={perfect=true},club={teamWins=1,stars={studio=true,spotlight=true,podium=true,seats=true,host=true},unlocks={arcadeHalo=true,flagMedal=true}}})
    for _,earned in pairs(a) do assert(earned) end
    print("Paid entitlements isolated by pass, purchased selections retained, durable celebration receipts, five badge criteria passed")
end

-- Complete shared-rule match scenarios (not live client matches).
do
    local Checks=require("./qa/MatchChecks")
    local counts,cues=Checks(R,require("../src/shared/Modes"),require("../src/shared/TeamRules"),Season,require("../src/shared/ShopConfig"),require("../src/shared/PartyCredits"),require("../src/shared/RoomRules"),require("../src/shared/AudioPlan"),audio,categories,function(seed) return require("../src/shared/Competition").rng(seed) end)
    assert(counts.classic==24 and counts.team==24 and counts.survival==24 and counts.rapid==24 and cues>=15)
    print("EZ_COMPLETE_MATCH_RULES_PASS",counts.classic,counts.team,counts.survival,counts.rapid,cues)
end

do
    local Show=require("../src/shared/ShowFlow")
    local Season=require("../src/shared/Season")
    assert(Show.tutorial(nil,nil) and Show.tutorial(false,nil) and not Show.tutorial(true,nil))
    assert(Show.tutorial(true,true) and not Show.tutorial(false,false))
    local title,body=Show.welcome(false,false,false);assert(title:find("JOIN NEXT",1,true) and body:find("AUTO is optional",1,true))
    title,body=Show.welcome(true,false,false);assert(title:find("QUEUED",1,true))
    for _,mode in ipairs({"classic","team","rapid","survival"}) do
        assert(Show.intro(mode,1,{}):find("STEP 1",1,true))
        assert(Show.choice(nil,R.Letters,1):find("STEP 2",1,true))
        for zone=1,4 do
            assert(Show.choice(zone,R.Letters,1):find("STEP 3",1,true))
            assert(Show.choice(zone,R.Letters,1):find(R.Letters[zone].." SELECTED",1,true))
            assert(Show.reveal(zone,zone,125,R.Letters,mode,2,false):find("+125 PTS",1,true))
            assert(Show.reveal(zone,zone%4+1,0,R.Letters,mode,2,false):find("ANSWER: "..R.Letters[zone%4+1],1,true))
        end
        assert(Show.reveal(0,1,0,R.Letters,mode,2,false):find("NO PICK",1,true))
    end
    assert(Show.reveal(2,1,0,R.Letters,"survival",0,false)=="OUT OF LIVES • WATCH OR EXPLORE")
    assert(Show.reveal(1,1,0,R.Letters,"classic",nil,true)=="A LOCKED • CORRECT")
    local t,won=Show.outcome("classic",{1},0,nil,1);assert(won and t=="YOU ARE THE CHAMPION!")
    t,won=Show.outcome("classic",{1,2},0,nil,2);assert(won and t=="SHARED VICTORY")
    t,won=Show.outcome("classic",{},0,nil,1);assert(not won and t:find("NO WINNER",1,true))
    t,won=Show.outcome("team",{},0,"draw",1);assert(not won and t=="TEAM DRAW")
    t,won=Show.outcome("team",{},0,"incomplete",1);assert(not won and t=="TEAM MATCH INCOMPLETE")
    t,won=Show.outcome("team",{1,2},2,"win",2);assert(won and t=="BLUE TEAM WINS")
    local rows={{id=1,active=true,attempts=10,points=1250},{id=2,active=true,attempts=10,points=1250},{id=3,active=true,attempts=10,points=900},{id=4,active=false,attempts=10,points=9999}}
    local ranked=Season.podium(rows,{1,2},"classic",10)
    assert(#ranked==3 and ranked[1].id==1 and ranked[2].id==2)
    assert(Show.podiumLabel(ranked[1],{1,2},"classic")=="CO-WINNER")
    assert(Show.podiumLabel(ranked[3],{1,2},"classic")=="FINALIST")
    assert(Show.podiumLabel(ranked[1],{1},"team")=="TEAM WINNER")
    assert(Show.podiumLabel(ranked[1],{},"classic")=="FINALIST")
    assert(Show.podiumLabel(ranked[2],{1},"team")=="TOP SCORER")
    assert(Show.PodiumSlots[2].x>0 and Show.PodiumSlots[3].x<0)
    assert(Show.personal({active=true,points=125,correct=1,attempts=3,bestStreak=1},true):find("Practice",1,true))
    for _,v in ipairs({{280,240},{320,480},{360,640},{390,780},{430,870},{480,300},{570,240},{640,300},{844,350},{1024,700},{1920,1080}}) do
        local w,h=v[1],v[2]
        local g=Show.resultLayout(w,h)
        assert(g.width<=w-8 and g.height<=h-8)
        for key,r in pairs(g.rects) do
            assert(r.x>=0 and r.y>=0 and r.w>0 and r.h>0 and r.x+r.w<=g.width and r.y+r.h<=g.height,key.." outside results")
            for other,s in pairs(g.rects) do
                if key~=other then assert(r.x+r.w<=s.x or s.x+s.w<=r.x or r.y+r.h<=s.y or s.y+s.h<=r.y,key.." overlaps "..other) end
            end
        end
        for _,key in ipairs({"again","close","sound"}) do local r=g.rects[key];assert(r.w>=44 and r.h>=44) end
        local r=g.region;assert(r.right>r.left and r.bottom>r.top)
        local f=h/(2*math.tan(math.rad(27)))
        local xmin,xmax=(r.left-w/2)/f,(r.right-w/2)/f
        local ymin,ymax=(h/2-r.bottom)/f,(h/2-r.top)/f
        local d1,x1,y1=Show.fitPodium(xmin,xmax,ymin,ymax,.12)
        local d2,x2,y2=Show.fitPodium(xmin,xmax,ymin,ymax,0)
        for _,t in ipairs({0,.25,.5,.75,1}) do
            for _,x in ipairs({-9.5,9.5}) do for _,y in ipairs({-4,5}) do for _,z in ipairs({-3.5,3.5}) do
                local px,py=Show.projectPodium(x,y,z,d1+(d2-d1)*t,x1+(x2-x1)*t,y1+(y2-y1)*t)
                assert(px>=xmin-1e-5 and px<=xmax+1e-5 and py>=ymin-1e-5 and py<=ymax+1e-5,"podium crop")
            end end end
        end
    end
    print("EZ_FIRST_SHOW_GUIDE_PASS")
    print("EZ_WINNER_CEREMONY_LAYOUT_PASS")
end

do
    local Show=require("../src/shared/ShowFlow")
    local fresh={games=0}
    assert(not Show.profileTutorialSeen(fresh))
    assert(not Show.recordTutorial(fresh,false));fresh.games=1
    assert(not Show.profileTutorialSeen(fresh),"a no-pick show must not graduate")
    local locks={}
    Show.noteLock(locks,1,nil);Show.noteLock(locks,2,0);Show.noteLock(locks,3,5)
    assert(not Show.learned(locks))
    Show.noteLock(locks,1,2);Show.noteLock(locks,1,3)
    assert(not Show.learned(locks),"duplicate round must not count")
    Show.noteLock(locks,2,1)
    assert(Show.learned(locks) and Show.recordTutorial(fresh,true))
    assert(Show.profileTutorialSeen(fresh) and not Show.recordTutorial(fresh,false))
    local legacy={games=5};assert(Show.profileTutorialSeen(legacy));assert(not Show.recordTutorial(legacy,false))
    local before=Show.progressSnapshot({xp=10,trophies={first=true},club={unlocks={old=true}}})
    local delta=Show.progressDelta(before,Show.progressSnapshot({xp=55,trophies={first=true,perfect=true},club={unlocks={old=true,new=true}}}))
    assert(delta.xp==45 and #delta.trophies==1 and delta.trophies[1]=="perfect" and #delta.unlocks==1 and delta.unlocks[1]=="new")
    local rows,winners={},{}
    for i=1,7 do rows[i]={id=i};winners[i]=i end
    rows[8]={id=8}
    local seen={}
    for page=1,3 do
        local cards,pages=Show.podiumPage(rows,winners,page)
        assert(pages==3)
        for _,row in ipairs(cards) do assert(not seen[row.id]);seen[row.id]=true end
    end
    for i=1,7 do assert(seen[i]) end
    assert(not seen[8])
    for _,v in ipairs({{280,240},{320,480},{640,300},{1024,700}}) do
        local layout=Show.resultLayout(v[1],v[2],true)
        local r=layout.rects.more
        assert(r.h==44 and r.w>=44 and r.x+r.w<=layout.width)
    end
    local recent=R.recentQuestions(2)
    R.rememberQuestion(recent,"a");R.rememberQuestion(recent,"b");R.rememberQuestion(recent,"a");R.rememberQuestion(recent,"c")
    assert(recent.set.a and recent.set.c and not recent.set.b and #recent.order==2)
    local pool=R.preferFresh({"a","b","c"},recent.set,function(x) return x end)
    assert(#pool==1 and pool[1]=="b")
    pool=R.preferFresh({"a","c"},recent.set,function(x) return x end)
    assert(#pool==2,"narrow pools must have fallback")
    print("EZ_TUTORIAL_RECEIPT_WINNER_RECENCY_PASS")
end

do
    local Show=require("../src/shared/ShowFlow")
    assert(Show.ceremonyStep(0,false)=="anticipation")
    assert(Show.ceremonyStep(Show.Ceremony.reveal,false)=="finalists")
    assert(Show.ceremonyStep(Show.Ceremony.champion,false)=="celebration")
    assert(Show.ceremonyStep(Show.Ceremony.settle,false)=="settled")
    assert(Show.ceremonyStep(0,true)=="settled")
    assert(Show.Ceremony.champion<Show.Ceremony.release and Show.Ceremony.release<Show.Ceremony.settle)
    local labels={}
    for i=1,4 do
        local label=R.answerLabel(i)
        assert(label:sub(1,1)==R.Letters[i] and not labels[label]);labels[label]=true
    end
    assert(Show.guideProgress(0):find("MOVE",1,true))
    assert(Show.guideProgress(1):find("ONE MORE",1,true))
    assert(Show.guideProgress(2):find("FINISH SHOW",1,true))
    print("EZ_BROADCAST_TIMELINE_AND_PAD_CUES_PASS")
end

do
    local Warmup=require("../src/shared/WarmupSession")
    local Lobby=require("../src/shared/LobbyLayout")
    local Receipt=require("../src/shared/MatchReceipt")
    local Show=require("../src/shared/ShowFlow")
    local Career=require("../src/shared/Career")
    local Club=require("../src/shared/Club")
    local Prizes=require("../src/shared/Prizes")
    local Modes=require("../src/shared/Modes")
    local Season=require("../src/shared/Season")
    local deps={Career=Career,Show=Show,Modes=Modes,Club=Club,Prizes=Prizes}
    local questions={{correct=1},{correct=2},{correct=3}}
    local runs=0
    for _,auto in ipairs({false,true}) do for _,once in ipairs({false,true}) do
        for _,skip in ipairs({false,true}) do for _,handoff in ipairs({false,true}) do
            local s=Warmup.new("old",questions,"warmup",handoff)
            assert(Warmup.advance(s,s,true,0)=="question")
            assert(not Warmup.answer(s,s,true,"wrong",1,1,false,1))
            assert(not Warmup.answer(s,s,true,"old",1,1,false,18))
            assert(Warmup.answer(s,s,true,"old",1,1,false,17))
            assert(not Warmup.answer(s,s,true,"old",1,1,false,17))
            local admitted=Lobby.eligible(auto,once,skip,false,false,false,Warmup.blocksArena(s),false)
            assert(admitted==(handoff and Lobby.queued(auto,once,skip)))
            local nextOnce,nextSkip=Lobby.advance(once,skip,admitted)
            assert(nextOnce==(once and not admitted) and not nextSkip)
            if admitted then
                local successor=Warmup.new("new",questions,"warmup",false)
                assert(not Warmup.advance(s,successor,true,20))
                assert(not Warmup.answer(s,successor,true,"old",1,1,false,20))
                assert(successor.index==0 and successor.correct==0)
            else
                assert(Warmup.advance(s,s,true,20)=="question")
                assert(not Warmup.answer(s,s,true,"old",2,nil,true,37))
                assert(Warmup.answer(s,s,true,"old",2,nil,true,38))
                assert(Warmup.advance(s,s,true,41)=="question")
                assert(Warmup.answer(s,s,true,"old",3,3,false,42))
                assert(Warmup.advance(s,s,true,45)=="complete" and s.correct==2)
                assert(not Warmup.advance(s,s,true,46))
            end
            runs+=1
        end end
    end end
    assert(Warmup.blocksArena(Warmup.new("arcade",questions,"lightning",true)))
    for _,mode in ipairs({"classic","team","survival","rapid"}) do
        local old=Career.profile({})
        local score=R.newScore()
        for i=1,Modes.rounds(mode) do R.grade(score,nil,1,i) end
        local function entry(id,learned,s)
            return {id=id,learned=learned,score=s,won=false,solo=false,flags=0,categories={},event=Season.Events[1],mode=mode}
        end
        local updated,delta=Receipt.apply(old,entry("unanswered",false,score),deps,20801)
        assert(not Show.profileTutorialSeen(updated) and delta.state=="saved" and not delta.graduated)
        local xp=updated.xp
        local replay,duplicate=Receipt.apply(updated,entry("unanswered",true,score),deps,20801)
        assert(replay.xp==xp and duplicate==nil and not Show.profileTutorialSeen(replay))
        local locks={};Show.noteLock(locks,1,1);Show.noteLock(locks,2,2)
        score=R.newScore();for i=1,Modes.rounds(mode) do R.grade(score,1,1,i) end
        local finished,award=Receipt.apply(replay,entry("qualified",Show.learned(locks),score),deps,20801)
        assert(Show.profileTutorialSeen(finished) and award.graduated and award.xp==finished.xp-xp and award.xp>0)
        local again,receipt=Receipt.apply(finished,entry("qualified",true,score),deps,20801)
        assert(again.xp==finished.xp and receipt==nil)
        local later,laterDelta=Receipt.apply(again,entry("later",false,score),deps,20801)
        assert(Show.profileTutorialSeen(later) and not laterDelta.graduated)
    end
    print("EZ_WARMUP_LIFECYCLE_AND_ACTUAL_RECEIPT_TRANSFORM_PASS",runs,4)
end
do
    local audit=require("./qa/CatalogQuality")
    local _,sample=audit({{name="fixtures",questions={
        {"symbols","easy","What does a hashtag begin with?",{"The # symbol","The ? symbol","The & symbol","The % symbol"},1,"#"},
        {"dup","easy","What is the answer to this sample question?",{"A"," a ","B","C"},1,"A"},
        {"exact","easy","What is the answer to this sample question!",{"D","E","F","G"},1,"D"},
        {"near1","easy","Which city is the capital of the fictional nation Zeta?",{"X","Y","Z","Q"},1,"X"},
        {"near2","easy","Which city is the capital of fictional nation Zeta today?",{"X","Y","Z","Q"},1,"X"},
        {"visual1","easy","Which shape is shown?",{"A","B","C","D"},1,"A","visual-A"},
        {"visual2","easy","Which shape is shown?",{"A","B","C","D"},2,"B","visual-B"},
    }}},function() end)
    assert(sample.duplicateOptions==1 and sample.exactPrompt==1 and sample.conflictingKey==1 and sample.nearPrompt==1)
    local count=audit(categories)
    assert(count==5033)
end

do
    local LocalStore=require("../src/shared/LocalStore")
    local s=LocalStore.new()
    local a=s:GetDataStore("profiles")
    assert(a:GetAsync("p")==nil)
    local written=a:UpdateAsync("p",function(old) assert(old==nil);return {xp=42,items={one=true}} end)
    written.items.one=false
    local read=a:GetAsync("p");assert(read.items.one)
    read.xp=999
    assert(a:UpdateAsync("p",function(old) old.xp=88;return nil end)==nil)
    assert(a:GetAsync("p").xp==42)
    assert(s:GetDataStore("profiles"):GetAsync("p").xp==42)
    assert(s:GetDataStore("profiles","different"):GetAsync("p")==nil)
    assert(LocalStore.new():GetDataStore("profiles"):GetAsync("p")==nil)
    local ranked=s:GetOrderedDataStore("rank","today")
    ranked:UpdateAsync("1",function() return 42 end)
    ranked:UpdateAsync("2",function() return 81 end)
    ranked:UpdateAsync("3",function() return 10 end)
    local page=ranked:GetSortedAsync(false,2):GetCurrentPage()
    assert(#page==2 and page[1].key=="2" and page[2].value==42)
    assert(ranked:GetSortedAsync(true,1):GetCurrentPage()[1].key=="3")
    assert(s:GetOrderedDataStore("rank","tomorrow"):GetAsync("1")==nil)
    print("EZ_STUDIO_VOLATILE_STORAGE_PASS")
end

do
    local Mobile=require("../src/shared/MobileArenaLayout")
    local Lobby=require("../src/shared/LobbyLayout")
    for _,v in ipairs({{570,240},{640,288},{705,288},{844,350},{1024,700}}) do
        local w,h=v[1],v[2]
        local g=Mobile.compute(w,h,"question","compact",false,function() return 32 end)
        assert(g.side)
        assert(g.height+3<=h-95,"panel overlaps native jump area")
        for count=3,7 do
            local dock=Lobby.arenaDock(w,h,g.width,count)
            assert(dock.x+dock.width<=w-g.width-6,"dock overlaps question panel")
            assert(dock.rowHeight-4>=44 and math.floor(dock.width/dock.cols)-4>=44)
            assert(dock.scoreY>=dock.y+dock.height+6)
        end
    end
    print("EZ_MOBILE_SIDE_DOCK_PASS")
end

do
    local Mobile=require("../src/shared/MobileArenaLayout")
    local function typical(key) return key=="question" and 37 or 19 end
    local g=Mobile.compute(705,280,"question","compact",false,typical)
    assert(g.rects.category.h==0 and not g.overflow)
    assert(g.rects.answer4.y+g.rects.answer4.h<=g.rects.scroll.h)
    local expanded=Mobile.compute(705,280,"question","expanded",false,typical)
    assert(expanded.rects.category.h>0 and expanded.overflow)
    local long=Mobile.compute(705,280,"question","compact",false,function() return 112 end)
    assert(long.overflow and long.rects.scroll.h<long.canvas)
    print("EZ_MOBILE_FOUR_OPTIONS_PASS")
end
