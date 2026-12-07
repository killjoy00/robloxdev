local SoundService=game:GetService("SoundService")
local Audio={}
function Audio.create(gui)
    local state=nil
    local prefs={sound=true,music=true}
    local soundOn=true
-- Original adaptive arcade motif using local Roblox sound samples, no external
-- asset permissions or unverified paid music. Separate effects and music buses.
local musicBus=Instance.new("SoundGroup"); musicBus.Name="OrbRushMusic"; musicBus.Volume=.38; musicBus.Parent=SoundService
local effectsBus=Instance.new("SoundGroup"); effectsBus.Name="OrbRushEffects"; effectsBus.Volume=.8; effectsBus.Parent=SoundService
local function makeSound(name,path,volume,bus)
    local s=Instance.new("Sound"); s.Name=name; s.SoundId=path; s.Volume=volume; s.SoundGroup=bus or effectsBus; s.Parent=SoundService; return s
end
local ping="rbxasset://sounds/electronicpingshort.wav"
local audio={
    pickup=makeSound("Orb pickup",ping,.42),
    bank=makeSound("Bank chime",ping,.65),
    dash=makeSound("Dash","rbxasset://sounds/action_jump.mp3",.30),
    countdown=makeSound("Countdown",ping,.44),
    event=makeSound("Event chime",ping,.55),
    finish=makeSound("Victory chime",ping,.65),
    bass=makeSound("Arcade bass",ping,.14,musicBus),
    melody=makeSound("Arcade melody",ping,.11,musicBus),
    percussion=makeSound("Arcade percussion","rbxasset://sounds/action_footsteps_plastic.mp3",.08,musicBus),
}
local function play(id,pitch)
    local s=audio[id]
    if soundOn and s then s.PlaybackSpeed=pitch or 1; s:Stop(); s:Play() end
end
local duckUntil=0
local function cue(id,notes)
    duckUntil=workspace:GetServerTimeNow()+.65
    for i,n in ipairs(notes) do
        task.delay((i-1)*.10,function() play(id,2^(n/12)) end)
    end
end
task.spawn(function()
    local sounds={}; for _,s in pairs(audio) do table.insert(sounds,s) end
    pcall(function() game:GetService("ContentProvider"):PreloadAsync(sounds) end)
end)
local beatIndex=0
local bassLine={-12,-12,-9,-9,-5,-5,-7,-7}
local motifs={stadium={0,7,3,10,5,12,7,3},sky={0,12,7,14,9,16,12,7},temple={0,3,5,7,10,7,5,3},reactor={0,0,6,7,3,0,10,6},frost={0,7,12,16,14,12,7,5},harbor={0,4,7,9,12,9,7,4}}
task.spawn(function()
    while gui.Parent do
        if state and state.playing and prefs.music and prefs.sound then
            beatIndex+=1
            local step=(beatIndex-1)%16+1
            local rushed=state.seconds<=30
            local final=state.seconds<=10
            musicBus.Volume=soundOn and (workspace:GetServerTimeNow()<duckUntil and .13 or (final and .47 or .38)) or 0
            if step%2==1 then play("bass",2^(bassLine[(math.floor((step-1)/2)%8)+1]/12)) end
            local motif=motifs[state.mapId] or motifs.stadium
            if rushed or step%4~=0 then play("melody",2^((motif[(step-1)%#motif+1]+(step>8 and 2 or 0))/12)) end
            if rushed and step%2==0 then play("percussion",final and 1.4 or 1.1) end
            task.wait(final and .18 or (rushed and .26 or .37))
        else
            beatIndex=0; task.wait(.3)
        end
    end
end)
    local self={}
    function self:update(snapshot,preferences)
        local old=prefs
        state=snapshot; prefs=preferences; soundOn=prefs.sound
        effectsBus.Volume=soundOn and .8 or 0
        if old.sound~=prefs.sound or old.music~=prefs.music then musicBus.Volume=soundOn and prefs.music and .38 or 0 end
        if not soundOn then for _,snd in pairs(audio) do snd:Stop() end end
        if not prefs.music then for _,id in ipairs({"bass","melody","percussion"}) do audio[id]:Stop() end end
    end
    self.play=play; self.cue=cue
    return self
end
return Audio
