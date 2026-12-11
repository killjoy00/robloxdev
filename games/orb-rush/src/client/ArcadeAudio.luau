-- Original score and sound design; IDs are owned by the existing Orb Rush creator.
-- Assets pending moderation or unavailable at runtime use local fallback sounds.
local SoundService=game:GetService("SoundService")
local Run=game:GetService("RunService")
local P=require(game:GetService("ReplicatedStorage").Shared.PresentationRules)
local Identity=require(game:GetService("ReplicatedStorage").Shared.IdentityRules)
local Audio={}
local IDs={lobby="122021305389817",match="111364284419693",rush="96938352210826",pickup="83915882074139",rare="127283280164557",bank="140620752603409",dash="77564714465712",countdown="122146017045762",event="77199587572860",finish="135798634976014"}
local ArenaIDs={stadium="85810469384278",sky="132422707501406",temple="80187525712380",reactor="101453022811097",frost="103111860781374",harbor="74086454293125"}
function Audio.create(gui)
    local state=nil
    local prefs={sound=true,music=true}
    local musicBus=Instance.new("SoundGroup"); musicBus.Name="OrbRushMusic"; musicBus.Volume=.52; musicBus.Parent=SoundService
    local effectsBus=Instance.new("SoundGroup"); effectsBus.Name="OrbRushEffects"; effectsBus.Volume=.72; effectsBus.Parent=SoundService
    local all={}
    local function sound(name,uri,volume,bus,loop)
        local s=Instance.new("Sound"); s.Name=name; s.SoundId=uri; s.Volume=volume; s.SoundGroup=bus
        s.Looped=loop==true; s.Parent=SoundService; table.insert(all,s); return s
    end
    local function original(id,volume,bus,loop) return sound("Orb Rush "..id,"rbxassetid://"..IDs[id],volume,bus,loop) end
    local ping="rbxasset://sounds/electronicpingshort.wav"
    local fallback={}
    local voices={}
    local cursors={}
    for _,id in ipairs({"pickup","rare","bank","dash","countdown","event","finish"}) do
        fallback[id]=sound("Orb Rush fallback "..id,id=="dash" and "rbxasset://sounds/action_jump.mp3" or ping,.40,effectsBus)
        voices[id]={}
        local n=(id=="pickup" or id=="rare") and 3 or 2
        for i=1,n do table.insert(voices[id],original(id,id=="pickup" and .58 or .72,effectsBus,false)) end
        cursors[id]=0
    end
    local tracks={lobby=original("lobby",0,musicBus,true),match=original("match",0,musicBus,true),rush=original("rush",0,musicBus,true)}
    local arenaTracks={}
    for id,asset in pairs(ArenaIDs) do arenaTracks[id]=sound("Orb Rush "..id.." arrangement","rbxassetid://"..asset,0,musicBus,true) end
    local fallbackMusic=sound("Orb Rush fallback motif",ping,.10,musicBus,false)
    local dead=false
    local duckUntil=0
    local phaseToken=0
    local function play(id,pitch)
        if dead or not prefs.sound or not voices[id] then return end
        local pool=voices[id]; cursors[id]=cursors[id]%#pool+1
        local s=pool[cursors[id]]
        if not s.IsLoaded then s=fallback[id] end
        s:Stop(); s.PlaybackSpeed=math.clamp(pitch or 1,.65,1.65); s:Play()
    end
    local function cue(id,notes)
        duckUntil=workspace:GetServerTimeNow()+.65
        if voices[id] and voices[id][1].IsLoaded then play(id); return end
        local token=phaseToken
        for i,n in ipairs(notes) do
            task.delay((i-1)*.10,function() if token==phaseToken then play(id,2^(n/12)) end end)
        end
    end
    task.spawn(function()
        pcall(function() game:GetService("ContentProvider"):PreloadAsync(all) end)
    end)
    local function stop(s) if s.IsPlaying then s:Stop() end; s.Volume=0 end
    local function track(s,target,dt,position,keepAlive)
        if not s.IsLoaded then return end
        if target>.002 or keepAlive then
            if not s.IsPlaying then
                if position and s.TimeLength>0 then s.TimePosition=position%s.TimeLength end
                s:Play()
            end
        end
        s.Volume+=(target-s.Volume)*P.smoothAlpha(dt,6)
        if target==0 and not keepAlive and s.Volume<.004 then stop(s) end
    end
    local nextBeat=0
    local fallbackStep=0
    local elapsed=0
    local nextSync=0
    local syncedRound=nil
    local syncedBase=nil
    local connection
    connection=Run.Heartbeat:Connect(function(dt)
        if not gui.Parent then
            dead=true; connection:Disconnect()
            for _,s in ipairs(all) do s:Destroy() end
            effectsBus:Destroy(); musicBus:Destroy(); return
        end
        elapsed+=dt
        if elapsed<.04 then return end
        local step=elapsed; elapsed=0
        local enabled=prefs.sound and prefs.music
        local playing=state and state.playing==true
        local phase=state and state.phase or "WAITING"
        if phase=="COUNTDOWN" and state and not state.inMatch then phase="WAITING" end
        local seconds=state and state.seconds or 90
        local lobbyMix,matchMix,rushMix=P.musicMix(phase,playing,seconds,enabled)
        local now=workspace:GetServerTimeNow()
        local event=state and state.eventName and state.eventName~="" and now<(state.eventUntil or 0)
        if enabled and playing then
            rushMix=Identity.musicPressure(seconds,event,state.vaultMoving==true)
            matchMix=seconds<=15 and .80 or (event and .90 or 1)
        end
        local active=enabled and state and (playing or phase=="COUNTDOWN" and state.inMatch)
        local position=active and playing and math.max(0,90-(state.endsAt-now)) or nil
        -- Start the stem at the base track's timeline, including when it is silent.
        track(tracks.lobby,lobbyMix*.58,step,nil,false)
        local chosen=state and arenaTracks[state.mapId]
        local base=chosen and chosen.IsLoaded and chosen or tracks.match
        -- Match stems share a timeline; do not pitch-shift one layer independently.
        local cfg=state and Identity.Config[state.mapId]
        local pitch=playing and cfg and cfg.pitch or 1
        if playing and seconds<=15 then pitch*=1.04 end
        base.PlaybackSpeed=pitch; tracks.rush.PlaybackSpeed=pitch
        for _,s in pairs(arenaTracks) do track(s,s==base and matchMix*.68 or 0,step,s==base and position or nil,s==base and active==true) end
        track(tracks.match,base==tracks.match and matchMix*.68 or 0,step,position,base==tracks.match and active==true)
        track(tracks.rush,rushMix*.65,step,base.IsPlaying and base.TimePosition or position,active==true)
        -- Countdown playback may have started before the round clock. Align
        -- both layers once to authoritative match elapsed time at GO.
        if active and playing and (state.round~=syncedRound or base~=syncedBase) and base.IsLoaded and base.TimeLength>0 then
            syncedRound=state.round; syncedBase=base
            base.TimePosition=(position or 0)%base.TimeLength
            if tracks.rush.IsLoaded and tracks.rush.TimeLength>0 then tracks.rush.TimePosition=(position or 0)%tracks.rush.TimeLength end
            nextSync=now+1
        end
        if active and now>=nextSync then
            nextSync=now+1
            if base.IsPlaying and tracks.rush.IsPlaying and tracks.rush.TimeLength>0 then
                local expected=base.TimePosition%tracks.rush.TimeLength
                local drift=math.abs(tracks.rush.TimePosition-expected)
                if math.min(drift,math.abs(tracks.rush.TimeLength-drift))>.15 then tracks.rush.TimePosition=expected end
            end
        end
        musicBus.Volume+=( (enabled and (now<duckUntil and .20 or .52) or 0)-musicBus.Volume)*P.smoothAlpha(step,8)
        local desired=active and base or tracks.lobby
        if enabled and not desired.IsLoaded and now>=nextBeat then
            nextBeat=now+(playing and seconds<=15 and .22 or (playing and event and .32 or (playing and .42 or .65)))
            fallbackStep=fallbackStep%8+1
            fallbackMusic.PlaybackSpeed=pitch*2^(({0,7,3,10,5,12,7,3})[fallbackStep]/12)
            fallbackMusic:Stop(); fallbackMusic:Play()
        end
    end)
    local self={}
    function self:update(snapshot,preferences)
        if not state or state.phase~=snapshot.phase or state.round~=snapshot.round then phaseToken+=1 end
        state=snapshot; prefs=preferences
        effectsBus.Volume=prefs.sound and .72 or 0
        if not prefs.sound then
            for _,pool in pairs(voices) do for _,s in ipairs(pool) do s:Stop() end end
            for _,s in pairs(fallback) do s:Stop() end
        end
        if not prefs.sound or not prefs.music then
            for _,s in pairs(tracks) do stop(s) end
            for _,s in pairs(arenaTracks) do stop(s) end
            fallbackMusic:Stop()
        end
    end
    self.play=play; self.cue=cue
    return self
end
return Audio
