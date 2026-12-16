local ModeRegistry=require(game:GetService("ReplicatedStorage").Shared.ModeRegistry)
local HotBank=require(game:GetService("ReplicatedStorage").Shared.HotBank)
-- Lightweight radar with orientation, active/preview event marks and bank symbols.
-- No replicated geometry, remotes or extra scoring information.
local UI=require(script.Parent.UI)
local Shape=require(game:GetService("ReplicatedStorage").Shared.ArenaShape)
local Map={}
function Map.create(gui)
    local frame=UI.card(gui,"Arena minimap",UDim2.fromOffset(8,170),UDim2.fromOffset(104,104))
    frame.ClipsDescendants=true; frame.Visible=false
    local c=UI.color
    local heading=UI.label(frame,"Radar heading","RADAR  •  N",UDim2.fromOffset(4,1),UDim2.new(1,-8,0,13),9,c.muted,true)
    local plot=UI.new("Frame",frame,{Name="Map plot",Position=UDim2.fromOffset(6,16),Size=UDim2.new(1,-12,1,-22),BackgroundColor3=c.panel,BorderSizePixel=0,ClipsDescendants=true})
    UI.round(plot,4); UI.edge(plot,c.stroke,.60)
    for i=1,3 do
        local fraction=i/4
        UI.new("Frame",plot,{Name="Grid",Position=UDim2.new(fraction,0,0,0),Size=UDim2.new(0,1,1,0),BackgroundColor3=c.stroke,BackgroundTransparency=.80,BorderSizePixel=0})
        UI.new("Frame",plot,{Name="Grid",Position=UDim2.new(0,0,fraction,0),Size=UDim2.new(1,0,0,1),BackgroundColor3=c.stroke,BackgroundTransparency=.80,BorderSizePixel=0})
    end
    local points={}
    -- The arena's own outline, redrawn when the map or the plot size changes.
    local outline=UI.new("Folder",plot,{Name="Arena outline"})
    local drawnFor=nil
    local function drawOutline(mapId)
        local size=plot.AbsoluteSize
        local key=tostring(mapId)..":"..size.X..":"..size.Y
        if key==drawnFor then return end
        drawnFor=key
        outline:ClearAllChildren()
        if not mapId or not Shape.has(mapId) or size.X<=0 or size.Y<=0 then return end
        for _,e in ipairs(Shape.edges(mapId)) do
            local dx=size.X*(e.b[1]-e.a[1])/124; local dz=size.Y*(e.b[2]-e.a[2])/124
            UI.new("Frame",outline,{Name="Edge",AnchorPoint=Vector2.new(.5,.5),
                Position=UDim2.fromScale(.5+(e.a[1]+e.b[1])/248,.5+(e.a[2]+e.b[2])/248),
                Size=UDim2.fromOffset(math.sqrt(dx*dx+dz*dz)+1,1.5),Rotation=math.deg(math.atan2(dz,dx)),
                BackgroundColor3=c.white,BackgroundTransparency=.45,BorderSizePixel=0,ZIndex=2})
        end
    end
    local function dot(id,color,size,shape)
        local p=UI.new("Frame",plot,{Name=id,AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(size,size),BackgroundColor3=color,
            BorderSizePixel=0,Visible=false,ZIndex=3})
        UI.round(p,shape=="circle" and size or 2)
        if shape=="outline" then p.BackgroundTransparency=1; UI.edge(p,color,.05,1.5) end
        points[id]=p
        return p
    end
    local you=dot("You",c.cyan,8,"square"); you.ZIndex=6
    local headingArrow=UI.label(you,"Direction","▲",UDim2.fromOffset(-4,-5),UDim2.fromOffset(16,17),12,c.white,true); headingArrow.ZIndex=7
    dot("Vault",c.gold,9,"square").Rotation=45
    dot("Next vault stop",c.gold,7,"outline").Rotation=45
    dot("Hot bank",Color3.fromRGB(255,151,64),15,"outline").Rotation=45
    dot("Relay",c.gold,7,"outline").Rotation=45
    dot("Event",c.purple,9,"circle")
    dot("Incoming",c.purple,12,"outline")
    dot("Charge",c.cyan,6,"square")
    dot("Mechanism",c.success,7,"outline")
    dot("Bank cut",c.cyan,7,"outline").Rotation=45
    for i=1,6 do dot("Landmark "..i,c.stroke,4,"square").ZIndex=2 end
    local function position(id,pos)
        local p=points[id]
        p.Visible=pos~=nil
        if pos then p.Position=UDim2.fromScale(math.clamp(.5+pos.X/124,.07,.93),math.clamp(.5+pos.Z/124,.07,.93)) end
    end
    local function update(state,root,now)
        local show=state and state.playing and root
        frame.Visible=show~=nil and show~=false
        if not show then return end
        drawOutline(state.mapId)
        position("You",root.Position)
        local direction=root.CFrame.LookVector
        headingArrow.Rotation=math.deg(math.atan2(direction.X,-direction.Z))
        local primary=ModeRegistry.get(state.mode).primaryBank(state.vaultPos,Vector3.zero)
        local hot=HotBank.status(state.endsAt and state.endsAt-now or state.seconds or 0)
        position("Vault",primary)
        position("Hot bank",hot and primary or nil)
        position("Next vault stop",(ModeRegistry.get(state.mode).movingVault) and state.vaultMoving and state.vaultNext or nil)
        position("Relay",state.relayPos and now<state.relayUntil and state.relayPos or nil)
        position("Event",state.eventPos and now<state.eventUntil and state.eventPos or nil)
        position("Incoming",state.eventPreview and now<state.eventPreview.untilAt and state.eventPreview.pos or nil)
        position("Charge",state.chargePos and not state.chargeUsed and now<state.chargeUntil and state.chargePos or nil)
        position("Mechanism",state.mechanism and state.mechanism.pos or nil)
        if state.mechanism then points.Mechanism.BackgroundTransparency=state.mechanism.active and .18 or 1 end
        position("Bank cut",state.bankCut and state.bankCut.entry or nil)
        for i=1,6 do local item=state.landmarks and state.landmarks[i]; position("Landmark "..i,item and item.name~="Bank cut" and item.pos or nil) end
        heading.Text=hot and "HOT BANK" or (state.finalRush and "FINAL RUSH" or (state.vaultMoving and "VAULT MOVING" or (state.eventPreview and "EVENT SOON" or "RADAR  •  N")))
        heading.TextColor3=hot and Color3.fromRGB(255,151,64) or (state.eventPreview and c.purple or c.muted)
    end
    return {frame=frame,update=update}
end
return Map
