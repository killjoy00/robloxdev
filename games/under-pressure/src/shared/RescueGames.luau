-- Local recreational games only. Never persisted or sent to the match server.
local G={}
function G.new(seed)
 local rng=math.floor(seed or 1)%2147483647;if rng<=0 then rng=1 end
 local self={pops=0,pairs=0,tiles={1,1,2,2,3,3},matched={},first=nil,second=nil,hideAt=nil,bubble=1}
 local function rand(n)rng=(rng*16807)%2147483647;return rng%n+1 end
 for i=6,2,-1 do local j=rand(i);self.tiles[i],self.tiles[j]=self.tiles[j],self.tiles[i]end
 self.bubble=rand(6);self.rand=rand;return self
end
function G.pop(s,i)
 if i~=s.bubble then return false end;s.pops+=1;s.bubble=(s.bubble+s.rand(5)-1)%6+1;return true
end
function G.tick(s,now)if s.hideAt and now>=s.hideAt then s.first=nil;s.second=nil;s.hideAt=nil;return true end;return false end
function G.flip(s,i,now)
 G.tick(s,now)
 if type(i)~="number" or i%1~=0 or i<1 or i>6 or s.matched[i] or s.second or s.first==i then return false end
 if not s.first then s.first=i;return true end
 s.second=i;if s.tiles[s.first]==s.tiles[i]then s.matched[s.first]=true;s.matched[i]=true;s.pairs+=1;s.first=nil;s.second=nil
 else s.hideAt=now+.65 end;return true
end
function G.visible(s,i)return s.matched[i] or s.first==i or s.second==i end
return G
