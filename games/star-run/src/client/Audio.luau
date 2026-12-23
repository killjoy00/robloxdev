-- Client-local, bounded audio mixer. Never modifies the run or its RNG.
local SoundService=game:GetService("SoundService")
local ContentProvider=game:GetService("ContentProvider")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan=require(Shared:WaitForChild("AudioPlan"))
local Assets=require(Shared:WaitForChild("AudioAssets"))
local Audio={}
local function new(class,parent,name)
    local i=Instance.new(class); i.Name=name; i.Parent=parent; return i
end
function Audio.new()
    local self={state=Plan.new(),clock=0,musicLevel=2,effectsLevel=3,last={},pools={},music={},run=nil,ready=false,loadErrors=0}
    local folder=new("Folder",SoundService,"StarRunAudio")
    self.folder=folder
    self.musicGroup=new("SoundGroup",SoundService,"StarRunMusic"); self.musicGroup.Volume=.65
    self.effectsGroup=new("SoundGroup",SoundService,"StarRunEffects"); self.effectsGroup.Volume=1
    local preload={}
    local keys=table.clone(Plan.Keys)
    for _,key in ipairs(Plan.SectorKeys) do table.insert(keys,key) end
    for _,key in ipairs(keys) do
        local id=Assets[key]
        if id then
            if key=="cruise" or key=="boss" or table.find(Plan.SectorKeys,key) then
                local sound=new("Sound",folder,key)
                sound.SoundId="rbxassetid://"..id; sound.Looped=true; sound.Volume=0; sound.SoundGroup=self.musicGroup
                self.music[key]=sound; table.insert(preload,sound)
            elseif key=="engine" then
                local sound=new("Sound",folder,key); sound.SoundId="rbxassetid://"..id; sound.Looped=true; sound.Volume=0; sound.SoundGroup=self.effectsGroup
                self.engine=sound; table.insert(preload,sound)
            else
                self.pools[key]={}
                for i=1,((key=="pulse" or key=="seeker" or key=="explosion" or key=="hit") and 3 or 2) do
                    local sound=new("Sound",folder,key..i); sound.SoundId="rbxassetid://"..id; sound.SoundGroup=self.effectsGroup; sound.Volume=0
                    table.insert(self.pools[key],{sound=sound,priority=0,started=-100})
                    if i==1 then table.insert(preload,sound) end
                end
            end
        end
    end
    task.spawn(function()
        for _,sound in ipairs(preload) do
            local ok=pcall(function() ContentProvider:PreloadAsync({sound}) end)
            if not ok or not sound.IsLoaded then self.loadErrors+=1 end
        end
        self.ready=true
    end)
    return self
end
local volumes={0,.32,.65,1}
local names={"OFF","LOW","MED","HIGH"}
function Audio.setLevel(self,channel,level)
    if type(level)~="number" or level<0 or level>3 or level%1~=0 then return end
    if channel=="music" then self.musicLevel=level;self.musicGroup.Volume=volumes[level+1]
    elseif channel=="effects" then self.effectsLevel=level;self.effectsGroup.Volume=volumes[level+1] end
end
function Audio.cycle(self,channel)
    if channel=="music" then self.musicLevel=(self.musicLevel+1)%4; self.musicGroup.Volume=volumes[self.musicLevel+1]
    else
        self.effectsLevel=(self.effectsLevel+1)%4; self.effectsGroup.Volume=volumes[self.effectsLevel+1]
        if self.effectsLevel==0 then
            for _,pool in pairs(self.pools) do for _,v in ipairs(pool) do v.sound:Stop() end end
            if self.engine then self.engine:Stop() end
        end
    end
end
function Audio.label(self,channel)
    return names[(channel=="music" and self.musicLevel or self.effectsLevel)+1]
end
function Audio.play(self,event)
    if self.effectsLevel==0 then return end
    local key=event.key
    local pool=self.pools[key]
    if not pool or not pool[1].sound.IsLoaded then key=Plan.Fallback[key];pool=key and self.pools[key] end
    if not pool then return end
    local tag=event.group..":"..key
    local gap=event.group=="weapon" and .14 or (event.group=="destruction" and .10 or .18)
    if self.clock-(self.last[tag] or -100)<gap then return end
    local slot=nil
    for _,v in ipairs(pool) do if not v.sound.IsPlaying then slot=v; break end end
    if not slot then
        for _,v in ipairs(pool) do
            if v.priority<event.priority and (not slot or v.started<slot.started) then slot=v end
        end
    end
    if not slot then return end
    local active,evict=0,nil
    for _,voices in pairs(self.pools) do
        for _,v in ipairs(voices) do
            if v.sound.IsPlaying then
                active+=1
                if v.priority<event.priority and (not evict or v.priority<evict.priority or (v.priority==evict.priority and v.started<evict.started)) then evict=v end
            end
        end
    end
    if active>=Plan.VoiceCap and not slot.sound.IsPlaying then
        if not evict then return end
        evict.sound:Stop()
    end
    -- The preload of one instance warms the same underlying asset for the pool.
    if not slot.sound.IsLoaded and not pool[1].sound.IsLoaded then return end
    local sound=slot.sound
    -- Small pitch changes keep repeated shots and explosions from droning.
    local vary=(event.group=="weapon" or event.group=="destruction") and .94+math.random()*.12 or 1
    sound:Stop(); sound.TimePosition=0; sound.PlaybackSpeed=math.clamp(event.pitch*vary,.5,2)
    local gain=event.gain
    if event.group=="weapon" and self.clock<(self.duckUntil or 0) then gain*=.52 end
    if event.priority>=4 then self.duckUntil=math.max(self.duckUntil or 0,self.clock+(event.priority>=5 and .8 or .42)) end
    sound.Volume=math.clamp(gain,0,1)
    slot.priority=event.priority; slot.started=self.clock; self.last[tag]=self.clock
    sound:Play()
end
function Audio.observe(self,r)
    -- The charge-up cuts off the moment the beam fires or is stopped.
    local old=self.run
    if old and (old.beam or 0)>0 and not (r and (r.beam or 0)>0) then
        for _,v in ipairs(self.pools.warning or {}) do v.sound:Stop() end
    end
    self.run=r
    for _,event in ipairs(Plan.events(self.state,r,self.clock)) do Audio.play(self,event) end
end
function Audio.tick(self,dt)
    self.clock+=dt
    local cruise,boss=Plan.mix(self.run)
    if self.clock<(self.duckUntil or 0) then cruise*=.74;boss*=.74 end
    local engine=self.engine
    if engine then
        local target=self.effectsLevel>0 and (self.portAmbient and .022 or Plan.engineGain(self.run)) or 0
        if self.clock<(self.duckUntil or 0) then target*=.45 end
        if target>0 and engine.IsLoaded and not engine.IsPlaying then engine:Play() end
        engine.Volume+=(target-engine.Volume)*(1-math.exp(-dt*4))
        engine.PlaybackSpeed=target>.05 and 1.12 or .94
        if target==0 and engine.Volume<.003 and engine.IsPlaying then engine:Stop() end
    end
    local key=Plan.musicKey(self.run)
    if not self.music[key] or not self.music[key].IsLoaded then key="cruise" end
    local target={[key]=cruise,boss=boss}
    -- Only current and fading tracks play. Never synchronize unrelated scores.
    -- Cruise and boss have the same tempo and length, so switching keeps the beat.
    for id,sound in pairs(self.music) do
        local want=self.musicLevel>0 and (target[id] or 0) or 0
        if want>0 and sound.IsLoaded and not sound.IsPlaying then
            local other=(id=="cruise" or id=="boss") and self.music[id=="cruise" and "boss" or "cruise"]
            if other and other.IsPlaying and sound.TimeLength>0 then sound.TimePosition=other.TimePosition%sound.TimeLength
            elseif id=="boss" then sound.TimePosition=0 end
            sound:Play()
        end
        sound.Volume+=(want-sound.Volume)*(1-math.exp(-dt*2.4))
        if want==0 and sound.Volume<.005 and sound.IsPlaying then sound:Pause() end
    end
end
return Audio
