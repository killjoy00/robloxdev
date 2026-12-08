local A=require("../src/shared/RoundAwards")
local s={round=2,players={{id="a",total=40,status="escaped",dives={{round=2,points=3}}},{id="b",total=9,status="escaped",dives={{round=2,points=9}}},{id="c",total=9,status="escaped",dives={{round=2,points=9}}},{id="d",status="spectator",total=100,dives={}}}}
local w,p=A.winners(s,false);assert(p==9 and #w==2 and w[1].id=="b" and w[2].id=="c")
w,p=A.winners(s,true);assert(p==40 and #w==1 and w[1].id=="a")
s.round=3;w,p=A.winners(s,false);assert(p==0 and #w==0)
print("Round awards distinguish per-dive score from cumulative score; ties and no winners verified")

local rows=A.standings(s,true);assert(rows[1].player.id=="a" and rows[2].rank==2 and rows[3].rank==2)
s.round=2;rows=A.standings(s,false);assert(rows[1].player.id=="b" and rows[2].rank==1 and rows[3].rank==3)
assert(A.stage(0,true,false)=="collapse" and A.stage(2.6,true,false)=="round" and A.stage(7,false,false)=="podium" and A.stage(14,false,false)=="next" and A.stage(7,false,true)=="overall")
print("Round podium ranks, ties and intermission presentation stages verified")

local h=A.highlights({players={{id="a",dives={{depth=500,points=15,outcome="escaped",solo=true,closeCallBonus=2}}},{id="b",dives={{depth=600,outcome="lost",points=0}}}}});assert(h.deepest.value==500 and h.solo.value==15 and h.close.value==500 and h.gamble.value==15)
print("Resolved match highlight selection verified")

local deep=A.highlights({players={{id="a",dives={{depth=500,points=17,outcome="escaped",closeCallBonus=2}}},{id="b",dives={{depth=900,points=47,outcome="escaped",closeCallBonus=2}}}}});assert(deep.close.player.id=="b" and deep.close.value==900)
print("Deepest close call uses actual resolved escape depth")

local complete={id="complete",status="escaped",total=12,dives={}}
for i=1,6 do complete.dives[i]={round=i,outcome="escaped",points=2,depth=100}end
local partial={id="partial",status="away",total=99,dives={{round=1,outcome="escaped",points=99,depth=999}}}
local done={phase="finished",round=6,players={complete,partial}};local win,score=A.winners(done,true);assert(#win==1 and win[1]==complete and score==12);assert(#A.standings(done,true)==1 and A.highlights(done).deepest.player==complete)
print("Final podium and highlights exclude incomplete matches")
