-- Local camera feedback and spectating. Never changes authoritative player motion.
local Players=game:GetService("Players")
local Scene={}
function Scene.create(player,bots)
    local self={dashUntil=0,bankUntil=0,enabled=true,watching=false,index=0,camera=nil,baseFov=nil}
    function self:restore()
        self.watching=false; self.index=0
        local cam=workspace.CurrentCamera
        local char=player.Character; local hum=char and char:FindFirstChildOfClass("Humanoid")
        if cam and cam.CameraType==Enum.CameraType.Custom and hum then cam.CameraSubject=hum end
    end
    function self:target(rows)
        local targets={}
        for _,row in ipairs(rows or {}) do
            local model
            if row.bot then model=bots:FindFirstChild(row.name)
            else local p=Players:GetPlayerByUserId(row.id); model=p and p.Character end
            local subject=model and (model:FindFirstChildOfClass("Humanoid") or model:FindFirstChild("HumanoidRootPart"))
            if subject and row.id~=player.UserId then table.insert(targets,{subject=subject,name=row.name}) end
        end
        return targets
    end
    function self:cycle(rows)
        local list=self:target(rows)
        if #list==0 then self:restore(); return nil end
        if self.watching and self.index>=#list then self:restore(); return nil end
        self.index=self.index%#list+1; self.watching=true
        local cam=workspace.CurrentCamera
        if cam and cam.CameraType==Enum.CameraType.Custom then cam.CameraSubject=list[self.index].subject end
        return list[self.index].name
    end
    function self:update(dt,state)
        local cam=workspace.CurrentCamera
        if not cam then return end
        if self.camera~=cam then self.camera=cam; self.baseFov=cam.FieldOfView end
        if self.watching then
            if not state or state.inMatch or state.phase~="PLAYING" or not cam.CameraSubject or not cam.CameraSubject.Parent then self:restore() end
        end
        if cam.CameraType~=Enum.CameraType.Custom then return end
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local speed=root and Vector3.new(root.AssemblyLinearVelocity.X,0,root.AssemblyLinearVelocity.Z).Magnitude or 0
        local t=workspace:GetServerTimeNow()
        local boost=self.enabled and state and state.playing and not self.watching and math.clamp((speed-17)/35,0,1)*5 or 0
        if self.enabled and state and state.playing and t<self.dashUntil then boost=math.max(boost,7) end
        local target=self.baseFov+boost
        cam.FieldOfView+=(target-cam.FieldOfView)*math.min(1,dt*12)
    end
    player.CharacterAdded:Connect(function() self:restore() end)
    return self
end
return Scene
