from pathlib import Path
import subprocess, json, re
root=Path("games/under-pressure")
pin="d83515f354b1865d10668a57fe4505fb5fb92254"
assert subprocess.check_output(["git","rev-parse","HEAD"],text=True).strip()!=pin # QA runner is distinct
def source(p):
    v=subprocess.check_output(["git","show",pin+":"+str(p)],text=True)
    return v
def quote(s):
    n=0
    while "]"+"="*n+"]" in s:n+=1
    return "["+"="*n+"[\n"+s+"]"+"="*n+"]"
modules={"Shared":["Rules","CrewSession","Routing","ProfileLedger","RoundAwards","MobileLayout"],"GameClient":["GuideUI","HarborUI","LobbyUI","OutcomeScreen","Passage","ProgressionUI","RescueParty","SocialUI"],"GameServer":["HarborArt"]}
lines=['assert(game.PlaceId==111700655370661 and game.GameId==10780662763,"incorrect isolated engine target")','local rs=game:GetService("ReplicatedStorage")','local roots={Shared=rs:WaitForChild("Shared"),GameClient=game:GetService("StarterPlayer").StarterPlayerScripts.GameClient,GameServer=game:GetService("ServerScriptService").GameServer}','local function install(group,name,source) local parent=roots[group];local original=parent:FindFirstChild(name);assert(original and original:IsA("ModuleScript"),"missing original "..name);local replacement=Instance.new("ModuleScript");replacement.Name=name;replacement.Source=source;original.Parent=nil;replacement.Parent=parent;assert(replacement.Source==source,"source mismatch "..name) end']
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
lines.extend(['local function uiChecks()','local EXPECT_FIXED=true',ui,'end','local marker,results=uiChecks()','assert(marker=="DT_MOBILE_ENGINE_COMPLETE")','return "DT_CANDIDATE_ENGINE_COMPLETE",results'])
Path("candidate-engine.luau").write_text("\n".join(lines))
print("Candidate source bytes:",Path("candidate-engine.luau").stat().st_size)
