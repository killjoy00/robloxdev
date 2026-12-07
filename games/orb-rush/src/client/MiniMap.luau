-- Optional lightweight local minimap. No remote requests or world geometry cloning.
local Map={}
function Map.create(gui)
    local frame=Instance.new("Frame"); frame.Name="Arena minimap"; frame.BackgroundColor3=Color3.fromRGB(12,23,40); frame.BackgroundTransparency=.24; frame.BorderSizePixel=0; frame.ClipsDescendants=true; frame.Visible=false; frame.Parent=gui
    local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(0,10); corner.Parent=frame
    local border=Instance.new("UIStroke"); border.Color=Color3.fromRGB(94,140,176); border.Transparency=.5; border.Parent=frame
    local points={}
    local function dot(id,color,size,shape)
        local p=Instance.new("Frame"); p.Name=id; p.AnchorPoint=Vector2.new(.5,.5); p.Size=UDim2.fromOffset(size,size); p.BackgroundColor3=color; p.BorderSizePixel=0; p.Visible=false; p.Parent=frame
        local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(shape=="square" and 0 or 1,shape=="square" and 2 or 0); c.Parent=p; points[id]=p
    end
    local cyan=Color3.fromRGB(53,232,255); local gold=Color3.fromRGB(255,205,70); local purple=Color3.fromRGB(192,106,255)
    dot("You",cyan,7); dot("Vault",gold,10,"square"); dot("Relay",gold,7,"square"); dot("Event",purple,9); dot("Charge",cyan,7,"square"); dot("Mechanism",Color3.fromRGB(115,237,170),8,"square")
    for i=1,6 do dot("Landmark "..i,Color3.fromRGB(144,167,187),4,"square") end
    local function position(id,pos)
        local p=points[id]
        p.Visible=pos~=nil
        if pos then p.Position=UDim2.fromScale(math.clamp(.5+pos.X/124,.05,.95),math.clamp(.5+pos.Z/124,.05,.95)) end
    end
    function Map.update(state,root,now)
        local show=state and state.playing and root
        frame.Visible=show~=nil and show~=false
        if not show then return end
        position("You",root.Position)
        position("Vault",state.mode=="vault" and state.vaultPos or Vector3.zero)
        position("Relay",state.relayPos and now<state.relayUntil and state.relayPos or nil)
        position("Event",state.eventPos and now<state.eventUntil and state.eventPos or nil)
        position("Charge",state.chargePos and not state.chargeUsed and now<state.chargeUntil and state.chargePos or nil)
        position("Mechanism",state.mechanism and state.mechanism.active and state.mechanism.pos or nil)
        for i=1,6 do local item=state.landmarks and state.landmarks[i]; position("Landmark "..i,item and item.pos or nil) end
    end
    return {frame=frame,update=Map.update}
end
return Map
