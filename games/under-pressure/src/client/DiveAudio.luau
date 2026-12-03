-- A whimsical score assembled from pitched built-in cues, with distinct final-four motifs.
-- Packaged sample availability must be verified in a published Roblox client.
local SoundService=game:GetService("SoundService")
local Debris=game:GetService("Debris")
local A={}
local function clamp(x,a,b)return math.clamp(x,a,b)end
function A.new()return {muted=false,last=0,key="",few="",step=0,dive="",stage=-1,bubble=0,message=0,clock=-1,sounds={}}end
function A.play(self,speed,volume,delay,kind)
 if self.muted then return end
 local function fire()
  if self.muted then return end
  local sound=Instance.new("Sound");sound.Name="UnderPressure_"..(kind or "Pluck");sound.SoundId="rbxasset://sounds/electronicpingshort.wav";sound.PlaybackSpeed=clamp(speed,.35,3.7);sound.Volume=volume or .12;sound.Parent=SoundService;sound:Play();Debris:AddItem(sound,2.2)
 end
 if delay and delay>0 then task.delay(delay,fire)else fire()end
end
local function motif(self,notes,interval,volume)for i,pitch in ipairs(notes)do if pitch>0 then A.play(self,pitch,volume,(i-1)*interval)end end end
local function bubble(self,pitch,delay)A.play(self,pitch,.10,delay,"Bubble");A.play(self,pitch*1.55,.08,(delay or 0)+.09,"Bubble")end
local function creak(self,stage)A.play(self,.52-stage*.035,.20,0,"Creak");A.play(self,.43,.12,.11,"Rattle");if stage>=2 then bubble(self,.68,.22)end;if stage>=3 then A.play(self,1.25,.10,.33,"Alarm")end end
function A.update(self,s)
 local dive=s.match..":"..s.round;if dive~=self.dive then self.dive=dive;self.step=0;self.stage=-1;self.few=""end
 local key=dive..":"..s.turn..":"..s.phase
 if key~=self.key then self.key=key
  if s.last and s.last.imploded then A.play(self,.37,.5,0,"Whump");motif(self,{.66,.8,1.1,.73,.42},.105,.18);bubble(self,.59,.49)
  elseif s.last and #s.last.escaped>0 then bubble(self,1.13,0);bubble(self,1.55,.15);A.play(self,2.15,.15,.29,"Escape")
  elseif s.phase=="dive" and s.turn==1 then motif(self,{.75,.94,1.12,1.5},.085,.17);bubble(self,.8,.35)end
  if s.phase=="finished" then motif(self,{1,1.25,1.5,2,1.67,2},.11,.18)end
 end
 local n=0;for _,p in ipairs(s.players)do if p.status=="aboard" then n+=1 end end
 local few=s.phase=="dive" and n>=1 and n<=4 and (dive..":"..n) or ""
 if few~="" and few~=self.few then if n==1 then motif(self,{1.12,1,.84,.56},.11,.19);bubble(self,.7,.48)elseif n==2 then motif(self,{.98,.98,1.5},.11,.18)else motif(self,{1.12,1.33,1.5},.09,.16)end end;self.few=few
 local m=s.messages and s.messages[#s.messages];if m and m.id~=self.message then self.message=m.id;if m.code=="wave" or m.code=="dance" or m.code=="heart" or m.code=="laugh" then bubble(self,1.8,0)end end
end
function A.frame(self,s,remain)
 if self.muted or s.phase~="dive" then return end
 local now=os.clock();local depth=s.depth+math.clamp(1-remain/math.max(.1,s.deadline-s.started),0,1)*100;local stress=math.clamp((depth-100)/600,0,1);local stage=depth>=650 and 4 or depth>=500 and 3 or depth>=350 and 2 or depth>=200 and 1 or 0
 if stage~=self.stage then self.stage=stage;if stage>0 then creak(self,stage)end end
 local n=0;for _,p in ipairs(s.players)do if p.status=="aboard" then n+=1 end end
 if now>self.bubble then self.bubble=now+2.1-stress*1.15;bubble(self,.68+math.random()*.35,0)end
 local interval=(n==1 and .285 or n<=4 and .32 or .49)-stress*.09
 if now-self.last<interval then return end;self.last=now;self.step+=1
 local notes=n==1 and {.56,0,.67,.56,0,.5,.56,0} or n<=4 and {.56,.67,.84,0,.75,.84,.67,0} or {.75,.94,1.12,0,1,.94,.84,0,.75,1.12,1.25,1.12,.94,0,.84,.94}
 local pitch=notes[(self.step-1)%#notes+1];if pitch>0 then A.play(self,pitch,.09,0,"Pluck")end;if self.step%4==0 then A.play(self,n==1 and .35 or .38,.085,0,"Bass")end
 local tick=math.ceil(remain/.5);if remain<1.45 and tick~=self.clock then self.clock=tick;A.play(self,2.5,.14,0,"Clock")elseif remain>=1.45 then self.clock=-1 end
end
return A
