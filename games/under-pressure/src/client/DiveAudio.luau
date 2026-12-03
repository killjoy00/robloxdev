-- Local pressure score using Roblox's packaged interface cues. Custom uploaded audio can replace these samples.
local SoundService=game:GetService("SoundService")
local A={}
function A.new()
 local self={muted=false,last=0,key="",solo="",step=0}
 return self
end
function A.play(self,speed,volume)
 if self.muted then return end
 local sound=Instance.new("Sound");sound.Name="UnderPressureCue";sound.SoundId="rbxasset://sounds/electronicpingshort.wav";sound.PlaybackSpeed=speed;sound.Volume=volume or .16;sound.Parent=SoundService;sound:Play();game:GetService("Debris"):AddItem(sound,3)
end
function A.update(self,s)
 local key=s.match..":"..s.round..":"..s.turn..":"..s.phase
 if key~=self.key then self.key=key
  if s.last and s.last.imploded then A.play(self,.48,.5)
  elseif s.last and #s.last.escaped>0 then A.play(self,1.65,.28)
  elseif s.phase=="dive" and s.turn==1 then A.play(self,1.15,.22) end
  if s.phase=="finished" then for i=1,4 do task.delay(i*.12,function()A.play(self,.9+i*.2,.25)end)end end
 end
 local solo=s.phase=="dive" and s.solo and (s.round..":"..s.solo) or ""
 if solo~="" and self.solo~=solo then for i=1,3 do task.delay(i*.1,function()A.play(self,1.25-i*.19,.28)end)end end;self.solo=solo
end
function A.frame(self,s,remain)
 if self.muted or s.phase~="dive" then return end
 local stress=math.clamp((s.depth-100)/600,0,1);local interval=s.solo and .40 or .95-stress*.5
 if os.clock()-self.last<interval then return end;self.last=os.clock();self.step+=1
 local pitches=s.solo and {.63,.63,.74,.59} or {.8,1,1.2,1};A.play(self,remain<1.5 and 1.6 or pitches[self.step%4+1],remain<1.5 and .22 or .09)
end
return A
