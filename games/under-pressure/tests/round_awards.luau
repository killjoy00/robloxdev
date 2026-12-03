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
