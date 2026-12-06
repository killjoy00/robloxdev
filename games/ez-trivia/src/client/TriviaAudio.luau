-- Bounded, phase-aware mixer for the nine existing approved audio assets.
local SoundService=game:GetService("SoundService")
local Content=game:GetService("ContentProvider")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local Shared=game:GetService("ReplicatedStorage").Shared
local Assets=require(Shared.TriviaAudioAssets)
local Plan=require(Shared.AudioPlan)
local A={}
local enabled=true
local inLobby=false
local context=""
local generation=0
local sounds,voices,last,seen={},{},{},{}
local master=Instance.new("SoundGroup");master.Name="EZTriviaAudio";master.Volume=1;master.Parent=SoundService
local musicBus=Instance.new("SoundGroup");musicBus.Name="Music";musicBus.Parent=master
local fxBus=Instance.new("SoundGroup");fxBus.Name="Effects";fxBus.Parent=master
local currentMusic=nil
local musicTween=nil
local musicTarget=nil
local duckUntil=0
for name,id in pairs(Assets) do
    if type(id)=="string" and id:match("^%d+$") then
        local s=Instance.new("Sound");s.Name="EZTrivia_"..name;s.SoundId="rbxassetid://"..id
        s.Looped=name=="theme" or name=="lounge";s.Volume=s.Looped and 0 or 1
        s.SoundGroup=s.Looped and musicBus or fxBus;s.Parent=SoundService;sounds[name]=s
    end
end
local function setMusicVolume(target)
    if not currentMusic or musicTarget==target then return end
    musicTarget=target
    if musicTween then musicTween:Cancel() end
    musicTween=Tween:Create(currentMusic,TweenInfo.new(Plan.music.fade,Enum.EasingStyle.Sine),{Volume=target});musicTween:Play()
end
local function music()
    return inLobby and sounds.lounge and sounds.lounge.IsLoaded and sounds.lounge or sounds.theme
end
local function updateMusic()
    local desired=music()
    if currentMusic~=desired then
        if musicTween then musicTween:Cancel();musicTween=nil end
        if currentMusic then currentMusic:Stop() end
        currentMusic=desired;musicTarget=nil
        if currentMusic then currentMusic.Volume=0 end
    end
    if not currentMusic then return end
    currentMusic.PlaybackSpeed=inLobby and currentMusic==sounds.theme and .82 or 1
    if enabled then
        if not currentMusic.IsPlaying then currentMusic:Play() end
        setMusicVolume(os.clock()<duckUntil and Plan.music.duck or inLobby and Plan.music.lobby or Plan.music.arena)
    else currentMusic:Stop();musicTarget=nil end
end
local function removeVoice(sound)
    for i=#voices,1,-1 do if voices[i].sound==sound then table.remove(voices,i);break end end
    if sound.Parent then sound:Destroy() end
end
local function clearVoices()
    local old=voices;voices={}
    for _,v in ipairs(old) do if v.sound.Parent then v.sound:Destroy() end end
end
local function playLayer(layer,priority,token)
    if not enabled or token~=generation then return end
    local asset=sounds[layer[1]]
    if not asset then return end
    -- Clean ended/debris-destroyed voices; never grow an unbounded sound pool.
    for i=#voices,1,-1 do if not voices[i].sound.Parent then table.remove(voices,i) end end
    if #voices>=Plan.maxVoices then
        local victim=1
        for i=2,#voices do if voices[i].priority<voices[victim].priority then victim=i end end
        if voices[victim].priority>priority then return end
        removeVoice(voices[victim].sound)
    end
    local s=asset:Clone();s.Name="EZTriviaCue_"..layer[1];s.Looped=false;s.Volume=layer[3];s.PlaybackSpeed=layer[4]
    s.SoundGroup=fxBus;s.Parent=SoundService
    table.insert(voices,{sound=s,priority=priority})
    s.Ended:Connect(function() removeVoice(s) end)
    Debris:AddItem(s,6);s:Play()
end
local function emit(name,recipe,key)
    if not enabled or not recipe then return end
    local now=os.clock()
    if key and seen[key] then return end
    if last[name] and now-last[name]<recipe.gap then return end
    last[name]=now
    if key then seen[key]=true end
    local token=generation
    if recipe.duck then
        duckUntil=math.max(duckUntil,now+recipe.duck);updateMusic()
        task.delay(recipe.duck+.02,function() if token==generation then updateMusic() end end)
    end
    for _,layer in ipairs(recipe.layers) do
        if layer[2]==0 then playLayer(layer,recipe.priority,token)
        else task.delay(layer[2],function() playLayer(layer,recipe.priority,token) end) end
    end
end
task.spawn(function()
    local preload={}
    for _,s in pairs(sounds) do table.insert(preload,s) end
    pcall(function() Content:PreloadAsync(preload) end)
    updateMusic()
end)
if sounds.lounge then sounds.lounge.Loaded:Connect(updateMusic) end
function A.enabled() return enabled end
function A.setLobby(value)
    if inLobby~=(value==true) then inLobby=value==true;updateMusic() end
end
function A.phase(key)
    if context==key then return end
    context=key;generation+=1;table.clear(last);table.clear(seen)
    clearVoices();duckUntil=0;updateMusic()
end
function A.toggle()
    enabled=not enabled;generation+=1;clearVoices();duckUntil=0
    master.Volume=enabled and 1 or 0
    updateMusic();return enabled
end
function A.start() updateMusic() end
function A.event(name,key) emit(name,Plan.cues[name],key) end
function A.play(name)
    A.event(name=="intro" and "ready" or name=="tick" and "tick3" or name)
end
function A.buzzer(style) emit("buzzer",Plan.buzzer(style)) end
function A.timer(second) local name=Plan.timer(second);if name then A.event(name) end end
function A.result(selection,correct,streak,eliminated,swing,key)
    A.event(Plan.reveal(selection,correct,streak,eliminated,swing),key)
end
function A.ambient(name)
    if not inLobby then return end
    emit("ambient",{priority=0,gap=2,layers={{name,0,.06,.92}}})
end
return A
