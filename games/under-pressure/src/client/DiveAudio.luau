-- Same acoustic arrangement and original foley as the standalone game.
-- AudioAssets is populated only from verified, game-scoped upload receipts.
local SoundService=game:GetService("SoundService")
local ContentProvider=game:GetService("ContentProvider")
local TweenService=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local IDs=require(script.Parent:WaitForChild("AudioAssets"))
local A={}
local roots={["guitar-low"]=48,["guitar-mid"]=60,["guitar-high"]=67,["piano-low"]=48,["piano-mid"]=60,["piano-high"]=72}
-- Sparse, monophonic phrases: generous rests, no accompaniment.
local scores={
 explore={beat=.76,notes={60,0,64,67,0,0,64,0,62,0,65,69,0,0,67,0,60,0,64,67,0,0,62,0,55,0,59,62,0,0,60,0}},
 few={beat=.68,notes={57,0,60,64,0,0,60,0,55,0,59,62,0,0,57,0}},
 solo={beat=.83,notes={53,0,0,57,0,60,0,0,55,0,0,59,0,57,0,0}},
 party={beat=.78,notes={60,0,64,67,0,0,72,0,65,0,69,67,0,0,64,0}}
}
local function group(name,volume)
 local g=Instance.new("SoundGroup");g.Name=name;g.Volume=volume;g.Parent=SoundService
 local eq=Instance.new("EqualizerSoundEffect");eq.HighGain=-20;eq.MidGain=-3;eq.LowGain=0;eq.Parent=g
 return g
end
function A.new()
 local self={muted=false,music=group("DeepTroubleAcousticMusic",.42),fx=group("DeepTroubleGentleFX",.46),step=0,nextNote=0,mode="",dive="",event="",phase="",stage=-1,clockKey="",quietUntil=0,priorityUntil=0,lastInput=-math.huge,voices={},templates={},generation=0,motorTurn=""}
 local preload={}
 for k,id in pairs(IDs)do
  if type(id)=="string" and string.match(id,"^%d+$") then
   local t=Instance.new("Sound");t.Name="Acoustic_"..k;t.SoundId="rbxassetid://"..id;t.Parent=SoundService;self.templates[k]=t;table.insert(preload,t)
  end
 end
 self.motor=self.templates.motor
 if self.motor then
  self.motor.Looped=true
  self.motor.Volume=0
  self.motor.SoundGroup=self.fx
 end
 task.spawn(function()local ok,err=pcall(function()ContentProvider:PreloadAsync(preload)end);if not ok then warn("Under Pressure acoustic preload failed",err)end end)
 if #preload<10 then warn("Under Pressure acoustic asset upload not complete; no electronic music fallback")end
 return self
end
function A.stopMotor(self)
 if self.motor and self.motor.IsPlaying then self.motor:Stop()end
end
local function stopVoices(self,fade)
 self.generation+=1
 for sound in pairs(self.voices)do
  if sound.Parent then
   if fade then
    TweenService:Create(sound,TweenInfo.new(.045),{Volume=0}):Play()
    task.delay(.055,function()if sound.Parent then sound:Stop();sound:Destroy()end end)
   else sound:Stop();sound:Destroy()end
  end
 end
 table.clear(self.voices)
end
function A.mute(self,muted)
 self.muted=muted;self.music.Volume=muted and 0 or .42;self.fx.Volume=muted and 0 or .46
 if muted then stopVoices(self,false);A.stopMotor(self)end
end
local function play(self,key,speed,volume,delay,length)
 if self.muted then return end
 local gen=self.generation
 local function fire()
  if self.muted or self.generation~=gen then return end
  local count=0;for _ in pairs(self.voices)do count+=1 end;if count>=4 then return end
  local template=self.templates[key];local instrument=roots[key]~=nil
  -- Missing assets never substitute a metallic ping or looping wave. Two short, low-volume
  -- built-in tactile sounds are temporary feedback only until custom uploads are authorized.
  if not template then
   if key~="wood" and key~="thump" then return end
   template=Instance.new("Sound");template.SoundId=key=="wood" and "rbxasset://sounds/action_footsteps_plastic.mp3" or "rbxasset://sounds/action_jump_land.mp3"
  end
  local sound=template:Clone();sound.Name="DeepTrouble_"..key;sound.SoundGroup=instrument and self.music or self.fx;sound.PlaybackSpeed=math.clamp(speed,.55,1.85);sound.Volume=0;sound.Parent=SoundService;self.voices[sound]=true
  if template.Parent~=SoundService then template:Destroy()end
  local vol=volume*(instrument and .95 or .76);sound:Play();TweenService:Create(sound,TweenInfo.new(.018),{Volume=vol}):Play()
  local dur=length or (instrument and .83 or .76)
  task.delay(math.max(.04,dur-.18),function()if sound.Parent then TweenService:Create(sound,TweenInfo.new(.16),{Volume=0}):Play()end end)
  task.delay(dur+.04,function()self.voices[sound]=nil;if sound.Parent then sound:Destroy()end end);Debris:AddItem(sound,3)
 end
 if (delay or 0)>0 then task.delay(delay,fire)else fire()end
end
local function note(self,n,vol,delay,kind,length)
 local choices=kind=="piano" and {"piano-low","piano-mid","piano-high"} or {"guitar-low","guitar-mid","guitar-high"}
 local best=choices[1];for _,k in ipairs(choices)do if math.abs(roots[k]-n)<math.abs(roots[best]-n) then best=k end end
 play(self,best,2^((n-roots[best])/12),vol,delay,length)
end
local function beginCue(self,duration,priority)
 local now=os.clock();if not priority and now<self.priorityUntil then return false end
 stopVoices(self,true);self.quietUntil=now+duration;self.nextNote=math.max(self.nextNote,self.quietUntil)
 if priority then self.priorityUntil=self.quietUntil end
 return true
end
local function phrase(self,notes,beat,vol,kind)
 for i,n in ipairs(notes)do note(self,n,vol*(i==1 and 1 or .84),.065+(i-1)*beat,kind,beat-.045)end
end
function A.cue(self,k)
 local now=os.clock()
 if k=="react" or k=="few" or k=="duel" or k=="solo" or k=="dive" then return end
 if k=="stayChoice" or k=="escapeChoice" or k=="choice" then
  if now-self.lastInput<.35 or not beginCue(self,.39,false)then return end
  self.lastInput=now;play(self,"wood",.88,.19,.06)
 elseif k=="clock" then if beginCue(self,.42,false)then play(self,"wood",.94,.19,.06)end
 elseif k=="creak" then if beginCue(self,.68,false)then play(self,"creak",.80,.15,.06)end
 elseif k=="boom" then beginCue(self,1.18,true);play(self,"thump",.94,.42,.06)
 elseif k=="escape" then beginCue(self,.82,true);play(self,"bubble",1.04,.25,.06)
 elseif k=="bonus" then beginCue(self,1.25,true);phrase(self,{64,72},.40,.30,"guitar")
 elseif k=="win" then beginCue(self,2.1,true);phrase(self,{60,64,67,72},.39,.31,"piano")
 elseif k=="otherEscape" then if now>=self.quietUntil and beginCue(self,.56,false)then play(self,"bubble",.85,.12,.06)end end
end
function A.update(self,s,id)
 local dive=s.match..":"..s.round;local now=os.clock()
 if self.dive~=dive then self.dive=dive;self.step=0;self.stage=-1;self.clockKey="";self.event="";self.mode="";stopVoices(self,true);self.quietUntil=now+.38;self.priorityUntil=0 end
 local e=s.last and (dive..":"..s.last.depth..":"..tostring(s.last.imploded)) or "";local isNew=e~="" and e~=self.event
 -- Exactly one outcome cue; final result takes priority over the last resolution.
 if s.phase=="finished" and self.phase~="finished" then A.cue(self,"win")
 elseif isNew then
  local bonus=false;for _,b in ipairs(s.last.bonuses or {})do if b.id==id then bonus=true;break end end
  if bonus then A.cue(self,"bonus")
  elseif table.find(s.last.escaped,id) then A.cue(self,"escape")
  elseif s.last.imploded then A.cue(self,"boom")
  elseif #s.last.escaped>0 then A.cue(self,"otherEscape")end
 end
 if e~="" then self.event=e end
 if self.phase=="dive" and s.phase~="dive" and not isNew and s.phase~="finished"then stopVoices(self,true)end
 self.phase=s.phase
end
function A.frame(self,s,remain,id)
 if self.muted or s.phase~="dive"then A.stopMotor(self);return end
 local now=os.clock();local n=0;local me=nil
 for _,p in ipairs(s.players)do if p.status=="aboard"then n+=1 end;if p.id==id then me=p end end
 local party=me and me.status=="escaped"
 local progress=math.clamp(1-remain/math.max(.1,s.deadline-s.started),0,1)
 local depth=s.depth+progress*100
 local stage=depth>=650 and 4 or depth>=500 and 3 or depth>=350 and 2 or depth>=200 and 1 or 0
 local aboard=me and me.status=="aboard"
 local motor=self.motor
 if aboard and motor and motor.IsLoaded then
  local pressure=math.clamp((depth-100)/650,0,1)
  local kick=math.sin(math.pi*math.clamp(progress/.30,0,1))
  motor.PlaybackSpeed=1.02-pressure*.34+kick*.08
  motor.Volume=(.12+pressure*.05+kick*.07)*(now<self.priorityUntil and .38 or 1)
  if not motor.IsPlaying then motor:Play()end
 else
  A.stopMotor(self)
 end
 local motorKey=self.dive..":"..s.turn
 if aboard and motorKey~=self.motorTurn and progress<.40 then
  self.motorTurn=motorKey
  if now>=self.priorityUntil and beginCue(self,.75,false)then
   local sonar=self.templates.sonar
   if sonar and sonar.IsLoaded then
    play(self,"sonar",1-stage*.06,.20,.03,.90)
   else
    play(self,"bubble",.58,.12,.03)
    note(self,math.max(36,48-stage*3),.11,.08,"piano",.65)
   end
  end
 end
 local mode=party and "party" or n==1 and "solo" or (n<=4 or stage>=3) and "few" or "explore";local score=scores[mode]
 if self.mode~=mode then self.mode=mode;self.step=0;self.nextNote=math.max(self.quietUntil,now+.4)end
 local clockKey=self.dive..":"..s.turn
 if me and me.status=="aboard" and remain<=1.1 and self.clockKey~=clockKey then
  self.clockKey=clockKey;if not (s.ownChoice and s.ownChoice.choice) and now>=self.quietUntil then A.cue(self,"clock")end
 end
 if stage~=self.stage then local prior=self.stage;self.stage=stage;if me and me.status=="aboard" and prior>=0 and stage>=2 and stage>prior and remain>1.6 and now>=self.quietUntil then A.cue(self,"creak")end end
 if now<self.quietUntil or now<self.nextNote then return end
 local i=self.step%#score.notes;self.step+=1;local pitch=score.notes[i+1];self.nextNote=now+score.beat
 if pitch>0 then note(self,pitch-(party and 0 or stage>=3 and 12 or stage>=1 and 5 or 0),i%8==0 and .24 or .19,0,"guitar",score.beat*.76)end
end
return A
