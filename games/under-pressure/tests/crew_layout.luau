local L=require("../src/shared/CrewLayout")
for _,n in ipairs({1,3,8,12,32,60,100}) do
 local players={}
 for i=1,n do table.insert(players,{id="p"..i,status="aboard"})end
 table.insert(players,{id="escaped",status="escaped"});table.insert(players,{id="spectator",status="spectator"})
 local roster=L.roster({phase="dive",players=players});local seats=L.seats(roster)
 assert(#roster==n and #seats==n)
 local ids,places,counts={},{},{}
 for _,seat in ipairs(seats) do
  local id=seat.player.id;local key=seat.row..":"..seat.col
  assert(not ids[id] and not places[key] and seat.scale>0 and math.abs(seat.x)<=27 and seat.z>=-19 and seat.z<=9)
  ids[id]=true;places[key]=true;counts[seat.row]=(counts[seat.row] or 0)+1
 end
 if n==12 then assert(counts[0]==4 and counts[1]==4 and counts[2]==4)end
end
local kinds={}
for i=1,100 do local k,c=L.kind("p"..i);kinds[k]=true;assert(c>=1 and c<=#L.suits)end
local count=0;for _ in pairs(kinds) do count+=1 end
assert(count==12 and not kinds.golden_otter and not kinds.moon_axolotl)
assert(#L.species==15 and #L.suits==15 and not kinds.coral_otter)
local newAnimal,newSuit=L.kind("earned","coral_otter","aurora");assert(newAnimal=="coral_otter" and newSuit==15)
local k,c=L.kind("earned","golden_otter","midnight");assert(k=="golden_otter" and c==14)
k,c=L.kind("earned","moon_axolotl","treasure");assert(k=="moon_axolotl" and c==13)
assert(#L.roster({phase="lobby",players={{id="a",status="ready"},{id="b",status="spectator"}}})==1)
print("Animal crew layout: exactly one seat per active player, 12-seat tiers, 100-player capacity, stable species.")
