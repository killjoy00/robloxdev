-- Sample actual server-visible avatar position over real platforms. Session
-- times never affect currency. This is a plausibility check, not full anti-cheat.
local RS=game:GetService("ReplicatedStorage")
local Layout=require(RS:WaitForChild("Shared"):WaitForChild("StarportLayout"))
local H={}
local states={}
function H.remove(player) states[player]=nil end
function H.sample(player,now)
    local char=player.Character;local hrp=char and char:FindFirstChild("HumanoidRootPart");local hum=char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health<=0 then states[player]=nil;return end
    local p=hrp.Position
    if p.Z<55 or p.Z>71 or p.X<-75 or p.X>14 then states[player]=nil;return end
    local st=states[player] or {};states[player]=st
    local old=st.pos
    if old and st.time and (p-old).Magnitude>math.max(8,30*(now-st.time)+3) then st.course=nil;st.padAt=nil end
    st.pos=p;st.time=now
    local pad=Layout.courseContact(p.X,p.Y,p.Z,math.abs(hrp.AssemblyLinearVelocity.Y)<6)
    if pad then
        local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={char}
        local hit=workspace:Raycast(p,Vector3.new(0,-9,0),params)
        if not hit or hit.Instance.Name~="Gravity pad "..pad or p.Y-hit.Position.Y>math.max(5,hum.HipHeight+hrp.Size.Y/2+2) then pad=nil end
    end
    if st.course and pad and pad>st.course.index and st.padAt and now-st.padAt<.18 then st.course=nil;return end
    if st.course and not pad and hum.FloorMaterial~=Enum.Material.Air then st.floor=st.floor or now else st.floor=nil end
    local next,event,elapsed=Layout.courseStep(st.course,pad,now,st.floor and now-st.floor>.25)
    st.course=next
    if event=="start" or event=="checkpoint" then st.padAt=now end
    if event=="finish" and elapsed>=2 and elapsed<=Layout.CourseLimit then return math.floor(elapsed*1000+.5) end
end
return H
