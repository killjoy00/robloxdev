-- Same acoustic arrangement and original foley as the standalone game.
-- AudioAssets is populated only from verified, game-scoped upload receipts.
local SoundService=game:GetService("SoundService")
local ContentProvider=game:GetService("ContentProvider")
local TweenService=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local IDs=require(script.Parent:WaitForChild("AudioAssets"))
local A={}
local roots={["guitar-low"]=48,["guitar-mid"]=60,["guitar-high"]=67,["piano-low"]=48,["piano-mid"]=60,["piano-high"]=72}
local scores={
 explore={beat=.39,melody={60,64,67,0,69,67,64,0,62,65,69,0,67,65,62,0,60,64,67,0,71,69,67,0,65,64,62,0,64,67,60,0},chords={{48,55,64},{50,57,65},{48,55,64},{43,50,62}}},
 few={beat=.32,melody={57,60,64,0,65,64,60,0,55,59,62,0,64,62,59,0,57,60,64,0,67,65,64,0,62,60,57,0,59,62,55,0},chords={{45,52,60},{43,50,59},{45,52,60},{43,50,62}}},
 solo={beat=.29,melody={57,0,60,64,0,60,55,0,59,62,0,59,53,0,57,60,0,57,55,0,59,62,0,59,57,0,60,64,0,62,57,0},chords={{45,52,60},{43,50,59},{41,48,57},{43,50,59}}},
 party={beat=.43,melody={60,64,67,0,72,69,67,0,65,69,72,0,67,65,64,0,60,64,67,0,74,72,69,0,67,64,62,0,64,67,60,0},chords={{48,55,64},{53,60,69},{48,55,64},{43,50,62}}}
}
local function group(name,volume)
 local g=Instance.new("SoundGroup");g.Name=name;g.Volume=volume;g.Parent=SoundService
 local eq=Instance.new("EqualizerSoundEffect");eq.HighGain=-20;eq.MidGain=-3;eq.LowGain=0;eq.Parent=g
 return g
end
function A.new()
 local self={muted=false,music=group("DeepTroubleAcousticMusic",.57),fx=group("DeepTroubleGentleFX",.64),step=0,nextNote=0,mode="",dive="",event="",phase="",few="",stage=-1,clock=-1,message=0,voices={},templates={},generation=0}
 local preload={}
 for k,id in pairs(IDs)do
  if type(id)=="string" and string.match(id,"^%d+$") then
   local t=Instance.new("Sound");t.Name="Acoustic_"..k;t.SoundId="rbxassetid://"..id;t.Parent=SoundService;self.templates[k]=t;table.insert(preload,t)
  end
 end
 task.spawn(function()local ok,err=pcall(function()ContentProvider:PreloadAsync(preload)end);if not ok then warn("Under Pressure acoustic preload failed",err)end end)
 if #preload<10 then warn("Under Pressure acoustic asset upload not complete; no electronic music fallback")end
 return self
end
function A.mute(self,muted)
 self.muted=muted;self.music.Volume=muted and 0 or .57;self.fx.Volume=muted and 0 or .64
 if muted then self.generation+=1;for sound in pairs(self.voices)do sound:Stop();sound:Destroy()end;table.clear(self.voices)end
end
local function play(self,key,speed,volume,delay,length)
 if self.muted then return end
 local gen=self.generation
 local function fire()
  if self.muted or self.generation~=gen then return end
  local template=self.templates[key];local instrument=roots[key]~=nil
  -- Missing assets never substitute a metallic ping or looping wave. Two short, low-volume
  -- built-in tactile sounds are temporary feedback only until custom uploads are authorized.
  if not template then
   if key~="wood" and key~="thump" then return end
   template=Instance.new("Sound");template.SoundId=key=="wood" and "rbxasset://sounds/action_footsteps_plastic.mp3" or "rbxasset://sounds/action_jump_land.mp3"
  end
  local sound=template:Clone();sound.Name="DeepTrouble_"..key;sound.SoundGroup=instrument and self.music or self.fx;sound.PlaybackSpeed=math.clamp(speed,.55,1.85);sound.Volume=0;sound.Parent=SoundService;self.voices[sound]=true
  if template.Parent~=SoundService then template:Destroy()end
  local vol=volume*(instrument and 1.1 or .82);sound:Play();TweenService:Create(sound,TweenInfo.new(.018),{Volume=vol}):Play()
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
local function phrase(self,notes,beat,vol,kind)for i,n in ipairs(notes)do note(self,n,vol*(i==1 and 1 or .84),(i-1)*beat,kind,.74)end end
function A.cue(self,k)
 if k=="boom" then play(self,"thump",.94,.48);play(self,"bubble",.66,.20,.19);note(self,45,.25,.09,"piano",.78);note(self,53,.18,.37,"guitar",.48)
 elseif k=="escape" then play(self,"bubble",1.09,.28);phrase(self,{64,67,72},.105,.28,"piano")
 elseif k=="bonus" then phrase(self,{72,76,79},.14,.28,"guitar")
 elseif k=="few" then phrase(self,{64,67,69},.16,.23,"guitar")
 elseif k=="duel" then phrase(self,{60,63,67},.18,.23,"piano")
 elseif k=="solo" then phrase(self,{67,65,64,60},.20,.25,"guitar")
 elseif k=="win" then phrase(self,{60,64,67,72,76,79},.14,.34,"piano");note(self,48,.29,0,"guitar",1.3);note(self,55,.23,.44,"guitar",1.05)
 elseif k=="escapeChoice" then play(self,"bubble",1.07,.19)
 elseif k=="stayChoice" then play(self,"wood",.94,.18);note(self,57,.20,.04,"guitar",.4)
 elseif k=="react" then play(self,"bubble",1.19,.12)
 elseif k=="dive" then phrase(self,{55,60,64,67},.15,.24,"guitar");note(self,48,.21,0,"piano",1.05)
 end
end
function A.update(self,s,id)
 local dive=s.match..":"..s.round
 if self.dive~=dive then self.dive=dive;self.step=0;self.few="";self.stage=-1;self.clock=-1;self.event="";self.mode=""end
 local e=s.last and (dive..":"..s.last.depth..":"..tostring(s.last.imploded)) or ""
 if e~="" and e~=self.event then self.event=e;if s.last.imploded then A.cue(self,"boom")elseif #s.last.escaped>0 then A.cue(self,"escape")end;for _,b in ipairs(s.last.bonuses or {})do if b.id==id then A.cue(self,"bonus");break end end end
 if self.phase~=s.phase then self.phase=s.phase;if s.phase=="dive" and s.turn==1 then A.cue(self,"dive")elseif s.phase=="finished" then A.cue(self,"win")end end
 local n=0;local party=false;for _,p in ipairs(s.players)do if p.status=="aboard" then n+=1 end;if p.id==id and p.status=="escaped"then party=true end end
 local few=s.phase=="dive" and not party and n>=1 and n<=4 and dive..":"..n or ""
 if few~="" and few~=self.few then A.cue(self,n==1 and "solo" or n==2 and "duel" or "few")end;self.few=few
 local m=s.messages and s.messages[#s.messages];if m and m.id~=self.message then self.message=m.id;if m.player~=id and (m.code=="wave" or m.code=="dance" or m.code=="heart" or m.code=="laugh")then A.cue(self,"react")end end
end
function A.frame(self,s,remain,id)
 if self.muted or s.phase~="dive" then return end
 local now=os.clock();local depth=s.depth+math.clamp(1-remain/math.max(.1,s.deadline-s.started),0,1)*100;local stage=depth>=650 and 4 or depth>=500 and 3 or depth>=350 and 2 or depth>=200 and 1 or 0
 local n=0;local party=false;for _,p in ipairs(s.players)do if p.status=="aboard" then n+=1 end;if p.id==id and p.status=="escaped"then party=true end end
 if not party then
  if stage~=self.stage then self.stage=stage;if stage>0 then play(self,"creak",.8+stage*.055,.12+stage*.023);if stage>=2 then play(self,"wood",.78,.09,.14)end;if stage>=3 then play(self,"bubble",.77,.11,.23)end end end
  local clock=remain<1.45 and math.ceil(remain/.52) or -1;if clock>=0 and clock~=self.clock then self.clock=clock;play(self,"wood",clock==1 and 1.08 or .95,.17)elseif clock<0 then self.clock=-1 end
 end
 local mode=party and "party" or n==1 and "solo" or (n<=4 or stage>=3) and "few" or "explore";local score=scores[mode]
 if self.mode~=mode then self.mode=mode;self.step=0;self.nextNote=now+.075 end
 if now<self.nextNote then return end
 local i=self.step%#score.melody;self.step+=1;local bar=math.floor(i/8)+1;local beat=i%8;local chord=score.chords[bar];self.nextNote=now+score.beat*(beat%2==0 and 1.08 or .92)
 if score.melody[i+1]>0 then note(self,score.melody[i+1],beat==0 and .32 or beat==4 and .27 or .23,0,(beat==2 or beat==6) and "guitar" or "piano",beat==4 and .96 or .67)end
 if beat==0 then note(self,chord[1],.30,0,"guitar",1.36)end
 if beat==3 or beat==6 then note(self,chord[2],.18,.025,"guitar",.78);note(self,chord[3],.12,.073,"guitar",.70)end
 if beat==4 then note(self,chord[1]+7,.20,0,"guitar",.85)end
end
return A
