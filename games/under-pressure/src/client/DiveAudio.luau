-- Rounded acoustic-inspired arrangement using a filtered sample group.
-- Custom authored audio requires Roblox asset IDs. Built-in sample playback remains a live-client check.
local SoundService=game:GetService("SoundService")
local Debris=game:GetService("Debris")
local A={}
local function clamp(x,a,b)return math.clamp(x,a,b)end
function A.new()
 local group=Instance.new("SoundGroup");group.Name="DeepTroubleSoftMix";group.Volume=.82;group.Parent=SoundService
 local eq=Instance.new("EqualizerSoundEffect");eq.HighGain=-55;eq.MidGain=-10;eq.LowGain=1;eq.Parent=group
 local room=Instance.new("ReverbSoundEffect");room.DecayTime=.65;room.Density=.65;room.Diffusion=.7;room.WetLevel=-24;room.DryLevel=0;room.Parent=group
 return {muted=false,last=0,key="",few="",step=0,dive="",stage=-1,bubble=0,message=0,clock=-1,sounds={},group=group}
end
function A.mute(self,muted)self.muted=muted;self.group.Volume=muted and 0 or .82 end
function A.play(self,speed,volume,delay,kind)
 if self.muted then return end
 local function fire()
  if self.muted then return end
  local texture=({Wood="action_footsteps_plastic.mp3",Creak="action_footsteps_plastic.mp3",Rattle="action_footsteps_plastic.mp3",Clock="action_footsteps_plastic.mp3",Whump="action_jump_land.mp3",Splash="action_swim_splash.mp3"})[kind]
  local sound=Instance.new("Sound");sound.Name="UnderPressure_"..(kind or "Pluck");sound.SoundId="rbxasset://sounds/"..(texture or "electronicpingshort.wav");sound.PlaybackSpeed=texture and clamp(speed,.58,1.25) or clamp(speed*.72,.35,1.65);sound.SoundGroup=self.group;sound.Volume=(volume or .12)*(texture and .70 or .62);sound.Parent=SoundService;sound:Play();if texture then task.delay(kind=="Splash" and .42 or kind=="Whump" and .4 or .14,function()if sound.Parent then sound:Stop();sound:Destroy()end end)end;Debris:AddItem(sound,2.2)
 end
 if delay and delay>0 then task.delay(delay,fire)else fire()end
end
local function motif(self,notes,interval,volume)for i,pitch in ipairs(notes)do if pitch>0 then A.play(self,pitch,volume,(i-1)*interval)end end end
local function bubble(self,pitch,delay)A.play(self,pitch,.10,delay,"Bubble");A.play(self,pitch*1.55,.08,(delay or 0)+.09,"Bubble")end
local function creak(self,stage)A.play(self,.68-stage*.02,.19,0,"Creak");A.play(self,.7,.12,.15,"Rattle");if stage>=2 then bubble(self,.68,.25);A.play(self,.9,.10,.28,"Splash")end;if stage>=3 then A.play(self,.83,.10,.4,"Wood")end end
function A.update(self,s,id)
 local dive=s.match..":"..s.round;if dive~=self.dive then self.dive=dive;self.step=0;self.stage=-1;self.few=""end
 local key=dive..":"..s.turn..":"..s.phase
 if key~=self.key then self.key=key
  if s.last and s.last.imploded then A.play(self,.68,.42,0,"Whump");A.play(self,.78,.22,.08,"Splash");motif(self,{.66,.8,1.1,.73,.42},.14,.14);bubble(self,.59,.49)
  elseif s.last and #s.last.escaped>0 then A.play(self,1.08,.13,0,"Splash");bubble(self,.94,.02);bubble(self,1.18,.17);A.play(self,1.55,.13,.31,"Escape")
  elseif s.phase=="dive" and s.turn==1 then motif(self,{.75,.94,1.12,1.5},.085,.17);bubble(self,.8,.35)end
  if s.phase=="finished" then motif(self,{1,1.25,1.5,2,1.67,2},.11,.18)end
  for _,b in ipairs(s.last and s.last.bonuses or {})do if b.id==id then motif(self,{1.12,1.4,1.68},.13,.14);break end end
 end
 local n=0;for _,p in ipairs(s.players)do if p.status=="aboard" then n+=1 end end
 local few=s.phase=="dive" and n>=1 and n<=4 and (dive..":"..n) or ""
 if few~="" and few~=self.few then if n==1 then motif(self,{1.12,1,.84,.56},.11,.19);bubble(self,.7,.48)elseif n==2 then motif(self,{.98,.98,1.5},.11,.18)else motif(self,{1.12,1.33,1.5},.09,.16)end end;self.few=few
 local m=s.messages and s.messages[#s.messages];if m and m.id~=self.message then self.message=m.id;if m.code=="wave" or m.code=="dance" or m.code=="heart" or m.code=="laugh" then bubble(self,1.8,0)end end
end
function A.frame(self,s,remain,id)
 if self.muted or s.phase~="dive" then return end
 local now=os.clock();local depth=s.depth+math.clamp(1-remain/math.max(.1,s.deadline-s.started),0,1)*100;local stress=math.clamp((depth-100)/600,0,1);local stage=depth>=650 and 4 or depth>=500 and 3 or depth>=350 and 2 or depth>=200 and 1 or 0
 for _,p in ipairs(s.players)do if p.id==id and p.status=="escaped" then if now-self.last>=.49 then self.last=now;self.step+=1;local notes={.75,.94,1.12,1.5,1.25,1.12,.94,1.12};A.play(self,notes[(self.step-1)%#notes+1],.12,0,"Pluck");if self.step%4==0 then A.play(self,.48,.09,0,"Bass")end end;return end end
 if stage~=self.stage then self.stage=stage;if stage>0 then creak(self,stage)end end
 local n=0;for _,p in ipairs(s.players)do if p.status=="aboard" then n+=1 end end
 if now>self.bubble then self.bubble=now+2.1-stress*1.15;bubble(self,.68+math.random()*.35,0)end
 local interval=(n==1 and .34 or n<=4 and .385 or .47)-stress*.045
 if now-self.last<interval then return end;self.last=now;self.step+=1
 local notes=n==1 and {.56,0,.67,.56,0,.5,.56,0,.67,.75,0,.67} or n<=4 and {.56,.67,.84,0,.75,.84,.67,0,.56,.75,.94,0} or {.75,.94,1.12,0,1.25,1.12,.94,0,.84,1,1.25,0,1.12,1,.84,0}
 local pitch=notes[(self.step-1)%#notes+1];if pitch>0 then A.play(self,pitch,.09,0,"Pluck")end;if self.step%6==1 then A.play(self,n==1 and .40 or .48,.10,0,"Bass");A.play(self,.83,.07,0,"Wood")elseif self.step%6==4 then A.play(self,.93,.055,0,"Wood")end
 local tick=math.ceil(remain/.5);if remain<1.45 and tick~=self.clock then self.clock=tick;A.play(self,1.05,.15,0,"Clock")elseif remain>=1.45 then self.clock=-1 end
end
return A
