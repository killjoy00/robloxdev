-- A single server-owned device impulse per score tick. Dash and committed
-- rail movement have priority; airborne runners cannot chain accidental
-- pad/lane/ring impulses. Intentional double jump remains a separate action.
local Stage=require(script.Parent.StageMechanics)
local Identity=require(script.Parent.ArenaIdentity)
local Rush=require(script.Parent.RushFeatures)
local Launch=require(script.Parent.BotLaunch)
local D={}
local function planar(v) return Vector3.new(v.X,0,v.Z) end
function D.step(map,root,hum,st,t,emit)
    local function ride()
        local rail,direction,ended=Rush.ride(map.rush,root,hum,st,t)
        if rail then emit("rail",rail.timed,root.Position,direction,t,rail.center,rail.axis,rail.half); return "rail" end
        if ended then emit("railEnd",ended,t); return "railEnd" end
    end
    if st.railRide then return ride() end
    if t<st.dashUntil or t<(st.airUntil or 0) or math.abs(root.AssemblyLinearVelocity.Y)>12 then return nil end
    local ring,impulse=Identity.launch(map.identity,root,hum,st,t)
    if ring then
        st.airUntil=t+.35; emit("launchRing",root.Position,impulse,t); return "launchRing"
    end
    local r=ride(); if r then return r end
    if t>=st.padAt then
        for _,pad in ipairs(map.pads) do
            if planar(root.Position-pad.pos).Magnitude<3.6 and math.abs(root.Position.Y-(pad.pos.Y+3))<1.6 then
                st.padAt=t+2
                if pad.kind=="jump" then
                    -- Jump pads launch along their own heading, the way the arrow points.
                    local heading=pad.dir or planar(root.AssemblyLinearVelocity)
                    if heading.Magnitude<.5 then heading=planar(root.CFrame.LookVector) end
                    heading=heading.Magnitude>.01 and heading.Unit or Vector3.zAxis
                    local origin=root.Position-Vector3.new(0,3,0)
                    local direction=heading
                    local flight={entry=origin,direction=direction,vertical=66}
                    local duration=Launch.travelTime(flight)
                    flight.landing=planar(origin)+direction*34*duration
                    local horizontal=planar(root.AssemblyLinearVelocity)
                    if Launch.clearFlight(flight,map.folder) then
                        if t>=st.boostUntil then st.boostStart=t end
                        st.boostUntil=t+1.25; horizontal=direction*34
                    end
                    st.airUntil=t+.35
                    hum:ChangeState(Enum.HumanoidStateType.Jumping); root.AssemblyLinearVelocity=horizontal+Vector3.new(0,66,0)
                else
                    if t>=st.boostUntil then st.boostStart=t end
                    st.boostUntil=t+1.25; hum.WalkSpeed=34
                    local direction=planar(root.AssemblyLinearVelocity)
                    if direction.Magnitude>.5 then root.AssemblyLinearVelocity=direction.Unit*34+Vector3.new(0,root.AssemblyLinearVelocity.Y,0) end
                end
                emit(pad.kind,root.Position,root.AssemblyLinearVelocity,t); return pad.kind
            end
        end
    end
    if Stage.boost(map.mechanism,root,hum,st,t) then emit("speed",root.Position,root.AssemblyLinearVelocity,t); return "speed" end
    return nil
end
return D
