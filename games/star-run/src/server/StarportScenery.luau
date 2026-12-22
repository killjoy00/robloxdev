-- What surrounds the concourse: open space, the station's outer hull, crew,
-- service droids and cargo. Purely cosmetic.
local Lighting=game:GetService("Lighting")
local K=require(script.Parent:WaitForChild("StarportKit"))
local S={}
local V,CF,RGB=Vector3.new,CFrame.new,Color3.fromRGB
local C,N,MET,GRATE=K.Palette,K.Neon,K.Metal,K.Grate
local b=K.block
local pi=math.pi
local function each(f) f(-1);f(1) end
function S.light()
    -- Midnight removes the default daytime sky, so space is really black and
    -- the station is lit by its own lamps.
    Lighting.ClockTime=0;Lighting.GlobalShadows=false
    -- Lamps load a moment late and are skipped on low graphics levels, so the
    -- base light alone has to keep the station readable.
    Lighting.Ambient=RGB(170,176,196);Lighting.OutdoorAmbient=RGB(170,176,196)
    Lighting.Brightness=2;Lighting.EnvironmentDiffuseScale=0;Lighting.EnvironmentSpecularScale=.35;Lighting.ExposureCompensation=0
    Lighting.FogEnd=100000
end
function S.space(o)
    local rng=Random.new(1701)
    for i=1,230 do
        local dir=rng:NextUnitVector();local size=rng:NextNumber(.5,1.5)
        if dir.Y<-.35 then dir=V(dir.X,-dir.Y,dir.Z) end
        K.part(o,"Star",V(size,size,size),CFrame.lookAt(dir*rng:NextNumber(430,520),Vector3.zero),i%9==0 and C.amber:Lerp(C.cream,.4) or i%5==0 and C.blue:Lerp(C.cream,.4) or C.cream,N)
    end
    -- Ringed world, seen through the bay windows and the glazed roof.
    local at=V(96,74,-330)
    local tilt=CF(at)*CFrame.Angles(.32,0,.30)
    K.ball(o,"Azure planet",150,at,RGB(112,164,200))
    -- Cloud belts follow the same tilt as the rings.
    for _,q in ipairs({{52,5,RGB(158,196,212)},{33,8,RGB(90,136,176)},{14,5,RGB(170,204,214)},{-5,9,RGB(84,128,168)},{-27,5,RGB(150,190,208)},{-46,8,RGB(78,118,158)}}) do
        K.disc(o,"Cloud belt",2*math.sqrt(75^2-(math.abs(q[1])-q[2]/2)^2)+2.6,q[2],tilt*CF(0,q[1],0),q[3])
    end
    for _,q in ipairs({{155,.80},{162,.90}}) do K.ball(o,"Atmosphere",q[1],at,RGB(90,170,240),N).Transparency=q[2] end
    for _,q in ipairs({{106,13,RGB(206,186,156),.2},{126,16,RGB(160,148,146),.45}}) do
        for j=1,48 do local a=j*pi/24;K.part(o,"Planet ring",V(q[2],.4,2*(q[1]+q[2]/2)*math.sin(pi/48)),tilt*CFrame.Angles(0,-a,0)*CF(q[1],0,0),q[3]).Transparency=q[4] end
    end
    local moon=V(-150,96,-330)
    K.ball(o,"Moon",40,moon,RGB(176,170,164))
    for i,q in ipairs({{V(-.3,.3,.2),11},{V(.35,-.1,.2),8},{V(0,-.45,.2),13},{V(.15,.5,.1),6}}) do local n=((V(0,8,20)-moon).Unit+q[1]).Unit;K.disc(o,"Crater",q[2],.8,CFrame.lookAt(moon+n*(20.1-(q[2]/2)^2/40),moon+n*90)*CFrame.Angles(pi/2,0,0),RGB(140,134,132)) end
    -- Faint nebula light behind the traffic lanes.
    for _,q in ipairs({{V(-190,120,-420),.42,RGB(90,50,150),RGB(170,80,160)},{V(120,190,410),-.35,RGB(40,80,150),RGB(70,150,180)},{V(-420,150,60),.3,RGB(120,50,110),RGB(200,110,90)}}) do
        for i=1,7 do
            local w=210-i*24
            K.ball(o,"Nebula",w,CFrame.lookAt(q[1]+V(i*4,i*2,0),V(0,20,0))*CFrame.Angles(0,0,q[2]),i<5 and q[3] or q[4],N).Transparency=.965
        end
    end
end
local function shuttle(root,x,y,z,phase,tint)
    local m=Instance.new("Model");m.Name="Distant shuttle";m.Parent=root
    m.PrimaryPart=K.part(m,"Hull",V(1.8,1.6,6),V(x,y,z),C.hull)
    K.slope(m,"Nose",1.8,1.6,2.6,V(x,y,z-4.3),V(0,0,1),C.hull);K.part(m,"Cargo",V(2.6,2.1,3.4),V(x,y-.2,z+.7),tint)
    each(function(s) K.part(m,"Engine",V(.9,.9,2),V(x+s*1.5,y,z+2.6),C.coal,MET);K.part(m,"Engine glow",V(.6,.6,1.6),V(x+s*1.5,y,z+4.2),C.cyan,N) end)
    m:SetAttribute("PortAnimation","fleet");m:SetAttribute("Phase",phase)
end
function S.exterior(root,o)
    -- Flight apron and keel below the bay windows.
    K.slope(o,"Apron edge",164,3,5,V(0,-1.5,-74.5),V(0,0,1),C.steel,MET)
    b(o,"Keel",150,9,132,0,-5.6,-2,C.coal);K.slope(o,"Keel bow",120,8,16,V(0,-5.4,-76),V(0,0,1),C.slate)
    for i=0,17 do b(o,"Keel window",3.4,.7,.2,-59.5+i*7,-3.4,-79.4,i%4==0 and C.cyan or C.lamp,N) end
    b(o,"Launch tongue",19,1,27,0,-.5,-79,C.slate,MET);b(o,"Launch rail",3,.2,30,0,.06,-79,C.coal,GRATE)
    each(function(s)
        b(o,"Launch tongue edge",1.2,1.7,27,s*9.6,-.5,-79,C.hull)
        for i=0,6 do b(o,"Guide light",.7,.24,1.7,s*7.4,.08,-63-i*4.4,i%2==0 and C.cyan or C.amber,N) end
        K.lamp(o,V(s*30,9,-70),C.cool,.9,46);K.lamp(o,V(s*60,14,-72),C.lamp,.7,46)
        -- Outer nacelles frame the view from an approaching ship.
        K.tube(o,"Hull nacelle",V(s*88,6,-74),V(s*88,6,60),13,C.steel,MET);K.ball(o,"Nacelle cap",13,V(s*88,6,-74),C.hull)
        K.tube(o,"Nacelle band",V(s*88,6,-58),V(s*88,6,-54),13.8,C.bronze,MET);K.tube(o,"Nacelle light",V(s*88,6,-66.4),V(s*88,6,-65.8),13.4,C.cyan,N)
    end)
    -- Control tower over the launch bay; it also hides the raised shutter.
    b(o,"Control tower",36,9.5,5,0,27.6,-58.4,C.slate)
    each(function(s) K.slope(o,"Tower shoulder",5,9.5,7,V(s*21.5,27.6,-58.4),V(-s,0,0),C.hull);K.beam(o,"Tower mast",V(s*13,32,-58.4),V(s*13.8,43,-58.4),.6,.6,C.silver,MET);K.ball(o,"Mast light",.9,V(s*13.8,43.2,-58.4),C.red,N) end)
    b(o,"Tower window",31,2.3,.3,0,28.6,-61,C.lamp,N)
    for i=-5,5 do b(o,"Tower mullion",.4,2.5,.3,i*2.9,28.6,-61.2,C.coal) end
    b(o,"Tower roof",39,1,7,0,32.7,-58.4,C.hull);K.disc(o,"Tower dish",7,.7,CF(0,36.4,-58)*CFrame.Angles(-1,0,0),C.hull);K.beam(o,"Dish mount",V(0,33,-57.6),V(0,36,-57.6),.9,.9,C.silver,MET)
    b(o,"Bay fascia",31,2.2,.4,0,18.5,-60.1,C.hull);b(o,"Bay fascia light",28,.4,.2,0,15.4,-60.1,C.cyan,N);K.hazard(o,CF(0,13.7,-60.2)*CFrame.Angles(0,pi,0),30,.9)
    shuttle(root,0,31,-118,.4,C.rust);shuttle(root,0,20,-137,1.7,C.amber)
end
-- Suited crew built from rounded limbs. Only the head turns.
function S.crew(root,o,x,z,yaw,tint,job)
    local f=CF(x,0,z)*CFrame.Angles(0,yaw,0)
    local w=function(px,py,pz) return (f*CF(px,py,pz)).Position end
    each(function(s)
        K.part(o,"Crew boot",V(.62,.42,1.05),f*CF(s*.42,.24,.12),C.ink);K.tube(o,"Crew leg",w(s*.42,.4,0),w(s*.36,1.9,0),.62,C.slate);K.ball(o,"Crew knee",.6,f*CF(s*.4,1.15,.1),tint)
        local hand=job=="carry" and w(s*.62,2.25,.95) or s==1 and job=="work" and w(.95,2.5,1.05) or w(s*1.12,1.65,.15)
        K.ball(o,"Crew shoulder",.74,f*CF(s*.86,3.1,0),tint);K.tube(o,"Crew arm",w(s*.88,3.05,0),hand,.46,C.hull);K.ball(o,"Crew glove",.5,hand,C.ink)
    end)
    K.part(o,"Crew hips",V(1.15,.55,.75),f*CF(0,1.95,0),C.ink);K.oct(o,"Crew torso",f*CF(0,2.72,0),1.55,.95,1.25,.24,tint)
    K.part(o,"Crew harness",V(1.62,.22,1),f*CF(0,2.35,0),C.ink);K.part(o,"Crew badge",V(.5,.24,.06),f*CF(.3,3,.5),C.cream,N);K.oct(o,"Crew pack",f*CF(0,2.8,-.72),1.1,.5,1.2,.14,C.hull)
    if job=="carry" then K.part(o,"Crew case",V(1.5,.9,.9),f*CF(0,2.3,1.35),C.rust);K.part(o,"Case strap",V(.2,.94,.94),f*CF(0,2.3,1.35),C.cream) end
    if job=="work" then K.part(o,"Crew tablet",V(.8,.1,.6),f*CF(.95,2.75,1.15)*CFrame.Angles(.5,0,0),C.cyan,N) end
    local head=Instance.new("Model");head.Name="Crew head";head.Parent=root
    head.PrimaryPart=K.ball(head,"Helmet",1.36,f*CF(0,4.02,0),C.hull)
    K.part(head,"Helmet visor",V(1.06,.78,1.0),f*CF(0,4.06,.28),C.ink,K.Glass,false,Enum.PartType.Ball).Reflectance=.12
    K.part(head,"Visor glow",V(.6,.08,.08),f*CF(0,4.26,.73),tint,N);K.tube(head,"Helmet ear",w(-.74,4,0),w(.74,4,0),.42,tint)
    head:SetAttribute("PortAnimation","crew");head:SetAttribute("Phase",x+z)
end
function S.droid(root,x,z,tint,index)
    local m=Instance.new("Model");m.Name="Service droid";m.Parent=root
    local f=CF(x,2.6,z)
    m.PrimaryPart=K.ball(m,"Body",1.8,f,C.hull);m:SetAttribute("PortAnimation","droid");m:SetAttribute("Phase",index)
    K.disc(m,"Body band",1.9,.3,f*CF(0,-.12,0),C.coal,MET);K.disc(m,"Body light",1.94,.07,f*CF(0,-.12,0),tint,N)
    K.part(m,"Visor",V(1.3,.7,.9),f*CF(0,.3,.55),C.ink,K.Glass,false,Enum.PartType.Ball);each(function(s)
        K.part(m,"Eye",V(.24,.24,.14),f*CF(s*.26,.32,.98),tint,N);K.wedge(m,"Fin",V(.14,.8,.9),f*CF(s*.98,.25,-.35)*CFrame.Angles(0,0,-s*.3),tint);K.tube(m,"Tool arm",(f*CF(s*.7,-.55,.3)).Position,(f*CF(s*.62,-1,.95)).Position,.17,C.silver,MET)
    end)
    K.disc(m,"Thruster",1,.4,f*CF(0,-.95,0),C.coal,MET);K.disc(m,"Thruster glow",.7,.3,f*CF(0,-1.2,0),tint,N);K.part(m,"Antenna",V(.08,.7,.08),f*CF(.3,1.1,-.2),C.silver,MET)
end
local function crate(o,f,sx,sy,sz,tint)
    K.part(o,"Cargo crate",V(sx,sy,sz),f*CF(0,sy/2,0),tint,nil,true)
    each(function(s)
        K.part(o,"Crate band",V(.36,sy+.12,sz+.12),f*CF(s*(sx/2-.35),sy/2,0),C.coal,MET);K.part(o,"Crate rim",V(sx+.14,.26,.3),f*CF(0,sy-.1,s*(sz/2-.08)),C.silver,MET)
        K.part(o,"Crate label",V(sx*.3,sy*.26,.06),f*CF(0,sy*.52,s*(sz/2+.03)),C.cream)
    end)
end
function S.cargo(o,D)
    for _,q in ipairs({{-70,-20,.1,4,3,3.4,C.rust},{-70,-20,.35,3,2.2,2.6,C.hull,3},{-66,-24,-.3,3,2.5,3,C.steel},{68,-18,.2,4.4,3.2,3.4,C.bronze},{63.5,-19,-.2,2.8,2.4,2.8,C.hull},{68,-18,-.15,3,2.1,2.6,C.rust,3.2},{-34,-49,.15,4,3,3.4,C.steel},{36,-48,-.1,4.4,3,3.4,C.rust},{41,-49.5,.3,2.8,2.3,2.8,C.hull}}) do
        crate(o,CF(q[1],q[8] or 0,q[2])*CFrame.Angles(0,q[3],0),q[4],q[5],q[6],q[7])
    end
    for _,q in ipairs({{-62,-21,C.amber},{-60.6,-23.2,C.steel},{60,-22,C.mint},{-29.5,-50,C.rust},{46,-48,C.amber}}) do
        K.disc(o,"Fuel drum",2,2.8,V(q[1],1.4,q[2]),q[3],MET,true);each(function(s) K.disc(o,"Drum hoop",2.14,.18,V(q[1],1.4+s*.8,q[2]),C.coal,MET) end);K.disc(o,"Drum cap",1.5,.1,V(q[1],2.84,q[2]),C.ink)
    end
    -- Parked cargo loader.
    local f=CF(56,0,-36)*CFrame.Angles(0,.7,0)
    K.oct(o,"Loader body",f*CF(0,1.5,0),4,7,1.3,.9,C.amber,nil,true);K.part(o,"Loader cab",V(3,2.2,2.6),f*CF(0,3.2,-1.6),C.hull);K.part(o,"Loader glass",V(3.06,1.1,2.2),f*CF(0,3.5,-1.5),C.ink,K.Glass)
    each(function(s)
        for _,dz in ipairs({-2.2,2.2}) do K.tube(o,"Loader wheel",(f*CF(s*1.7,.85,dz)).Position,(f*CF(s*2.4,.85,dz)).Position,1.7,C.ink);K.tube(o,"Loader hub",(f*CF(s*2.3,.85,dz)).Position,(f*CF(s*2.48,.85,dz)).Position,.8,C.silver,MET) end
        K.part(o,"Loader fork",V(.5,.2,3.4),f*CF(s*.9,.6,5),C.silver,MET);K.part(o,"Loader mast",V(.35,4.4,.4),f*CF(s*1,2.6,3.5),C.coal,MET);K.part(o,"Loader lamp",V(.5,.4,.1),f*CF(s*1.3,1.8,3.52),C.lamp,N)
    end)
    K.disc(o,"Loader beacon",.6,.45,f*CF(0,4.5,-1.6),C.red,N)
    -- Greenery and seating soften the long side aisles.
    each(function(s) D.planter(o,CF(s*70,0,19),9);D.bench(o,CF(s*63.5,0,19)*CFrame.Angles(0,s*pi/2,0),9);D.planter(o,CF(s*17.5,0,42),6.5) end)
end
function S.recovery(o,x,z)
    K.oct(o,"Recovery landing pad",V(x,.12,z),9.4,9.4,.22,2,C.slate,MET);K.oct(o,"Recovery inset",V(x,.2,z),8,8,.14,1.6,C.coal,GRATE)
    K.ring(o,"Recovery ring",V(x,.3,z),3.5,.24,.1,20,C.mint,N,.7)
    K.oct(o,"Medical cart",V(x-6.4,1.1,z-1),1.7,2.6,2.2,.4,C.hull,nil,true);b(o,"Medical cross",.1,.3,1,x-5.5,1.3,z-1,C.red,N);b(o,"Medical cross",.1,1,.3,x-5.5,1.3,z-1,C.red,N)
end
return S
