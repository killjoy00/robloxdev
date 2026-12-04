-- Short anchored theatrical effects; no impulses, damage, collisions or pad movement.
local Tween=game:GetService("TweenService")
local R=require(game:GetService("ReplicatedStorage").Shared.Rules)
local E={}
local C=Color3.fromRGB
local active
local function part(parent,name,cf,size,color,shape)
    local p=Instance.new("Part");p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
    p.Material=Enum.Material.Neon;p.CFrame=cf;p.Size=size;p.Color=color;if shape then p.Shape=shape end;p.Parent=parent;return p
end
function E.clear()
    if active then active:Destroy();active=nil end
end
function E.reveal(parent,counts,correct)
    E.clear()
    local f=Instance.new("Folder");f.Name="Answer reaction effects";f.Parent=parent;active=f
    for index,zone in ipairs(R.Zones) do
        local x,z=zone[1],zone[2];local good=index==correct
        if good or (counts[index] or 0)>0 then
            for i=1,good and 8 or 4 do
                local angle=i*math.pi*2/(good and 8 or 4)
                local pos=Vector3.new(x+math.cos(angle)*9,0.88,z+math.sin(angle)*9)
                local col=good and (i%2==0 and C(99,244,190) or C(255,222,119)) or C(250,136,151)
                local p=part(f,good and "Correct star" or "Wrong answer puff",CFrame.new(pos),good and Vector3.new(.34,1.2,.34) or Vector3.new(.8,.8,.8),col,good and nil or Enum.PartType.Ball)
                local goal={Position=pos+Vector3.new(0,good and 4.5 or 1.5,0),Transparency=1,Size=good and Vector3.new(.10,.35,.10) or Vector3.new(2.4,2.4,2.4)}
                Tween:Create(p,TweenInfo.new(good and .9 or .65,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),goal):Play()
            end
        end
    end
    task.delay(1.4,function() if active==f then E.clear() end end)
end
return E
