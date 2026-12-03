-- Seat identity and layout are derived only from public match state.
local L={}
L.species={"otter","axolotl","cat","frog","penguin","rabbit","pufferfish","crab"}
function L.kind(id)
 local h=0
 for i=1,#id do h=(h*31+string.byte(id,i))%2147483647 end
 return L.species[(math.floor(h/8)%#L.species)+1],h%8+1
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
 local cols=n<=4 and n or n<=12 and 4 or n<=32 and 8 or n<=60 and 10 or 12
 local rows=math.ceil(n/cols)
 local width=math.min(9,53/cols)
 local spacing=math.min(6,27/rows)
 local scale=math.min(n==1 and 1.5 or 1.25,width/3.5,spacing/4.2)
 local result={}
 for i,p in ipairs(roster) do
  local row=math.floor((i-1)/cols)
  local col=(i-1)%cols
  local count=math.min(cols,n-row*cols)
  table.insert(result,{player=p,row=row,col=col,x=(col-(count-1)/2)*width,y=1+(rows-row-1)*math.min(1.65,10/rows),z=9-(rows-row-1)*spacing,scale=scale})
 end
 return result
end
return L
