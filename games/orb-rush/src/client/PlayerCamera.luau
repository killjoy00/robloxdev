-- Local camera feedback and spectating. Never changes authoritative player motion.
local Players=game:GetService("Players")
local P=require(game:GetService("ReplicatedStorage").Shared.PresentationRules)
local Scene={}
function Scene.create(player,bots)
    local self={dashUntil=0,bankUntil=0,enabled=true,watching=false,index=0,camera=nil,baseFov=nil,anticipateUntil=0,offsetHum=nil,offsetBase=nil}
    function self:clearOffset()
        if self.offsetHum and self.offsetHum.Parent and self.offsetBase then self.offsetHum.CameraOffset=self.offsetBase end
        self.offsetHum=nil; self.offsetBase=nil
    end
    function self:anticipateDash()
        if self.enabled then self.anticipateUntil=workspace:GetServerTimeNow()+.18 end
    end
    function self:restore()
        self:clearOffset()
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
        if cam.CameraType~=Enum.CameraType.Custom then self:clearOffset(); return end
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local velocity=root and root.AssemblyLinearVelocity or Vector3.zero
        local speed=Vector3.new(velocity.X,0,velocity.Z).Magnitude
        local t=workspace:GetServerTimeNow()
        local active=state and (state.playing or (not state.inMatch and not state.queued and state.tutorial==2)) and not self.watching
        local portrait=cam.ViewportSize.X<cam.ViewportSize.Y
        local lobby=state and not state.inMatch and not self.watching and state.phase~="RESULTS"
        local base=self.baseFov+(self.enabled and lobby and 5 or 0)
        local fov=P.cameraFov(base,active and speed or 0,portrait,active and t<self.dashUntil,active and t<self.anticipateUntil,self.enabled and (active==true or lobby==true))
        cam.FieldOfView+=(fov-cam.FieldOfView)*P.smoothAlpha(dt,11)
        local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if not self.enabled or not active or not root or not hum then self:clearOffset(); return end
        if self.offsetHum~=hum then self:clearOffset(); self.offsetHum=hum; self.offsetBase=hum.CameraOffset end
        local localVelocity=root.CFrame:VectorToObjectSpace(velocity)
        local lead=Vector3.new(math.clamp(localVelocity.X/45,-.55,.55),.45,math.clamp(localVelocity.Z/38,-1.05,.35))
        hum.CameraOffset=hum.CameraOffset:Lerp(self.offsetBase+lead,P.smoothAlpha(dt,8))
    end
    player.CharacterAdded:Connect(function() self:restore() end)
    return self
end
return Scene
