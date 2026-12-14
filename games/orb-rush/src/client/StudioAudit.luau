-- Studio-only diagnostics for the actual shipped client and real local match.
-- No remote requests, fixtures, persistence, publishing, or gameplay mutations.
local Audit={}
function Audit.start(gui,stateEvent,fxEvent)
    local Run=game:GetService("RunService")
    if not Run:IsStudio() then return end
    local Http=game:GetService("HttpService")
    local UIS=game:GetService("UserInputService")
    local lastPhase,lastRound,latest=nil,nil,nil
    local counts={}
    local hotSample=false
    local function emit(tag,payload)
        print(tag.." "..Http:JSONEncode(payload))
    end
    local function visible(o)
        local n=o
        while n and n~=gui do
            if n:IsA("GuiObject") and not n.Visible then return false end
            n=n.Parent
        end
        return gui.Enabled
    end
    local function audit()
        local extent=gui.AbsoluteSize
        local origin=gui.AbsolutePosition
        local flags={}
        local textCount,buttonCount=0,0
        for _,o in ipairs(gui:GetDescendants()) do
            if o:IsA("GuiObject") and visible(o) then
                local size=o.AbsoluteSize
                local pos=o.AbsolutePosition-origin
                if o:IsA("TextButton") or o:IsA("ImageButton") then
                    buttonCount+=1
                    if size.X<44 or size.Y<44 then table.insert(flags,{kind="small-target",name=o.Name,w=size.X,h=size.Y}) end
                    if pos.X< -1 or pos.Y< -1 or pos.X+size.X>extent.X+1 or pos.Y+size.Y>extent.Y+1 then
                        table.insert(flags,{kind="offscreen-button",name=o.Name,x=pos.X,y=pos.Y,w=size.X,h=size.Y})
                    end
                end
                if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text~="" and o.TextTransparency<.99 then
                    textCount+=1
                    if not o.TextFits then table.insert(flags,{kind="text-fit",name=o.Name,text=string.sub(o.Text,1,100)}) end
                end
            end
        end
        emit("ORB_QA_UI",{phase=latest and latest.phase or "WAITING",map=latest and latest.mapName or "",width=extent.X,height=extent.Y,visibleText=textCount,buttons=buttonCount,flags=flags})
    end
    -- Camera-frustum and unobstructed-line presence, NOT rendered visual acceptance.
    local function presence()
        if not latest or not latest.playing then return end
        local camera=workspace.CurrentCamera
        local world=workspace:FindFirstChild("Orb Rush World")
        if not camera or not world then return end
        local char=game:GetService("Players").LocalPlayer.Character
        local ray=RaycastParams.new()
        ray.FilterType=Enum.RaycastFilterType.Exclude
        ray.FilterDescendantsInstances=char and {char} or {}
        local function check(pos,part)
            if typeof(pos)~="Vector3" then return {onscreen=false,clear=false} end
            local projected,on=camera:WorldToViewportPoint(pos)
            local hit=workspace:Raycast(camera.CFrame.Position,pos-camera.CFrame.Position,ray)
            local clear=not hit or (part and (hit.Instance==part or hit.Instance:IsDescendantOf(part))) or (hit.Position-pos).Magnitude<1.4
            return {onscreen=on and projected.Z>0,clear=clear==true}
        end
        local function count(parts)
            local out={total=0,onscreen=0,clear=0,visible=0}
            for _,part in ipairs(parts) do
                local c=check(part.Position,part); out.total+=1
                if c.onscreen then out.onscreen+=1 end
                if c.clear then out.clear+=1 end
                if c.onscreen and c.clear then out.visible+=1 end
            end
            return out
        end
        local orbs={}
        local orbFolder=world:FindFirstChild("Orbs")
        if orbFolder then for _,orb in ipairs(orbFolder:GetChildren()) do if orb:IsA("BasePart") then table.insert(orbs,orb) end end end
        local banks={}
        local maps=world:FindFirstChild("Maps")
        if maps then for _,part in ipairs(maps:GetDescendants()) do
            if part:IsA("BasePart") and part.Transparency<1 and (part.Name=="Bank beacon" or part.Name=="Vault floor") and (part.Position-(latest.vaultPos or Vector3.zero)).Magnitude<5 then table.insert(banks,part) end
        end end
        local landmarks={total=0,onscreen=0,clear=0,visible=0}
        for _,landmark in ipairs(latest.landmarks or {}) do
            local c=check(landmark.pos+Vector3.new(0,2.5,0)); landmarks.total+=1
            if c.onscreen then landmarks.onscreen+=1 end
            if c.clear then landmarks.clear+=1 end
            if c.onscreen and c.clear then landmarks.visible+=1 end
        end
        local effects=workspace:FindFirstChild("Local Orb Rush Effects")
        local glow=effects and effects:FindFirstChild("Hot bank glow")
        local hot=glow and glow:IsA("BasePart") and glow.Transparency<1 and check(glow.Position,glow) or {onscreen=false,clear=false}
        emit("ORB_QA_PRESENCE",{scope="camera projection + raycast only; NOT visual acceptance",round=latest.round,mode=latest.mode,bank=count(banks),orbs=count(orbs),landmarkAnchors=landmarks,hotGlow=hot,glowPresent=glow~=nil,viewport=tostring(camera.ViewportSize)})
    end
    local measuring=false
    local function frames()
        if measuring then return end
        measuring=true
        task.spawn(function()
            local list={}; local start=os.clock()
            while os.clock()-start<5 do table.insert(list,Run.RenderStepped:Wait()*1000) end
            table.sort(list)
            if #list>0 then
                emit("ORB_QA_FRAMES",{count=#list,medianMs=list[math.max(1,math.floor(#list*.5))],p95Ms=list[math.max(1,math.floor(#list*.95))],scope="Studio host only"})
            end
            measuring=false
        end)
    end
    stateEvent.OnClientEvent:Connect(function(s)
        latest=s
        if s.round~=lastRound then counts={}; lastRound=s.round; hotSample=false end
        local remaining=s.endsAt-workspace:GetServerTimeNow()
        if s.playing and remaining<=74 and remaining>71.5 and not hotSample then hotSample=true; task.delay(.15,presence) end
        if s.phase~=lastPhase then
            lastPhase=s.phase
            emit("ORB_QA_PHASE",{phase=s.phase,round=s.round,map=s.mapName,mode=s.mode,playing=s.playing,seconds=s.seconds,save=s.saveStatus,tutorial=s.tutorial,rank=s.rank,total=s.total})
            task.delay(.5,audit)
            if s.phase=="RESULTS" then
                local rows={}
                for _,r in ipairs(s.results) do
                    table.insert(rows,{bot=r.bot,rank=r.rank,points=r.points,collected=r.collected,largest=r.largest})
                end
                emit("ORB_QA_MATCH",{round=s.round,map=s.mapName,mode=s.mode,points=s.bank,results=rows,fx=counts,save=s.saveStatus})
            end
        end
        if s.carry<0 or s.carry>s.capacity or s.bank<0 then
            emit("ORB_QA_STATE_ERROR",{carry=s.carry,capacity=s.capacity,bank=s.bank,round=s.round})
        end
    end)
    fxEvent.OnClientEvent:Connect(function(kind,a,b,c,d,e,f,g)
        counts[kind]=(counts[kind] or 0)+1
        if kind=="bank" and f==true then
            counts.hotBank=(counts.hotBank or 0)+1
            emit("ORB_QA_HOT_DEPOSIT",{round=latest and latest.round,paid=a,raw=g,serverConfirmed=true})
        end
    end)
    UIS.InputBegan:Connect(function(input,used)
        if not used and input.KeyCode==Enum.KeyCode.F8 then audit(); presence(); frames() end
    end)
    print("ORB_QA_READY: F8 audits actual visible HUD and samples frame times; Studio local profiles do not save.")
end
return Audit
