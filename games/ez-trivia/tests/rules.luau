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
}
local seen, count={},0
for _,group in ipairs(categories) do
    local tiers={easy=0,medium=0,hard=0}
    for _,q in ipairs(group.questions) do
        assert(not seen[q[1]],"duplicate id")
        seen[q[1]]=true;count+=1;tiers[q[2]]+=1
        assert(#q[4]==4 and q[5]>=1 and q[5]<=4 and #q[3]>0 and #q[6]>0)
        local answers={}
        for _,a in ipairs(q[4]) do assert(#a>0 and not answers[a]);answers[a]=true end
    end
    assert(tiers.easy==100 and tiers.medium==100 and tiers.hard==80,group.name)
end
assert(#categories==17 and count==4760)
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
        assert(R.public(q,false).correct==nil and R.public(q,false).explanation==nil)
        assert(R.public(q,true).correct==q.correct and R.public(q,true).explanation==source[6])
        assert(R.duration(q)>=14 and R.duration(q)<=22)
    end
end
for i,c in ipairs(R.Zones) do assert(R.zone(c[1],4,c[2])==i) end
assert(R.zone(0,4,0)==nil and R.zone(-15,20,-15)==nil and R.zone(15,3,30)==nil)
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
print("EZ Trivia: 4,760 source questions, tiers, shuffles, hidden answer, zones, score and eligibility passed")
