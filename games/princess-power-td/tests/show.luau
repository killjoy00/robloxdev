local C=require("../src/shared/Content")
local P=require("../src/shared/Profile")
local S=require("../src/shared/Show")
-- Themes name real pieces, and a brand-new player can earn 5 stars from every judge.
local fresh=P.normalize(nil)
for _,t in ipairs(S.themes) do
	for slot,list in pairs({dress=t.dress,tiara=t.tiara,shoes=t.shoes,charm=t.charm}) do
		for _,id in ipairs(list) do assert(C.gear[id] and C.gear[id].slot==slot,t.name.." "..id) end
	end
	for _,id in ipairs(t.tone) do assert(C.palettes[id]) end
	for _,id in ipairs(t.hair) do assert(C.hairColors[id]) end
	for _,id in ipairs(t.pose) do assert(C.poses[id]) end
	local p=assert(P.action(fresh,"hair","waves"))
	local function try(list,action,slot)
		for _,id in ipairs(list) do
			local nxt=P.action(p,action,id,slot)
			if nxt and not (slot and C.gear[id].pass) then p=nxt; return end
		end
		error(t.name..": nothing in the starter wardrobe for "..(slot or action))
	end
	for _,slot in ipairs(C.slots) do try(t[slot],"look",slot) end
	try(t.tone,"tint"); try(t.hair,"hairColor"); try(t.pose,"pose")
	local m=S.judge(t,p)
	assert(m[1]==5 and m[2]==5 and m[3]==5,t.name)
end
for _,id in ipairs(C.gearOrder) do if C.gear[id].slot=="dress" then assert(C.palettes[S.tones[id]],id) end end
for _,j in ipairs(S.judges) do assert(C.pets[j.pet]) end
-- One princess alone: bell, dress, ready, walk, results, idle.
local s=S.new()
assert(S.join(s,1,0,3) and s.phase=="dress" and s.theme==3 and s.endsAt==S.dressTime)
assert(not S.join(s,1,1,1) and S.tick(s,5)==nil)
assert(S.setReady(s,1,10) and s.endsAt==12 and S.tick(s,11.9)==nil)
assert(S.tick(s,12)=="walk" and S.current(s)==1)
s.marks[1]={5,4,4}
assert(not S.vote(s,1,5) and not S.join(s,2,13,1))
local now=12+S.walkTime+S.poseTime
assert(S.tick(s,now)=="results" and #s.scores==1 and s.scores[1].score==4.3 and s.scores[1].crown)
assert(not S.leave(s,1,now))
assert(S.tick(s,now+S.resultsTime)=="idle" and s.phase=="idle" and #s.entrants==0)
assert(S.join(s,1,100,3) and s.theme==4,"a theme never repeats back to back")
assert(S.leave(s,1,101) and s.phase=="idle")
-- Three princesses and a voter in the audience.
s=S.new()
for i=1,3 do assert(S.join(s,i,0,1)) end
S.setReady(s,1,1); S.setReady(s,2,1)
assert(s.endsAt==S.dressTime)
assert(S.leave(s,3,2) and s.endsAt==4,"the last one not ready leaving starts the show")
assert(not S.vote(s,9,5) and S.tick(s,4)=="walk")
s.marks[1]={2,2,2}
for _,bad in ipairs({0,6,2.5,0/0,"5"}) do assert(not S.vote(s,9,bad)) end
assert(S.vote(s,9,1) and S.vote(s,9,5) and S.vote(s,2,5))
assert(S.tick(s,s.endsAt)=="walk" and S.current(s)==2)
s.marks[2]={5,3,2}
assert(S.tick(s,s.endsAt)=="results")
assert(s.scores[1].id==1 and s.scores[1].score==3.5 and s.scores[1].votes==2 and s.scores[1].crown)
assert(s.scores[2].score==3.3 and not s.scores[2].crown)
-- Leaving mid-walk moves on to the next princess without skipping anyone.
s=S.new()
for i=1,3 do assert(S.join(s,i,0,1)) end
S.tick(s,60)
assert(S.leave(s,1,61) and S.tick(s,61)=="walk" and S.current(s)==2)
assert(S.leave(s,3,62) and S.tick(s,s.endsAt)=="results" and #s.scores==1)
s=S.new()
for i=1,2 do assert(S.join(s,i,0,1)) end
S.tick(s,60); S.tick(s,s.endsAt)
assert(S.leave(s,1,75) and S.current(s)==2 and S.leave(s,2,76) and s.phase=="idle")
for i=1,S.maxEntrants do assert(S.join(s,i,100,1)) end
assert(not S.join(s,99,100,1))
-- Rewards: three paid shows a UTC day; a clock that goes back never pays twice.
local p=P.normalize(nil)
local r
p,_,r=P.finishShow(p,500,true); assert(r.stones==C.showStones+C.showCrownStones and p.show.wins==1 and r.left==2)
p,_,r=P.finishShow(p,500,false); p,_,r=P.finishShow(p,500,false); assert(r.stones==C.showStones)
local had=p.stones
p,_,r=P.finishShow(p,500,true); assert(r.stones==0 and p.stones==had and p.show.wins==2)
p,_,r=P.finishShow(p,499,false); assert(r.stones==0 and p.show.day==500)
p,_,r=P.finishShow(p,501,false); assert(r.stones==C.showStones and p.show.count==1)
assert(P.normalize({show={day="x",count=-4,wins={}}}).show.wins==0)
print("PASS PTD fashion show: themes reachable with starter pieces, solo and group shows, votes, leaving, ties, daily pay")
