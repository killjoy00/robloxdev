local SoundService=game:GetService("SoundService")
local Assets=require(game:GetService("ReplicatedStorage").Shared.TriviaAudioAssets)
local A={}
local enabled=true
local sounds={}
local volumes={theme=.12,intro=.23,tick=.16,correct=.30,wrong=.21,victory=.33,choose=.12,crowd=.18}
local group=Instance.new("SoundGroup");group.Name="EZTriviaAudio";group.Volume=1;group.Parent=SoundService
for name,id in pairs(Assets) do
    if type(id)=="string" and id:match("^%d+$") then
        local s=Instance.new("Sound");s.Name="EZTrivia_"..name;s.SoundId="rbxassetid://"..id
        s.Volume=volumes[name] or .2;s.SoundGroup=group;s.Looped=name=="theme";s.Parent=SoundService;sounds[name]=s
    end
end
function A.enabled() return enabled end
function A.toggle()
    enabled=not enabled;group.Volume=enabled and 1 or 0
    if sounds.theme then
        if enabled then sounds.theme:Play() else sounds.theme:Stop() end
    end
    return enabled
end
function A.start()
    if enabled and sounds.theme and not sounds.theme.IsPlaying then sounds.theme:Play() end
end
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
