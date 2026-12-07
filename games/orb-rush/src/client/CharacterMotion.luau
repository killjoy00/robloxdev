-- Render custom animation accents locally for every nearby avatar (R6/R15).
-- PreAnimation removes last additive pose; PreSimulation layers onto Animator
-- output, preserving Roblox's default controls and animation-owned translations.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Pose=require(RS.Shared.MotionPose)
local C={}
local keys={Root="root",RootJoint="root",Waist="waist",Neck="neck",
    LeftShoulder="ls",RightShoulder="rs",["Left Shoulder"]="ls",["Right Shoulder"]="rs",
    LeftElbow="le",RightElbow="re",LeftHip="lh",RightHip="rh",["Left Hip"]="lh",["Right Hip"]="rh",
    LeftKnee="lk",RightKnee="rk",LeftAnkle="la",RightAnkle="ra"}
function C.start(player)
    local rigs={}
    local enabled=true
    local function remove(rig)
        for joint,offset in pairs(rig.offsets) do
            if joint.Parent then joint.Transform=joint.Transform*offset:Inverse() end
        end
        table.clear(rig.offsets)
    end
    local function register(char)
        if rigs[char] then return end
        local root=char:FindFirstChild("HumanoidRootPart")
        local hum=char:FindFirstChildOfClass("Humanoid")
        if not root or not hum then return end
        local joints={}
        for _,joint in ipairs(char:GetDescendants()) do
            if joint:IsA("Motor6D") and keys[joint.Name] then joints[joint]=keys[joint.Name] end
        end
        if not next(joints) then return end
        rigs[char]={root=root,hum=hum,joints=joints,offsets={},stride=0,air=false,landAt=-100}
    end
    Run.PreAnimation:Connect(function()
        for char,rig in pairs(rigs) do
            remove(rig)
            if not char.Parent or not rig.root.Parent then rigs[char]=nil end
        end
    end)
    local refreshed=0
    Run.PreSimulation:Connect(function(dt)
        local now=workspace:GetServerTimeNow()
        if now>=refreshed then
            refreshed=now+.7
            for _,p in ipairs(Players:GetPlayers()) do if p.Character then register(p.Character) end end
        end
        local cam=workspace.CurrentCamera
        if not enabled or not cam then return end
        for char,rig in pairs(rigs) do
            local root,hum=rig.root,rig.hum
            local event=char:GetAttribute("OrbRushPose")
            local at=char:GetAttribute("OrbRushPoseAt") or -100
            local age=now-at
            local active=char:GetAttribute("OrbRushActive")==true
            local oneShot=Pose.Duration[event] and age>=0 and age<Pose.Duration[event]
            if hum.Health>0 and (active or oneShot) and (root.Position-cam.CFrame.Position).Magnitude<105 then
                local velocity=root.AssemblyLinearVelocity
                local speed=Vector3.new(velocity.X,0,velocity.Z).Magnitude
                local air=hum.FloorMaterial==Enum.Material.Air
                if rig.air and not air then rig.landAt=now end
                rig.air=air
                if not oneShot and active and now-rig.landAt<.25 then event="land"; age=now-rig.landAt end
                rig.stride=(rig.stride+dt*math.clamp(speed*.65,0,22))%(math.pi*2)
                local offsets=Pose.sample(active and not air and speed or 0,rig.stride,event,age)
                for joint,key in pairs(rig.joints) do
                    if joint.Parent and joint.Enabled then
                        local a=offsets[key]
                        if a then
                            local offset=CFrame.Angles(a[1],a[2],a[3])
                            joint.Transform=joint.Transform*offset
                            rig.offsets[joint]=offset
                        end
                    end
                end
            end
        end
    end)
    return {setEnabled=function(value) enabled=value==true end}
end
return C
