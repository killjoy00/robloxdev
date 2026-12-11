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
    local distance=105
    local function remove(rig)
        for joint,offset in pairs(rig.offsets) do
            if joint.Parent then joint.Transform=joint.Transform*offset:Inverse() end
        end
        table.clear(rig.offsets)
    end
    local function register(char)
        local current=rigs[char]
        local root=char:FindFirstChild("HumanoidRootPart")
        local hum=char:FindFirstChildOfClass("Humanoid")
        if not root or not hum then return end
        local joints={}
        for _,joint in ipairs(char:GetDescendants()) do
            if joint:IsA("Motor6D") and keys[joint.Name] then joints[joint]=keys[joint.Name] end
        end
        if not next(joints) then return end
        if current and current.root==root and current.hum==hum then
            for joint in pairs(current.pose) do if not joints[joint] then current.pose[joint]=nil end end
            current.joints=joints; return
        end
        if current then remove(current) end
        rigs[char]={root=root,hum=hum,joints=joints,offsets={},stride=0,air=false,landAt=-100,lastPos=nil,speed=0,turn=0,forward=nil,accel=0,pose={}}
    end
    Run.PreAnimation:Connect(function()
        for char,rig in pairs(rigs) do
            remove(rig)
            if not char.Parent or not rig.root.Parent or not rig.hum.Parent then rigs[char]=nil end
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
        if not enabled or not cam then
            for _,rig in pairs(rigs) do rig.speed=0; rig.turn=0; rig.accel=0; rig.forward=nil; rig.lastPos=nil; table.clear(rig.pose) end
            return
        end
        for char,rig in pairs(rigs) do
            local root,hum=rig.root,rig.hum
            local event=char:GetAttribute("OrbRushPose")
            local at=char:GetAttribute("OrbRushPoseAt") or -100
            local age=now-at
            local active=char:GetAttribute("OrbRushActive")==true
            local oneShot=Pose.Duration[event] and age>=0 and age<Pose.Duration[event]
            if hum.Health>0 and (active or oneShot) and (char==player.Character or (root.Position-cam.CFrame.Position).Magnitude<distance) then
                local velocity=root.AssemblyLinearVelocity
                local speed=Vector3.new(velocity.X,0,velocity.Z).Magnitude
                local air=hum.FloorMaterial==Enum.Material.Air
                if rig.air and not air then rig.landAt=now end
                rig.air=air
                if not oneShot and active and now-rig.landAt<.25 then event="land"; age=now-rig.landAt end
                local alpha=1-math.exp(-math.clamp(dt,0,.1)*11)
                local forward=root.CFrame.LookVector
                local turn=rig.forward and rig.forward:Cross(forward).Y/math.max(dt,.016) or 0
                rig.forward=forward
                local target=active and not air and speed or 0
                rig.accel+=(math.clamp((target-rig.speed)/9,-1,1)-rig.accel)*alpha
                rig.turn+=(math.clamp(turn/5,-1,1)-rig.turn)*alpha
                rig.speed+=(target-rig.speed)*alpha
                local travelled=rig.lastPos and root.Position-rig.lastPos or Vector3.zero
                rig.lastPos=root.Position
                local distance=Vector3.new(travelled.X,0,travelled.Z).Magnitude
                if not air and distance<8 then rig.stride=(rig.stride+distance*.65)%(math.pi*2) end
                local offsets=Pose.sample(rig.speed,rig.stride,event,age,rig.turn,rig.accel)
                for joint,key in pairs(rig.joints) do
                    if joint.Parent and joint.Enabled then
                        local a=offsets[key]
                        if a then
                            local desired=CFrame.Angles(a[1],a[2],a[3])
                            local offset=(rig.pose[joint] or CFrame.identity):Lerp(desired,alpha)
                            rig.pose[joint]=offset
                            joint.Transform=joint.Transform*offset
                            rig.offsets[joint]=offset
                        end
                    end
                end
            else
                rig.speed=0; rig.turn=0; rig.accel=0; rig.forward=nil; rig.lastPos=nil; rig.air=false; table.clear(rig.pose)
            end
        end
    end)
    return {setEnabled=function(value) enabled=value==true end,setDistance=function(value) distance=value end}
end
return C
