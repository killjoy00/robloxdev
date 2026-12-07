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
        if s.round~=lastRound then counts={}; lastRound=s.round end
        if s.phase~=lastPhase then
            lastPhase=s.phase
            emit("ORB_QA_PHASE",{phase=s.phase,round=s.round,map=s.mapName,playing=s.playing,seconds=s.seconds,save=s.saveStatus,tutorial=s.tutorial,rank=s.rank,total=s.total})
            task.delay(.5,audit)
            if s.phase=="RESULTS" then
                local rows={}
                for _,r in ipairs(s.results) do
                    table.insert(rows,{bot=r.bot,rank=r.rank,points=r.points,collected=r.collected,largest=r.largest})
                end
                emit("ORB_QA_MATCH",{round=s.round,map=s.mapName,points=s.bank,results=rows,fx=counts,save=s.saveStatus})
            end
        end
        if s.carry<0 or s.carry>s.capacity or s.bank<0 then
            emit("ORB_QA_STATE_ERROR",{carry=s.carry,capacity=s.capacity,bank=s.bank,round=s.round})
        end
    end)
    fxEvent.OnClientEvent:Connect(function(kind)
        counts[kind]=(counts[kind] or 0)+1
    end)
    UIS.InputBegan:Connect(function(input,used)
        if not used and input.KeyCode==Enum.KeyCode.F8 then audit(); frames() end
    end)
    print("ORB_QA_READY: F8 audits actual visible HUD and samples frame times; Studio local profiles do not save.")
end
return Audit
