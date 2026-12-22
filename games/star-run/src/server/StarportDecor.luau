-- Starport One architecture: hull, launch bay, public wings, course and deck.
-- Layout coordinates and every named interactive piece are shared contracts.
local K=require(script.Parent:WaitForChild("StarportKit"))
local D={}
local V,CF,RGB=Vector3.new,CFrame.new,Color3.fromRGB
local C,N,MET,GRATE=K.Palette,K.Neon,K.Metal,K.Grate
local b=K.block
local pi=math.pi
local ribs={-50,-32,-14,4,22,40,58}
local function each(f) f(-1);f(1) end
local function sideWall(o,side,z,length,kind)
    local inward=V(side,0,0)
    K.slope(o,"Wall plinth",length,3.4,2.6,V(side*78.9,1.7,z),inward,C.coal,nil,true)
    b(o,"Wall foot light",.12,.12,length-3,side*77.5,.14,z,C.lamp,N)
    if kind=="window" then
        b(o,"Window sill",1.8,1.2,length,side*80.2,4,z,C.slate,MET,true)
        K.pane(o,"Side window",.4,6.8,length,side*80.5,8,z,.92,true)
        for _,dz in ipairs({-1,1}) do for _,dy in ipairs({-1,1}) do
            K.wedge(o,"Window corner",V(.9,2,2),CFrame.fromMatrix(V(side*80.2,8+dy*2.4,z+dz*(length/2-2.2)),V(-dy*dz,0,0),V(0,-dy,0),V(0,0,dz)),C.slate,MET)
        end end
        b(o,"Window mullion",.7,6.8,.5,side*80.2,8,z,C.silver,MET)
    else
        b(o,"Wall panel",1.2,8,length,side*80.4,7.4,z,C.slate,nil,true)
        b(o,"Machinery recess",.3,6.6,length-4.4,side*79.7,7.5,z,C.ink)
        for i=0,2 do K.tube(o,"Coolant pipe",V(side*79.3,3.6,z-5+i*1.1),V(side*79.3,11.4,z-5+i*1.1),.72,i==1 and C.bronze or C.silver,MET) end
        for i=0,4 do K.part(o,"Vent louvre",V(.25,.24,4.2),CF(side*79.45,5.4+i*.75,z+.2)*CFrame.Angles(0,0,side*.5),C.steel,MET) end
        b(o,"Status display",.16,2.2,2.6,side*79.5,8.4,z+4.6,RGB(26,62,78))
        for i=0,3 do b(o,"Status line",.06,.16,1.0+((i*7)%4)*.3,side*79.4,7.7+i*.45,z+4.5,i==2 and C.amber or C.cyan,N) end
        b(o,"Valve housing",.7,1.3,2.4,side*79.3,5.3,z+4.6,C.rust,MET)
    end
end
function D.shell(root,o,L)
    -- Deck: dark structure with broad inset plates and worn maintenance strips.
    b(root,"Station deck",L.Floor[1],1,L.Floor[2],0,-.5,0,C.ink,MET,true)
    for i=0,7 do for j=0,7 do
        local x,z=-71.75+i*20.5,-63+j*18
        if not (math.abs(x)<11 and z>-9 and z<46) then
            b(o,"Deck plate",19.9,.06,17.4,x,.03,z,(i+j)%2==0 and C.slate:Lerp(C.coal,.35) or C.slate:Lerp(C.coal,.55))
        end
    end end
    each(function(s)
        for _,z in ipairs({-9,9,27,45}) do b(o,"Service grating",61,.05,1.5,s*47.5,.075,z,C.coal,GRATE) end
        -- Outer hull keeps walkers in even where the visible wall is glazed.
        local barrier=b(o,"Hull safety barrier",1.5,24,144,s*81.6,12,0,C.slate,nil,true);barrier.Transparency=1
        for i=1,#ribs-1 do sideWall(o,s,(ribs[i]+ribs[i+1])/2,18,i%2==1 and "window" or "machine") end
        sideWall(o,s,-55,10,"window");sideWall(o,s,64.5,13,"machine")
        -- Panelled vault between the ribs.
        for i=0,#ribs do
            local a,z=ribs[i] or -59.5,ribs[i+1] or 71
            local mid,w=(a+z)/2,z-a
            K.beam(o,"Vault haunch",V(s*81,11.2,mid),V(s*76.6,18,mid),w,.6,C.steel,nil,true)
            K.beam(o,"Vault panel",V(s*76.6,18,mid),V(s*62,23,mid),w,.6,i%2==0 and C.silver or C.steel)
            K.beam(o,"Roof panel",V(s*62,23,mid),V(s*26,25.4,mid),w,.6,i%2==0 and C.steel or C.slate)
        end
        for _,q in ipairs({{80.2,11.2,.9},{76,17.6,1.2},{62,22.4,1.5},{44,23.6,.8},{26,24.7,1.8}}) do
            b(o,"Roof stringer",q[3],q[3],130.5,s*q[1],q[2],5.75,C.coal,MET)
        end
        b(o,"Cove light",.25,.35,129,s*79.6,11.9,5.75,C.lamp,N)
        b(o,"Skylight edge light",.3,.25,129,s*24.9,24.7,5.75,C.cool,N)
        for _,z in ipairs(ribs) do
            local points={V(s*79.8,0,z),V(s*79.8,11,z),V(s*75.4,17.2,z),V(s*61.6,21.9,z),V(s*26,24.2,z)}
            for i=1,4 do
                local d=(points[i+1]-points[i]).Unit*.5
                K.beam(o,"Hull rib",points[i]-d,points[i+1]+d,2.6,i==1 and 2.4 or 1.7,C.silver,MET,i==1)
                K.beam(o,"Hull rib web",points[i]-d,points[i+1]+d,1,i==1 and 3.1 or 2.5,C.coal,MET)
            end
            K.slope(o,"Rib foot",3.6,4.4,2.2,V(s*77.7,2.2,z),V(s,0,0),C.hull,nil,true)
            K.beam(o,"Rib light",V(s*74.4,16.7,z),V(s*64,20.3,z),.5,.3,C.lamp,N)
        end
    end)
    -- Glazed roof: the sky and planet are visible from the concourse.
    K.pane(o,"Skylight",52,.3,130.5,0,25.3,5.75,.95)
    for _,z in ipairs(ribs) do
        b(o,"Skylight rib",52,1,1.1,0,24.7,z,C.steel,MET)
        each(function(s) K.beam(o,"Skylight brace",V(s*26,22.6,z),V(s*15,24.6,z),.7,.7,C.coal,MET) end)
    end
    each(function(s) b(o,"Skylight rail",.8,.8,130.5,s*9,24.9,5.75,C.steel,MET) end)
    -- Rear wall with the sealed arrivals airlock.
    b(o,"Arrival bulkhead",164,26,1.4,0,13,71,C.coal,nil,true)
    for i=0,11 do
        local x=-73.3+i*13.33
        if math.abs(x)>7 then
            b(o,"Rear wall panel",12.5,8.6,.5,x,5.2,70.1,i%2==0 and C.slate or C.steel:Lerp(C.slate,.5))
            b(o,"Rear wall foot",12.5,1.2,.9,x,.6,69.9,C.ink,MET)
        end
        b(o,"Rear upper panel",12.5,9.2,.5,x,17.4,70.1,i%2==0 and C.steel:Lerp(C.slate,.6) or C.slate)
        b(o,"Rear wall fin",.8,23,1,x+6.66,11.5,69.9,C.silver,MET)
    end
    local lock=CF(0,3.7,69.9)*CFrame.Angles(pi/2,0,0)
    K.disc(o,"Airlock door",6.6,.6,lock,C.steel,MET);K.disc(o,"Airlock hub",2.2,.9,lock,C.hull)
    K.ring(o,"Airlock frame",lock,3.6,.9,1.2,16,C.hull,nil);K.ring(o,"Airlock light",lock*CF(0,-.5,0),3.05,.16,.3,16,C.mint,N,.7)
    for i=0,2 do K.part(o,"Airlock spoke",V(6,.5,.45),lock*CF(0,-.25,0)*CFrame.Angles(0,i*pi/3+.3,0),C.coal,MET) end
    K.sign(root,"Station marque",25,3.0,0,9.1,69,"STARPORT ONE","ORBITAL TERMINAL",C.cream,Enum.NormalId.Front);K.bezel(o,25,3.0,0,9.1,69,C.steel,1)
    -- Concourse lights hang in two long rows, clear of the launch sight line.
    each(function(s) for _,z in ipairs({-23,13,49}) do
        K.oct(o,"Pendant housing",V(s*43,20.4,z),15,4.4,.6,1.2,C.hull)
        b(o,"Pendant lamp",12.6,.16,2.4,s*43,20.05,z,C.lamp,N)
        for _,dx in ipairs({-5,5}) do K.tube(o,"Pendant cable",V(s*43+dx,20.6,z),V(s*43+dx,23.6,z),.16,C.ink) end
        K.lamp(o,V(s*43,16.5,z),C.lamp,.8,44)
    end end)
    for _,z in ipairs({14,38}) do K.lamp(o,V(0,17,z),C.cool,.6,42) end
    local board=K.sign(root,"TrafficBoard",17,2.8,18,20.6,67.5,"STARPORT TRAFFIC","0 docked  /  0 in flight",C.mint,Enum.NormalId.Front)
    board:SetAttribute("TrafficBoard",true);K.bezel(o,17,2.8,18,20.6,67.5,C.steel,1)
end
local function runway(o,L)
    b(o,"Launch concourse",18.4,.10,54,0,.06,18.5,C.coal,MET)
    each(function(s)
        b(o,"Concourse kerb",.7,.16,54,s*9.5,.10,18.5,C.silver,MET)
        for i=0,8 do b(o,"Launch lane",.34,.12,4.6,s*8.7,.13,-5.6+i*6,C.cyan,N) end
        b(o,"Concourse grating",2.4,.04,54,s*7,.13,18.5,C.slate,GRATE)
    end)
    for i,z in ipairs({2,6,10}) do each(function(s)
        K.part(o,"Launch chevron",V(3.4,.08,.7),CF(s*1.45,.15,z)*CFrame.Angles(0,-s*.55,0),C.cyan:Lerp(C.coal,(i-1)*.28),N)
    end) end
    K.oct(o,"Arrival pad",V(0,.12,L.Spawn[3]+.6),12.6,8.4,.14,2.4,C.slate,MET)
    K.oct(o,"Arrival inset",V(0,.17,L.Spawn[3]+.6),10.8,6.6,.12,1.9,C.steel)
end
local function gantry(o,s,z,tall)
    local x=s*18.4
    K.oct(o,"Gantry foot",V(x,.45,z),4.4,5,.9,1.1,C.coal,MET,true)
    each(function(d)
        K.beam(o,"Gantry leg",V(x+s*.7,.8,z+d*1.7),V(x-s*.2,tall,z+d*.7),.7,.7,C.bronze,MET,true)
        K.beam(o,"Gantry arm",V(x-s*.2,tall,z+d*.7),V(s*12.6,tall-1.7,z+d*.35),.45,.55,C.bronze,MET)
    end)
    for i=1,4 do local y=1.4+(tall-2)*i/5;K.beam(o,"Gantry brace",V(x+s*.5,y,z+(i%2==0 and 1.4 or -1.4)),V(x+s*.3,y+(tall-2)/5,z+(i%2==0 and -1.3 or 1.3)),.3,.3,C.silver,MET) end
    b(o,"Gantry cabin",2.4,1.7,3,x,tall+.5,z,C.hull);b(o,"Gantry glass",.12,.7,2.3,x-s*1.22,tall+.7,z,C.cyan,N)
    K.ball(o,"Gantry joint",1.3,V(s*12.6,tall-1.8,z),C.silver,MET)
    K.tube(o,"Service hose",V(s*12.6,tall-2,z),V(s*13.8,3.4,z-.8),.42,C.ink)
    K.tube(o,"Service hose",V(s*13.8,3.4,z-.8),V(s*16.6,1,z-.6),.42,C.ink)
    K.disc(o,"Gantry beacon",.8,.6,V(x,tall+1.65,z),C.amber,N)
end
function D.launchBay(root,o,L)
    local bay,x,z=L.Bay,L.Bay.x,L.Bay.z
    runway(o,L)
    -- Raised cut-corner pad with a docking turntable and landing cradle.
    K.oct(o,"Launch platform",V(x,.36,z),33,35,.72,6,C.steel,MET,true)
    K.oct(o,"Launch deck inset",V(x,.76,z),30.4,32.4,.12,5.2,C.coal)
    K.slope(o,"Boarding ramp",13,.72,2.4,V(0,.36,-6.4),V(0,0,-1),C.slate,GRATE,true)
    K.disc(o,"Docking turntable",21,.16,V(x,.86,z),C.slate,MET);K.disc(o,"Turntable grating",16,.12,V(x,.94,z),C.coal,GRATE)
    K.ring(o,"Docking ring",V(x,.98,z),10,.42,.12,32,C.cyan,N,.62);K.ring(o,"Docking track",V(x,.95,z),9.2,.3,.14,32,C.silver,MET)
    each(function(s)
        K.beam(o,"Pad edge light",V(s*16.1,.86,z+11),V(s*16.1,.86,z-11),.3,.14,C.cyan,N)
        K.hazard(o,CF(s*7.4,.42,-7.42),5,.5)
        for _,dz in ipairs({-4.6,4.6}) do
            K.beam(o,"Docking cradle",V(s*5.6,.9,z+dz),V(s*3,2.5,z+dz*.8),.9,.7,C.bronze,MET)
            b(o,"Cradle foot",2.2,.5,1.7,s*5.8,1.1,z+dz,C.silver,MET)
        end
        gantry(o,s,z-12,11.5)
        for i=0,4 do b(o,"Pad marker",1.6,.05,.34,s*13,.85,z-10+i*5,C.amber) end
    end)
    K.lamp(o,V(0,13,-24),C.cool,1,46);each(function(s) K.lamp(o,V(s*13,4,-38),C.cyan,.5,20) end)
    -- Hanging marquee, the one large sign in the arrival sight line.
    K.sign(root,"Launch marquee",26,4.4,0,12.6,-9,"START RUN","BOARD YOUR SHIP",C.cyan);K.bezel(o,26,4.4,0,12.6,-9)
    each(function(s)
        K.beam(o,"Marquee hanger",V(s*9,14.8,-9.4),V(s*9,24.6,-13.4),.5,.5,C.silver,MET)
        K.part(o,"Marquee cheek",V(1.1,3.2,.5),CF(s*14.4,12.6,-9.2)*CFrame.Angles(0,0,-s*.22),C.cyan,N)
    end)
end
function D.gate(root,o,L)
    local a,z=L.LaunchAperture,L.Bay.gateZ
    -- Shutter: ribbed door that rises into the housing above the opening.
    local gate=Instance.new("Model");gate.Name="LaunchGate";gate.Parent=root
    gate.PrimaryPart=b(gate,"Launch shutter",2*a.halfWidth,a.height,1.1,0,a.height/2,z,C.coal,MET)
    for i=0,3 do each(function(f)
        b(gate,"Shutter panel",14.4,2.35,.2,-7.5,2.3+i*2.75,z+f*.6,i%2==0 and C.slate or C.steel:Lerp(C.slate,.5),MET)
        b(gate,"Shutter panel",14.4,2.35,.2,7.5,2.3+i*2.75,z+f*.6,i%2==0 and C.slate or C.steel:Lerp(C.slate,.5),MET)
    end) end
    b(gate,"Shutter seam",.5,a.height,.3,0,a.height/2,z+.62,C.amber,N)
    K.hazard(gate,CF(0,.62,z+.62),30.4,.8);K.hazard(gate,CF(0,.62,z-.62)*CFrame.Angles(0,pi,0),30.4,.8)
    b(gate,"Gate indicator",27,.26,.2,0,12.45,z+.66,C.cyan,N)
    each(function(s)
        b(o,"Gate column",3.2,17,3.4,s*17.3,8.5,z-.4,C.silver,MET,true)
        b(o,"Gate column inset",2,14.6,.3,s*17.3,7.6,z+1.36,C.coal)
        for i=0,5 do b(o,"Gate light",1.3,1.3,.2,s*17.3,2.4+i*2.1,z+1.5,i%2==0 and C.cyan or C.blue:Lerp(C.ink,.4),N) end
        K.slope(o,"Gate buttress",3.6,14,4.2,V(s*21,7,z-.4),V(-s,0,0),C.hull,nil,true)
        K.slope(o,"Gate buttress trim",1.2,14.8,4.6,V(s*21.1,7.4,z-.4),V(-s,0,0),C.bronze,MET)
        K.beam(o,"Gate knee",V(s*15.9,9.9,z-1.4),V(s*12.6,13.3,z-1.4),1.3,1.4,C.silver,MET)
        K.disc(o,"Gate beacon",1.1,1,V(s*17.3,17.4,z),C.amber,N)
        b(o,"Gate exterior light",.4,11,.3,s*16,6.4,z-2.2,C.cyan,N)
    end)
    b(o,"Shutter housing",33,10.6,.7,0,18.4,-56.2,C.slate,nil,true)
    b(o,"Housing lower beam",37.6,1.5,1.5,0,13.8,-56,C.silver,MET)
    for i=-2,2 do K.oct(o,"Housing panel",CF(i*6.3,19.2,-55.8)*CFrame.Angles(pi/2,0,0),5.6,6.4,.2,1,i%2==0 and C.steel or C.coal,MET) end
    b(o,"Housing light",30,.3,.2,0,15,-55.7,C.cyan,N)
    b(o,"Aperture bulkhead",2*a.halfWidth+6,13,1,0,a.height+6.5,-59.4,C.slate,nil,true)
end
function D.facade(root,o,L)
    local a=L.LaunchAperture
    local safety=b(root,"Invisible safety barrier",164,20,1.5,0,10,-59,C.slate,nil,true);safety.Transparency=1
    local wing=(164-2*a.halfWidth)/2
    each(function(s)
        local mid=s*(a.halfWidth+wing/2)
        K.pane(o,"Panoramic observation window",wing,22,.5,mid,12.4,a.z,.95,true)
        K.slope(o,"Window ledge",wing-4,1.8,2.6,V(mid+s*2,.9,-57.6),V(0,0,-1),C.coal,nil,true)
        b(o,"Window ledge light",wing-8,.14,.16,mid+s*3,.22,-56.2,C.lamp,N)
        b(o,"Window header",wing,2,2.2,mid,23.2,a.z,C.silver,MET)
        b(o,"Window transom",wing-3,.7,1.1,mid+s*2,15,a.z,C.steel,MET)
        for i,x in ipairs({24,37.5,51,64.5,78}) do
            b(o,"Window mullion",.9,23,1.3,s*x,11.5,a.z,C.silver,MET,true)
            K.slope(o,"Exterior fin",.7,20,2.4,V(s*x,10,a.z-1.8),V(0,0,1),C.hull)
            if i<5 then
                K.beam(o,"Window truss",V(s*x,22.4,a.z),V(s*(x+6.75),15.2,a.z),.55,.55,C.steel,MET)
                K.beam(o,"Window truss",V(s*(x+13.5),22.4,a.z),V(s*(x+6.75),15.2,a.z),.55,.55,C.steel,MET)
            end
        end
    end)
end
-- Public wings share one pavilion; each then gets its own purpose-built kit.
local kit={}
function kit.hangar(root,o,f,c)
    -- Engine under repair with a working manipulator arm.
    local e=f*CF(13.6,0,.5)
    K.oct(o,"Engine stand",e*CF(0,.3,0),4.6,7.6,.6,1,C.coal,MET,true)
    each(function(d) K.part(o,"Stand yoke",V(3,1.7,.5),e*CF(0,1.3,d*2.1),C.bronze,MET) end)
    local p=function(z) return (e*CF(0,2.9,z)).Position end
    K.tube(o,"Engine core",p(-2.8),p(2),2.1,C.silver,MET,true);K.tube(o,"Engine casing",p(-1.7),p(.6),2.7,C.hull)
    K.tube(o,"Engine nozzle",p(2),p(3),2.7,C.coal,MET);K.tube(o,"Engine glow",p(2.9),p(3.06),2,c,N);K.tube(o,"Engine intake",p(-3.3),p(-2.8),1.5,C.coal,MET)
    for i=0,5 do K.part(o,"Engine rib",V(.24,.4,2.2),e*CF(0,2.9,-.5)*CFrame.Angles(0,0,i*pi/3)*CF(0,1.45,0),C.bronze,MET) end
    local arm=Instance.new("Model");arm.Name="Repair arm";arm.Parent=root
    local q=f*CF(13.6,0,-5);local w=function(x,y,z) return (q*CF(x,y,z)).Position end
    arm.PrimaryPart=K.disc(arm,"Arm base",2.4,1.2,w(0,.6,0),C.coal,MET)
    K.beam(arm,"Lower arm",w(0,1.2,0),w(-.6,5.4,-.6),.8,.9,C.amber);K.ball(arm,"Arm elbow",1.3,w(-.6,5.5,-.6),C.silver,MET)
    K.beam(arm,"Upper arm",w(-.6,5.5,-.6),w(.2,5.4,2.6),.6,.7,C.amber);K.beam(arm,"Arm tool",w(.2,5.4,2.6),w(.2,4.5,3),.35,.35,C.silver,MET);K.ball(arm,"Arm tip",.35,w(.2,4.4,3.05),C.cool,N)
    arm:SetAttribute("PortAnimation","crane");arm:SetAttribute("Phase",2)
    -- Parts rack.
    local r=f*CF(-13.6,0,-2)
    each(function(d) K.part(o,"Rack upright",V(.4,6,2),r*CF(d*2.7,3,0),C.bronze,MET,true) end)
    for i=0,2 do K.part(o,"Rack shelf",V(5.8,.2,2),r*CF(0,.8+i*1.9,0),C.steel,MET) end
    for i,q2 in ipairs({{-1.6,1.45,C.rust},{.3,1.4,C.hull},{1.8,1.3,C.steel},{-1.3,3.3,C.steel},{1.1,3.35,C.amber},{-.2,5.2,C.hull}}) do K.part(o,"Spare part",V(1.3,i%2==0 and 1 or 1.2,1.4),r*CF(q2[1],q2[2],0),q2[3]) end
end
function kit.mission(root,o,f,c)
    -- Sector map: the four campaign worlds orbit a table hologram.
    local t=f*CF(-13.8,0,.5)
    K.disc(o,"Map table",6.4,.5,t*CF(0,2.3,0),C.coal,MET,true);K.disc(o,"Map pedestal",3,2.1,t*CF(0,1.05,0),C.steel,MET,true)
    K.ring(o,"Map table rim",t*CF(0,2.56,0),3.1,.3,.2,20,c,N);K.disc(o,"Map projector",3.6,.1,t*CF(0,2.6,0),c,N)
    local m=Instance.new("Model");m.Name="Sector map";m.Parent=root
    m.PrimaryPart=K.ball(m,"Map star",.9,t*CF(0,4.7,0),C.amber,N)
    for i,q in ipairs({{1.2,.5,C.blue},{1.8,.62,C.purple},{2.4,.7,C.rust},{3,.8,C.pink}}) do
        local tilt=t*CF(0,4.7,0)*CFrame.Angles(.18,0,.1*(i-2))
        K.ring(m,"Orbit",tilt,q[1],.05,.05,14,c,N);K.ball(m,"Map planet",q[2],tilt*CFrame.Angles(0,i*1.9,0)*CF(q[1],0,0),q[3])
    end
    m:SetAttribute("PortAnimation","hologram");m:SetAttribute("Phase",1)
    -- Mission board: flight plan on an angled easel.
    local e=f*CF(13.6,0,-1)*CFrame.Angles(0,-.5,0)
    K.part(o,"Plan stand",V(.6,3.4,.6),e*CF(0,1.7,-.5),C.steel,MET,true)
    K.oct(o,"Flight plan",e*CF(0,4.5,0)*CFrame.Angles(pi/2-.15,0,0),7,4.6,.3,.8,C.ink)
    local pts={{-2.6,3.3},{-1.2,4.6},{.4,3.9},{1.5,5.2},{2.7,4.9}}
    for i,q in ipairs(pts) do
        K.ball(o,"Plan waypoint",.42,e*CF(q[1],q[2],.36),i==5 and C.amber or c,N)
        if i>1 then local a=pts[i-1];K.beam(o,"Plan course",(e*CF(a[1],a[2],.32)).Position,(e*CF(q[1],q[2],.32)).Position,.1,.1,c,N) end
    end
end
function kit.records(root,o,f,c)
    -- Three trophies and a bank of flight recorders.
    for i,q in ipairs({{-1.9,2.2,C.silver},{0,3,C.amber},{1.9,1.7,C.bronze}}) do
        local t=f*CF(13.4+q[1],0,i==2 and -.6 or 0)
        K.oct(o,"Trophy plinth",t*CF(0,q[2]/2,0),1.7,1.9,q[2],.4,i==2 and C.hull or C.steel,nil,true)
        K.disc(o,"Trophy base",.9,.2,t*CF(0,q[2]+.1,0),q[3],MET);K.beam(o,"Trophy stem",(t*CF(0,q[2]+.1,0)).Position,(t*CF(0,q[2]+.8,0)).Position,.22,.22,q[3],MET)
        K.wedge(o,"Trophy wing",V(.18,1.3,.7),t*CF(-.3,q[2]+1.4,0)*CFrame.Angles(0,-pi/2,.25),q[3],MET);K.wedge(o,"Trophy wing",V(.18,1.3,.7),t*CF(.3,q[2]+1.4,0)*CFrame.Angles(0,pi/2,-.25),q[3],MET)
        K.ball(o,"Trophy star",.42,t*CF(0,q[2]+1.2,.15),C.cream,N)
    end
    for i=0,2 do
        local t=f*CF(-15.4+i*2.3,0,-1.5+i*.35)
        K.part(o,"Flight recorder",V(2,6-i*.7,2),t*CF(0,3-i*.35,0),C.coal,MET,true);K.part(o,"Recorder face",V(1.5,5-i*.7,.1),t*CF(0,3-i*.35,1.05),C.slate)
        for j=0,5-i do K.part(o,"Recorder light",V(.9-(j*3%4)*.15,.14,.1),t*CF(-.1,1.3+j*.72,1.12),j%3==0 and C.amber or c,N) end
    end
end
function kit.lounge(root,o,f,c)
    -- Curved cafe bar with stools, plus a planter seat.
    local t=f*CF(-14.2,0,-1)
    for i=-2,2 do
        local q=t*CFrame.Angles(0,i*.42,0)*CF(0,0,3.6)
        K.part(o,"Cafe bar",V(1.75,2.5,1.1),q*CF(0,1.25,0),C.bronze,nil,true);K.part(o,"Cafe counter",V(1.95,.2,1.6),q*CF(0,2.6,0),C.hull)
        K.part(o,"Cafe bar light",V(1.5,.12,.1),q*CF(0,.4,.6),c,N)
        if i%2==0 then K.disc(o,"Cafe stool",1.1,.3,q*CF(0,1.8,2),C.rust);K.beam(o,"Stool post",(q*CF(0,0,2)).Position,(q*CF(0,1.7,2)).Position,.24,.24,C.silver,MET) end
    end
    K.part(o,"Cafe back shelf",V(5,4.6,.8),t*CF(0,2.3,-1.4),C.coal,nil,true)
    for i=0,5 do local tint=({C.amber,C.pink,C.mint,C.cyan,C.purple,C.red})[i+1];K.disc(o,"Cafe bottle",.42,.9,t*CF(-1.9+i*.76,3.4+(i%2)*.02,-.8),tint,K.Glass) end
    K.part(o,"Cafe shelf light",V(4.6,.12,.2),t*CF(0,4.5,-.9),c,N)
    D.planter(o,f*CF(13.5,0,-1),6)
end
function D.planter(o,f,length)
    K.oct(o,"Planter",f*CF(0,.8,0),length,2.8,1.6,.7,C.hull,nil,true);K.oct(o,"Planter soil",f*CF(0,1.62,0),length-.6,2.2,.1,.5,RGB(54,42,38))
    local count=math.floor(length/1.3)
    for i=1,count do
        local at=f*CF((i-.5)*(length-1)/count-(length-1)/2,1.6,math.sin(i*2.3)*.35)
        for j=0,3 do K.wedge(o,"Leaf",V(.16,1.5+((i+j)%3)*.6,1.05),at*CFrame.Angles(0,j*pi/2+i,0)*CFrame.Angles(-.5,0,0)*CF(0,.85,.2),(i+j)%2==0 and C.leaf or C.leaf:Lerp(C.ink,.3)) end
    end
end
function D.station(root,o,s)
    local c=RGB(table.unpack(s.color));local f=CF(s.x,0,s.z)
    K.oct(o,"Wing platform",f*CF(0,.1,0),21,13,.2,3.4,C.steel,MET);K.oct(o,"Wing inlay",f*CF(0,.15,0),19.4,11.4,.2,2.9,C.coal)
    K.part(o,"Wing threshold",V(11,.12,.4),f*CF(0,.24,5.2),c,N)
    -- Folded back wall opens toward the concourse.
    K.part(o,"Wing wall",V(10.4,7,.8),f*CF(0,3.5,-4.8),C.slate,nil,true)
    K.part(o,"Main display",V(9,3.3,.16),f*CF(0,4.6,-4.34),RGB(18,34,48))
    for i=0,8 do K.part(o,"Display graph",V(.5,.5+((i*i*3+s.x)%7)*.3,.08),f*CF(-3.6+i*.9,3.3+((i*i*3+s.x)%7)*.15,-4.24),i==6 and C.cream or c,N) end
    K.part(o,"Display baseline",V(8.2,.08,.08),f*CF(0,3,-4.24),C.cream,N)
    each(function(q)
        local wing=f*CF(q*7.5,0,-3.6)*CFrame.Angles(0,-q*.5,0)
        K.part(o,"Wing side wall",V(5.2,7,.8),wing*CF(0,3.5,0),C.coal,nil,true);K.part(o,"Side display",V(3.5,2.2,.14),wing*CF(0,4.6,.46),c:Lerp(C.ink,.72))
        for i=0,2 do K.part(o,"Side readout",V(2.7-((i+s.x)%3)*.6,.16,.08),wing*CF(-.2,4.1+i*.55,.56),c,N) end
        K.slope(o,"Wing post",1.4,8.6,2.8,(f*CF(q*10.1,4.3,-2)).Position,V(0,0,-1),C.hull,nil,true)
        K.part(o,"Wing post light",V(.18,6,.2),f*CF(q*9.3,3.6,-2.6),c,N)
        K.beam(o,"Canopy strut",(f*CF(q*9.6,5.6,-2.4)).Position,(f*CF(q*8.4,8.1,.3)).Position,.4,.4,C.silver,MET)
        K.part(o,"Console cheek",V(.6,3.1,2.6),f*CF(q*4.2,1.55,0),C.hull)
    end)
    K.beam(o,"Wing canopy",(f*CF(0,7.3,-5.4)).Position,(f*CF(0,8.5,.5)).Position,21,.5,C.hull)
    K.part(o,"Canopy lamp",V(15,.12,.7),f*CF(0,7.55,-1.7)*CFrame.Angles(-.2,0,0),C.lamp,N)
    K.lamp(o,(f*CF(0,6,1.4)).Position,C.lamp:Lerp(c,.35),.75,21)
    K.sign(root,s.id.." marquee",14.4,2.5,s.x,9.5,s.z+.9,s.name,"",c);K.bezel(o,14.4,2.5,s.x,9.5,s.z+.9)
    if s.z>20 then
        -- Rear wings face away from arriving pilots, so their backs are named too.
        K.sign(root,s.id.." rear marquee",11,2,s.x,5.2,s.z-5.4,s.name,"",c,Enum.NormalId.Front);K.bezel(o,11,2,s.x,5.2,s.z-5.4,nil,1)
        K.part(o,"Rear wall light",V(9,.14,.1),f*CF(0,1.1,-5.25),c,N);K.part(o,"Rear wall recess",V(9.4,2,.1),f*CF(0,2.4,-5.24),C.ink)
        for i=-3,3 do K.part(o,"Rear wall louvre",V(.24,1.7,.2),f*CF(i*1.35,2.4,-5.3)*CFrame.Angles(0,.5,0),C.steel,MET) end
    end
    -- The console is the interactive piece; its desk keeps the original reach.
    local desk=K.block(root,"Terminal "..s.id,7.8,2.2,1.9,s.x,1.1,s.z,C.coal,nil,true)
    K.slope(o,"Console top",7.8,.9,1.9,(f*CF(0,2.65,0)).Position,V(0,0,-1),C.steel,MET)
    for i=-1,1 do K.part(o,"Console keys",V(2,.08,.95),f*CF(i*2.4,2.74,.05)*CFrame.Angles(.44,0,0),i==0 and C.cream or c,N) end
    K.part(o,"Console foot light",V(7.2,.12,.1),f*CF(0,.35,.98),c,N)
    kit[s.id](root,o,f,c)
    return desk
end
function D.boarding(root,o,L)
    local z=L.Bay.promptZ
    local terminal=K.block(root,"Boarding terminal",4.6,2.3,1.9,0,1.15,z,C.coal,nil,true)
    K.slope(o,"Boarding console",4.6,.7,1.9,V(0,2.65,z),V(0,0,-1),C.steel,MET)
    K.part(o,"Boarding screen",V(3.4,.08,1.1),CF(0,2.75,z+.02)*CFrame.Angles(.35,0,0),C.cyan,N)
    each(function(s)
        K.slope(o,"Boarding cheek",.6,3.2,2.6,V(s*2.6,1.6,z),V(0,0,-1),C.hull)
        K.disc(o,"Boarding bollard",.9,1.7,V(s*6.4,.85,z-1),C.hull);K.disc(o,"Bollard light",.94,.22,V(s*6.4,1.45,z-1),C.cyan,N)
    end)
    return terminal
end
function D.course(root,o,L)
    -- Visually separate the course from the concourse; a missed jump lands
    -- harmlessly on the deck. The next number is the only required route.
    K.oct(o,"Gravity Hop arena",V(-57,.09,59),43,21,.08,3,C.ink)
    for i=0,13 do b(o,"Arena grid",.08,.03,20.4,-76.5+i*3,.14,59,C.purple:Lerp(C.ink,.55),N) end
    for _,z in ipairs({48.8,69.2}) do b(o,"Gravity Hop boundary",37,.16,.24,-57,.15,z,C.purple,N) end
    for i,pt in ipairs(L.Course) do
        local c=i==1 and C.mint or i==#L.Course and C.amber or C.purple
        local pad=b(root,"Gravity pad "..i,L.CourseWidth,.5,L.CourseDepth,pt.x,pt.top-.25,pt.z,C.slate,MET,true)
        local sign=Instance.new("SurfaceGui");sign.Face=Enum.NormalId.Top;sign.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize;sign.CanvasSize=Vector2.new(256,256);sign.LightInfluence=0;sign.MaxDistance=40;sign.Parent=pad
        local n=Instance.new("TextLabel");n.Size=UDim2.fromScale(1,1);n.BackgroundTransparency=1;n.Text=tostring(i);n.Font=Enum.Font.SourceSansBold;n.TextSize=104;n.TextColor3=c;n.TextStrokeTransparency=1;n.Parent=sign
        -- Four actual rim strips leave the numbered pad surface visible.
        each(function(s)
            b(o,"Gravity pad rim",L.CourseWidth+.12,.10,.13,pt.x,pt.top+.04,pt.z+s*L.CourseDepth/2,c,N)
            b(o,"Gravity pad rim",.13,.10,L.CourseDepth,pt.x+s*L.CourseWidth/2,pt.top+.04,pt.z,c,N)
        end)
        if pt.top>1 then
            K.oct(o,"Pad thruster",V(pt.x,pt.top-.7,pt.z),3.6,3.4,.4,.9,C.coal,MET);K.disc(o,"Pad field",2,.12,V(pt.x,pt.top-.94,pt.z),c,N)
        end
        K.disc(o,"Gravity suspension",1.1,math.max(.25,pt.top-.5),V(pt.x,math.max(.125,(pt.top-.5)/2),pt.z),C.silver,MET)
        if i==1 or i==#L.Course then
            local first=i==1
            K.sign(root,"Course checkpoint "..i,6.7,2.1,pt.x,pt.top+4.6,pt.z+(first and -3.2 or 3.2),first and "START" or "FINISH",first and "JUMP 1–9" or "TIME RECORDED",c,first and Enum.NormalId.Back or Enum.NormalId.Front)
            each(function(s) K.beam(o,"Checkpoint arch",V(pt.x+s*3.6,0,pt.z+(first and -3.2 or 3.2)),V(pt.x+s*3.2,pt.top+5.8,pt.z+(first and -3.2 or 3.2)),.4,.4,c:Lerp(C.steel,.5),MET) end)
        end
    end
end
function D.upper(root,o,L)
    local y=11.5
    local m=L.Mezzanine
    b(root,"Observation mezzanine",m.width,1.1,m.depth,m.x,y,m.z,C.slate,MET,true)
    b(o,"Observation inset",74,.12,18,8,y+.61,60,C.steel)
    b(o,"Mezzanine fascia",76.4,1.7,.7,8,y-.1,49.9,C.hull);b(o,"Mezzanine edge light",74,.2,.16,8,y-.75,49.5,C.cyan,N)
    for x=-26,42,17 do K.beam(o,"Mezzanine rib",V(x,y-1,50.4),V(x,y-1,69.6),1,.9,C.coal,MET) end
    for _,x in ipairs({-12,8,28}) do b(o,"Soffit lamp",7,.12,1.2,x,y-.62,58,C.lamp,N) end
    each(function(s) K.lamp(o,V(8+s*17,8.6,60),C.lamp,.6,26) end)
    for _,z in ipairs({50.4,69.6}) do
        b(o,"Mezzanine guard rail",74,.24,.3,8,y+3.35,z,C.hull,MET,true)
        K.pane(o,"Mezzanine safety glass",74,2.9,.28,8,y+1.95,z,.82,true)
        for x=-28,44,8 do b(o,"Glass stanchion",.30,3.1,.30,x,y+2,z,C.silver,MET,true) end
    end
    for _,x in ipairs({-29.8,45.8}) do b(o,"Mezzanine side guard",.4,3.3,19,x,y+2,60,C.silver,MET,true) end
    for _,x in ipairs({-24,20}) do
        K.oct(o,"Mezzanine support",V(x,5.6,68),2.4,2.4,11.2,.7,C.silver,MET,true)
        K.beam(o,"Support bracket",V(x,5.5,67),V(x,10.8,61.5),.8,.8,C.silver,MET);b(o,"Support light",.3,8,.3,x,5,66.7,C.cyan,N)
    end
    -- Two accessible stop platforms. The server checks avatar proximity and
    -- moves only between these fixed, physically safe destinations.
    for _,level in ipairs({L.Lift.lower,L.Lift.upper}) do
        local floor=level[2]-3.5
        b(o,"Lift landing",7.4,.30,7.4,level[1],floor+.15,level[3],C.coal,MET,true)
        K.ring(o,"Lift ring",V(level[1],floor+.36,level[3]),3.3,.24,.12,20,C.cyan,N,.8)
        b(o,"Lift threshold",7.2,.15,.22,level[1],floor+.34,level[3]+3.5,C.cyan,N)
    end
    each(function(s)
        K.tube(o,"Lift shaft column",V(39+s*3.7,0,50.2),V(39+s*3.7,17.6,50.2),.9,C.silver,MET);b(o,"Lift guide",.20,15.6,.22,39+s*3.7,8.6,50.75,C.cyan,N)
    end)
    for _,h in ipairs({9.4,17.4}) do b(o,"Lift crosshead",9,1,1.5,39,h,50.2,C.hull) end
    K.sign(root,"Observation sign",21,2.0,-12,20.4,68.9,"OBSERVATION DECK","",C.cyan,Enum.NormalId.Front);K.bezel(o,21,2,-12,20.4,68.9,C.steel,1)
    for _,x in ipairs({-20,12}) do D.bench(o,CF(x,y+.67,56.3),11) end
    local scope=Instance.new("Model");scope.Name="Observation telescope";scope.Parent=root
    scope.PrimaryPart=K.ball(scope,"Telescope pivot",1.3,V(5,y+2.6,53.8),C.silver,MET)
    K.tube(scope,"Telescope barrel",V(5,y+2.7,55),V(5,y+4,51),1.3,C.hull);K.tube(scope,"Telescope hood",V(5,y+3.8,51.6),V(5,y+4.2,50.4),1.7,C.bronze,MET);K.tube(scope,"Objective lens",V(5,y+4.18,50.45),V(5,y+4.22,50.33),1.4,C.cyan,N)
    scope:SetAttribute("PortAnimation","crane");scope:SetAttribute("Phase",5)
    K.beam(o,"Telescope stand",V(5,y+.6,53.8),V(5,y+2.4,53.8),.8,.8,C.steel,MET,true)
    each(function(s) K.beam(o,"Telescope leg",V(5+s*1.6,y+.6,54.6),V(5,y+2.2,53.8),.3,.3,C.steel,MET) end)
    local secret=K.ball(root,"Uncharted beacon",1.2,V(-24,y+2.6,65),C.pink,N);secret:SetAttribute("PortAnimation","gem")
    K.oct(o,"Beacon housing",V(-24,y+1.2,65),2.8,2.8,1.2,.7,C.ink,MET,true);K.ring(o,"Beacon collar",V(-24,y+1.85,65),1,.2,.14,12,C.pink,N)
    local keys={"daily","campaign","endless","hop"}
    local names={"DAILY CHALLENGE","CAMPAIGN SCORE","ENDLESS DEPTH","GRAVITY HOP"}
    local colors={C.amber,C.cyan,C.purple,C.mint}
    for i,key in ipairs(keys) do
        local x=-21+(i-1)*14.8
        -- Solid boards keep the follow camera on the readable side.
        K.sign(root,"Ranking_"..key,13.4,4.3,x,y+4.9,67.5,names[i],"Awaiting global records",colors[i],Enum.NormalId.Front).CanCollide=true;K.bezel(o,13.4,4.3,x,y+4.9,67.5,C.steel,1)
    end
end
function D.bench(o,f,length)
    K.oct(o,"Bench seat",f*CF(0,1.15,0),length,2.4,.5,.6,C.rust,nil,true)
    K.part(o,"Bench back",V(length-1.2,1.7,.45),f*CF(0,2.2,1.1)*CFrame.Angles(.16,0,0),C.rust:Lerp(C.ink,.25),nil,true)
    K.part(o,"Bench base",V(length-2.4,.8,1.3),f*CF(0,.45,0),C.coal,MET);K.part(o,"Bench glow",V(length-2.6,.1,.1),f*CF(0,.2,-.7),C.lamp,N)
end
return D
