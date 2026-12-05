-- One cosmetic shoulder companion per player; all geometry is massless and non-interactive.
local Tween=game:GetService("TweenService")
local P={}
local C=Color3.fromRGB
local dark=C(24,30,52)
local gold=C(255,220,119)
local definitions={
    pixelPup={name="Pixel Pup",body=C(250,157,116),accent=C(135,73,67),eyes=dark,pace=2.7,bob=.18,turn=.26},
    orbitBot={name="Orbit Bot",body=C(96,195,244),accent=gold,eyes=C(95,255,196),pace=3.2,bob=.23,turn=-.28},
    quizBot={name="Quiz Bot",body=C(122,83,177),accent=C(107,239,210),eyes=C(107,239,210),pace=3.6,bob=.13,turn=.17},
    starPet={name="Star Sprite",body=gold,accent=C(255,245,185),eyes=C(47,33,59),pace=2.9,bob=.26,turn=-.24},
}
local function part(folder,host,name,size,cf,color,shape,material)
    local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=host.CFrame*cf
    p.Color=color;p.Shape=shape or Enum.PartType.Block;p.Material=material or Enum.Material.SmoothPlastic
    p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Massless=true;p.CastShadow=false;p.RootPriority=-127
    local weld=Instance.new("WeldConstraint");weld.Part0=host;weld.Part1=p;weld.Parent=p
    p.Parent=folder;return p
end
local function animate(p,cf,duration,back)
    if not p.folder.Parent or not p.joint.Parent then return end
    if p.tween then p.tween:Cancel() end
    p.tween=Tween:Create(p.joint,TweenInfo.new(duration,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,0,back==true),{C0=cf})
    p.tween:Play()
end
function P.build(parent,torso,id,animateIdle)
    local d=definitions[id];if not d then return nil end
    local folder=Instance.new("Folder");folder.Name="Pet "..d.name;folder:SetAttribute("PetKind",id);folder.Parent=parent
    local offset=CFrame.new(torso.Size.X*.5+1.04,torso.Size.Y*.42,.22)
    local body=part(folder,torso,"Companion body",Vector3.new(.79,.77,.67),offset,d.body,Enum.PartType.Ball)
    body:FindFirstChildOfClass("WeldConstraint"):Destroy()
    local joint=Instance.new("Weld");joint.Name="Shoulder animation";joint.Part0=torso;joint.Part1=body;joint.C0=offset;joint.Parent=body
    local eyes={}
    local function feature(name,size,cf,color,shape,material) return part(folder,body,name,size,cf,color,shape,material) end
    local function eye(x,y,z,glow)
        local e=feature("Companion eye",Vector3.new(.105,.145,.07),CFrame.new(x,y,z),d.eyes,Enum.PartType.Ball,glow and Enum.Material.Neon or nil)
        table.insert(eyes,{part=e,size=e.Size})
    end
    if id=="pixelPup" then
        for _,s in ipairs({-1,1}) do
            feature("Pup floppy ear",Vector3.new(.23,.43,.25),CFrame.new(s*.33,.22,.015)*CFrame.Angles(0,0,s*.32),d.accent,Enum.PartType.Ball)
            feature("Pup cheek",Vector3.new(.21,.17,.11),CFrame.new(s*.24,-.1,-.29),C(255,209,157),Enum.PartType.Ball)
            feature("Pup paw",Vector3.new(.22,.19,.24),CFrame.new(s*.19,-.32,-.12),C(255,219,173),Enum.PartType.Ball)
        end
        feature("Pup muzzle",Vector3.new(.32,.23,.19),CFrame.new(0,-.12,-.32),C(255,221,186),Enum.PartType.Ball)
        feature("Pup nose",Vector3.new(.15,.10,.09),CFrame.new(0,-.07,-.43),dark,Enum.PartType.Ball)
        feature("Pup tail",Vector3.new(.16,.31,.16),CFrame.new(.04,-.05,.37)*CFrame.Angles(.65,0,.15),d.accent,Enum.PartType.Ball)
        eye(-.16,.08,-.33);eye(.16,.08,-.33)
    elseif id=="orbitBot" or id=="quizBot" then
        feature("Robot faceplate",Vector3.new(.58,.38,.10),CFrame.new(0,.025,-.32),dark,Enum.PartType.Block)
        for _,s in ipairs({-1,1}) do
            feature("Robot ear disc",Vector3.new(.20,.31,.31),CFrame.new(s*.43,0,0),d.accent,Enum.PartType.Ball,Enum.Material.Metal)
            if id=="orbitBot" then feature("Orbit wing",Vector3.new(.36,.10,.28),CFrame.new(s*.55,-.12,.05)*CFrame.Angles(0,0,s*.27),gold) end
        end
        feature("Signal aerial",Vector3.new(.075,.22,.075),CFrame.new(0,.46,0),d.accent)
        feature("Signal light",Vector3.new(.19,.19,.19),CFrame.new(0,.59,0),d.eyes,Enum.PartType.Ball,Enum.Material.Neon)
        feature("Robot smile",Vector3.new(.18,.04,.04),CFrame.new(0,-.10,-.385),d.eyes,nil,Enum.Material.Neon)
        eye(-.15,.075,-.38,true);eye(.15,.075,-.38,true)
    else
        for i=1,5 do
            local a=i*math.pi*2/5
            feature("Sprite star ray",Vector3.new(.25,.40,.18),CFrame.new(math.sin(a)*.40,math.cos(a)*.40,0)*CFrame.Angles(0,0,-a),d.accent,Enum.PartType.Ball,Enum.Material.Neon)
        end
        for _,s in ipairs({-1,1}) do feature("Sprite cheek",Vector3.new(.12,.08,.08),CFrame.new(s*.25,-.08,-.32),C(255,154,133),Enum.PartType.Ball) end
        eye(-.145,.055,-.34);eye(.145,.055,-.34)
    end
    local effect=Instance.new("ParticleEmitter");effect.Name="Pet applause";effect.Enabled=false;effect.Rate=0
    effect.Color=ColorSequence.new(d.accent,Color3.new(1,1,1));effect.Lifetime=NumberRange.new(.3,.55);effect.Speed=NumberRange.new(1,3);effect.SpreadAngle=Vector2.new(90,90)
    effect.LightEmission=.65;effect.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.12),NumberSequenceKeypoint.new(1,0)});effect.Parent=body
    local p={folder=folder,joint=joint,offset=offset,eyes=eyes,effect=effect,def=d,lastReaction=-math.huge}
    if animateIdle~=false then
        task.spawn(function()
            while folder.Parent and joint.Parent do
                task.wait(d.pace)
                if not folder.Parent or not joint.Parent then break end
                if os.clock()-p.lastReaction>1.8 then
                    for _,e in ipairs(eyes) do if e.part.Parent then e.part.Size=Vector3.new(e.size.X,.025,e.size.Z) end end
                    task.wait(.12)
                    for _,e in ipairs(eyes) do if e.part.Parent then e.part.Size=e.size end end
                    animate(p,offset*CFrame.new(0,d.bob,0)*CFrame.Angles(0,d.turn,0),.58,true)
                end
            end
        end)
    end
    return p
end
function P.react(p,kind)
    if not p or not p.folder.Parent or not p.joint.Parent then return end
    local positive=kind=="correct" or kind=="tieCorrect" or kind=="champion"
    if not positive and kind~="miss" then return end
    if os.clock()-p.lastReaction<.3 then return end
    p.lastReaction=os.clock()
    local height=positive and (kind=="champion" and .50 or .32) or -.13
    animate(p,p.offset*CFrame.new(0,height,0)*CFrame.Angles(0,positive and p.def.turn*1.6 or 0,positive and 0 or -.18),.36,true)
    if positive then p.effect:Emit(kind=="champion" and 12 or 5) end
end
return P
