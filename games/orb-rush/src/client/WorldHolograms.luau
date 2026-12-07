-- Local 3D teaching and event-preview holograms. No pickup or scoring authority.
local RS=game:GetService("ReplicatedStorage")
local Arcade=require(RS.Shared.Arcade)
local Experience=require(RS.Shared.Experience)
local Pool=require(script.Parent.EffectPool)
local H={}
local cyan=Color3.fromRGB(53,232,255)
local gold=Color3.fromRGB(255,205,70)
local violet=Color3.fromRGB(192,106,255)
function H.create(parent)
    local pool=Pool.new(parent,40)
    local currentKey=""
    local parts={}
    local marker=Instance.new("Part"); marker.Name="Local instruction beacon"; marker.Size=Vector3.new(.2,.2,.2)
    marker.Anchored=true; marker.CanCollide=false; marker.CanQuery=false; marker.CanTouch=false; marker.Transparency=1
    local label=Instance.new("BillboardGui"); label.Size=UDim2.fromOffset(200,54); label.StudsOffset=Vector3.new(0,3.5,0); label.MaxDistance=65; label.AlwaysOnTop=false; label.Parent=marker
    local text=Instance.new("TextLabel"); text.Size=UDim2.fromScale(1,1); text.BackgroundTransparency=1; text.TextColor3=cyan; text.TextStrokeTransparency=.22; text.Font=Enum.Font.GothamBlack; text.TextSize=16; text.TextWrapped=true; text.Parent=label
    local function resize(n,color)
        while #parts>n do pool:release(table.remove(parts)) end
        while #parts<n do
            local p=pool:acquire("Guide hologram",color,.3,Vector3.zero); if not p then break end
            table.insert(parts,p)
        end
    end
    local self={}
    function self.update(state,root,t,motion)
        local preview=state and state.playing and state.eventPreview
        local lesson=state and not state.inMatch and not state.queued and state.tutorial<3 and state.tutorial
        local key=preview and ("event"..preview.at) or (lesson~=nil and lesson~=false and "lesson"..lesson or "")
        if key~=currentKey then
            currentKey=key; resize(0,cyan)
        end
        if preview and t<preview.untilAt+.25 then
            marker.Parent=parent; marker.Position=preview.pos+Vector3.new(0,3,0)
            text.Text=preview.name.."\nIN "..math.max(0,math.ceil(preview.untilAt-t)).."s"; text.TextColor3=violet
            resize(preview.count,violet)
            for i,p in ipairs(parts) do
                local x,z=Experience.eventOffset(preview.pattern,i,preview.count)
                if x==nil then x,z=Arcade.formation(preview.pattern,i,preview.count,preview.turn)
                else local a=preview.turn*math.pi/2; x,z=x*math.cos(a)-z*math.sin(a),x*math.sin(a)+z*math.cos(a) end
                local alpha=motion and (.45+.25*math.sin(t*6+i*.7)) or .5
                p.Color=i%3==0 and violet or gold; p.Shape=Enum.PartType.Cylinder; p.Size=Vector3.new(.06,2.3,2.3)
                p.CFrame=CFrame.new(preview.pos+Vector3.new(x,.17,z))*CFrame.Angles(0,0,math.pi/2); p.Transparency=alpha
            end
        elseif lesson~=nil and lesson~=false and root then
            local target=lesson==0 and state.practiceOrb or (lesson==1 and state.practiceBank or root.Position+root.CFrame.LookVector*7)
            if not target then marker.Parent=nil; resize(0,cyan); return end
            marker.Parent=parent; marker.Position=target
            local color=lesson==1 and gold or (lesson==2 and violet or cyan)
            text.Text=lesson==0 and "01  COLLECT\nWalk to the glowing orb" or (lesson==1 and "02  BANK\nCarry it to the gold circle" or "03  DASH\nQ / X / DASH")
            text.TextColor3=color
            resize(lesson==2 and 5 or 8,color)
            local start=root.Position; local flat=Vector3.new(target.X-start.X,0,target.Z-start.Z)
            for i,p in ipairs(parts) do
                local fraction=i/(#parts+1)
                local pos=start+flat*fraction
                p.Color=color; p.Shape=Enum.PartType.Block; p.Size=Vector3.new(.5,.08,1.05)
                pos=Vector3.new(pos.X,.12,pos.Z)
                p.CFrame=flat.Magnitude>.05 and CFrame.lookAt(pos,pos+flat) or CFrame.new(pos)
                p.Transparency=motion and (.18+.5*(1-math.sin(t*4-i*.6)^2)) or .32
            end
        else
            marker.Parent=nil; resize(0,cyan)
        end
    end
    return self
end
return H
