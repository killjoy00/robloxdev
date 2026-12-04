-- Seat identity and layout are derived only from public match state.
local L={}
L.species={"otter","axolotl","cat","frog","penguin","rabbit","pufferfish","crab","seal","shark","turtle","octopus","golden_otter","moon_axolotl","coral_otter"}
L.suits={"sunshine","mint","coral","lavender","sky","rose","lime","lemon","navy","peach","plum","ice","treasure","midnight","aurora"}
function L.kind(id,animal,suit)
 -- FNV-1a with exact 32-bit arithmetic, matching the standalone renderer.
 local h=2166136261
 for i=1,#id do
  h=bit32.bxor(h,string.byte(id,i))
  local lo=bit32.band(h,65535)*403
  local hi=bit32.rshift(h,16)*403+bit32.band(h,65535)*256+math.floor(lo/65536)
  h=bit32.bor(bit32.lshift(bit32.band(hi,65535),16),bit32.band(lo,65535))
 end
 return table.find(L.species,animal) and animal or L.species[(bit32.rshift(h,8)%12)+1],table.find(L.suits,suit) or h%12+1
end
function L.roster(s)
 local r={}
 for _,p in ipairs(s.players) do if p.status=="aboard" or s.phase=="lobby" and p.status=="ready" then table.insert(r,p) end end
 table.sort(r,function(a,b)return a.id<b.id end)
 return r
end
function L.seats(roster)
 local n=#roster
 if n==0 then return {} end
 if n==1 then return {{player=roster[1],row=0,col=0,x=0,y=1,z=9,scale=2.35}} end
 if n<=4 then local a={};local spacing=n==4 and 10 or n==3 and 12 or 14;for i,q in ipairs(roster)do table.insert(a,{player=q,row=0,col=i-1,x=(i-(n+1)/2)*spacing,y=1,z=9,scale=n==4 and 1.85 or n==3 and 2.05 or 2.2})end;return a end
 local cols=n<=4 and n or n<=12 and 4 or n<=32 and 8 or n<=60 and 10 or 12
 local rows=math.ceil(n/cols)
 local width=math.min(n<=12 and 10.8 or 9,53/cols)
 local spacing=n<=8 and 8 or n<=12 and 6.4 or math.min(6,27/rows)
 local scale=math.min(n<=8 and 1.6 or n<=12 and 1.42 or 1.25,width/3.6,spacing/4.2)
 local result={}
 for i,p in ipairs(roster) do
  local row=math.floor((i-1)/cols)
  local col=(i-1)%cols
  local count=math.min(cols,n-row*cols)
  table.insert(result,{player=p,row=row,col=col,x=(col-(count-1)/2)*width,y=1+(rows-row-1)*math.min(1.65,10/rows),z=9-(rows-row-1)*spacing,scale=scale})
 end
 return result
end
function L.hullStage(d)return d>=650 and 4 or d>=500 and 3 or d>=350 and 2 or d>=200 and 1 or 0 end
return L
