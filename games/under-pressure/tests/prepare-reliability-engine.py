from pathlib import Path
import subprocess, json, re
root=Path("games/under-pressure")
pin="5f57b09ec6a5ace8c98389cbd56f247cd44dc3c3"
assert subprocess.check_output(["git","rev-parse","HEAD"],text=True).strip()!=pin # QA runner is distinct
def source(p):
    v=subprocess.check_output(["git","show",pin+":"+str(p)],text=True)
    return v
def quote(s):
    n=0
    while "]"+"="*n+"]" in s:n+=1
    return "["+"="*n+"[\n"+s+"]"+"="*n+"]"
modules={"Shared":["Rules","CrewSession","Routing","ProfileLedger","RoundAwards","MobileLayout","DiveMotion"],"GameClient":["GuideUI","HarborUI","LobbyUI","OutcomeScreen","Passage","ProgressionUI","RescueParty","SocialUI","ExteriorCamera","DestinationArt","DiveAudio","AudioAssets"],"GameServer":["HarborArt"]}
lines=['assert(game.PlaceId==111700655370661 and game.GameId==10780662763,"incorrect isolated engine target")','local rs=game:GetService("ReplicatedStorage")','local roots={Shared=rs:WaitForChild("Shared"),GameClient=game:GetService("StarterPlayer").StarterPlayerScripts.GameClient,GameServer=game:GetService("ServerScriptService").GameServer}','local function install(group,name,source) local parent=roots[group];local original=parent:FindFirstChild(name);assert(not original or original:IsA("ModuleScript"),"unexpected original "..name);local replacement=Instance.new("ModuleScript");replacement.Name=name;replacement.Source=source;if original then original.Parent=nil end;replacement.Parent=parent;assert(replacement.Source==source,"source mismatch "..name) end']
for group, names in modules.items():
    folder={"Shared":"shared","GameClient":"client","GameServer":"server"}[group]
    for name in names:lines.append("install("+json.dumps(group)+","+json.dumps(name)+","+quote(source(root/"src"/folder/(name+".luau")))+")")
lines.append('print("DT_CANDIDATE_MODULES_LOADED",'+json.dumps(pin)+')')
# Execute production transport tests with only require-path adaptation. Includes
# the exact six-dive solo test and policy regressions; no live store or teleport.
transport=source(root/"tests/transport.luau")
transport,n=re.subn(r'require\("\.\./src/shared/(\w+)"\)',r'require(rs.Shared:WaitForChild("\1"))',transport)
assert n>=7
lines.extend(["local function transportChecks()",transport,'end','transportChecks()','print("DT_CANDIDATE_SOLO_COMPLETE")'])
# Actual Instance-level UI exercise with original engine module APIs.
ui=source(root/"tests/mobile-phase-engine-qa.luau")
# Fixture checks the new menu arrangement and optional rescue panel.
lines.extend(['local function uiChecks()','local EXPECT_FIXED=true',ui,'end','local marker,results=uiChecks()','assert(marker=="DT_MOBILE_ENGINE_COMPLETE")'])
# Readiness and playback-state probe, not an audibility or device acceptance claim.
lines.append("""local Audio=require(roots.GameClient.DiveAudio)
local audio=Audio.new()
local motor,sonar=audio.templates.motor,audio.templates.sonar
assert(motor and sonar and motor.SoundId=="rbxassetid://95969832793553" and sonar.SoundId=="rbxassetid://139051964193701","approved asset mismatch")
local deadline=os.clock()+10
while (not motor.IsLoaded or not sonar.IsLoaded) and os.clock()<deadline do task.wait(.2)end
results.motor_loaded=motor.IsLoaded;results.sonar_loaded=sonar.IsLoaded
if motor.IsLoaded then
 local public={phase="dive",match=1,round=1,turn=1,depth=100,started=0,deadline=6.5,players={{id="1001",status="aboard"}}}
 Audio.update(audio,public,"1001");Audio.frame(audio,public,6,"1001")
 results.motor_playing=motor.IsPlaying;results.motor_speed_shallow=motor.PlaybackSpeed
 public.depth=500;public.turn=2;Audio.frame(audio,public,6,"1001")
 results.motor_speed_deep=motor.PlaybackSpeed
 Audio.mute(audio,true);results.motor_stopped_on_mute=not motor.IsPlaying
 Audio.mute(audio,false);public.players[1].status="escaped";Audio.frame(audio,public,6,"1001")
 results.motor_stopped_on_escape=not motor.IsPlaying
end
Audio.mute(audio,true)
print("DT_AUDIO_ENGINE",game:GetService("HttpService"):JSONEncode(results))
return "DT_CANDIDATE_ENGINE_COMPLETE",results""")
Path("candidate-engine.luau").write_text("\n".join(lines))
print("Candidate source bytes:",Path("candidate-engine.luau").stat().st_size)
