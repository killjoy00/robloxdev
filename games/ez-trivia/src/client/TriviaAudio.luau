local SoundService=game:GetService("SoundService")
local Assets=require(game:GetService("ReplicatedStorage").Shared.TriviaAudioAssets)
local A={}
local enabled=true
local inLobby=false
local currentMusic=nil
local sounds={}
local volumes={theme=.12,intro=.23,tick=.16,correct=.30,wrong=.21,victory=.33,choose=.12,crowd=.18}
local group=Instance.new("SoundGroup");group.Name="EZTriviaAudio";group.Volume=1;group.Parent=SoundService
for name,id in pairs(Assets) do
    if type(id)=="string" and id:match("^%d+$") then
        local s=Instance.new("Sound");s.Name="EZTrivia_"..name;s.SoundId="rbxassetid://"..id
        s.Volume=volumes[name] or .2;s.SoundGroup=group;s.Looped=name=="theme" or name=="lounge";s.Parent=SoundService;sounds[name]=s
    end
end
function A.enabled() return enabled end
local function music()
    return inLobby and sounds.lounge and sounds.lounge.IsLoaded and sounds.lounge or sounds.theme
end
local function updateMusic()
    local desired=music()
    if currentMusic~=desired then if currentMusic then currentMusic:Stop() end;currentMusic=desired end
    if desired then
        desired.PlaybackSpeed=inLobby and desired==sounds.theme and .82 or 1
        desired.Volume=inLobby and .085 or .12
        if enabled and not desired.IsPlaying then desired:Play() elseif not enabled and desired.IsPlaying then desired:Stop() end
    end
end
if sounds.lounge then
    local lounge=sounds.lounge
    lounge.Loaded:Connect(function() if inLobby then updateMusic() end end)
    task.spawn(function()
        pcall(function() game:GetService("ContentProvider"):PreloadAsync({lounge}) end)
        if inLobby then updateMusic() end
    end)
end
function A.setLobby(value)
    if inLobby~=(value==true) then inLobby=value==true;updateMusic() end
end
-- Use the approved original crowd and chime assets at a low ambient level.
-- A local, short cue shares the mute group and never cuts off match sounds.
function A.ambient(name)
    if not enabled or not inLobby or not sounds[name] then return end
    local cue=sounds[name]:Clone();cue.Name="StudioAmbience";cue.Looped=false;cue.Volume=name=="crowd" and .055 or .045
    cue.PlaybackSpeed=name=="choose" and .87 or 1;cue.Parent=SoundService;cue:Play()
    game:GetService("Debris"):AddItem(cue,4)
end
function A.toggle()
    enabled=not enabled;group.Volume=enabled and 1 or 0;updateMusic();return enabled
end
function A.start() updateMusic() end
function A.play(name)
    if not enabled then return end
    local s=sounds[name]
    if s then s:Stop();s:Play() end
end
function A.buzzer(style)
    if not enabled then return end
    local s=sounds.choose
    if not s then return end
    s:Stop();s.PlaybackSpeed=style=="practiceBuzzer" and 1.32 or style=="teamBuzzer" and .78 or 1;s:Play()
    if style=="teamBuzzer" then
        task.delay(.15,function() if enabled and sounds.tick then sounds.tick:Stop();sounds.tick:Play() end end)
    end
end
return A
