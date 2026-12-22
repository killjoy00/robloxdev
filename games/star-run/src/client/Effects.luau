-- Pooled, client-only combat effects. Never modifies authoritative positions.
-- Everything is drawn from primitives above or below the flight plane (y=0):
-- smoke sits low, fire and bolts sit high, so ships stay readable.
local FX={}
local Look=require(game:GetService("ReplicatedStorage").Shared.CombatLook)
local neon=Enum.Material.Neon
local plastic=Enum.Material.SmoothPlastic
local V=Vector3.new
local white=Color3.new(1,1,1)
local hot=Color3.fromRGB(255,244,214)
local ember=Color3.fromRGB(255,112,34)
local smoke=Color3.fromRGB(46,46,60)
local char=Color3.fromRGB(26,23,30)
local cinder=Color3.fromRGB(122,34,30)
local hidden=CFrame.new(0,-400,0)
local rings=6
local segments=20
local limits={high={particles=230,bolts=34,chunks=70},low={particles=60,bolts=12,chunks=0}}
local function part(parent,size,color,shape,material)
    local p=Instance.new("Part");p.Size=size;p.Color=color;p.Anchored=true
    p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
    p.Material=material or neon;if shape then p.Shape=shape end;p.Parent=parent;return p
end
local function oval(parent,size,color,cf,material,alpha)
    local p=part(parent,size,color,nil,material);p.CFrame=cf;p.Transparency=alpha or 0
    local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=p
    return p
end
local function box(parent,size,color,cf,material,alpha)
    local p=part(parent,size,color,nil,material);p.CFrame=cf;p.Transparency=alpha or 0;return p
end
function FX.new(parent)
    local folder=Instance.new("Folder");folder.Name="Combat effects";folder.Parent=parent
    local self={folder=folder,slots={},particles={},bolts={},rays={},arcs={},chunks={},corpses={},pool={ball={},block={}},
        clock=0,dt=0,shake=0,pulse=0,low=false,reduced=false,quiet=false,rng=Random.new(4117)}
    for _=1,rings do
        local slot={left=0,life=1,priority=0,ring={}}
        for i=1,segments do slot.ring[i]=part(folder,V(.12,.12,.6),white);slot.ring[i].Transparency=1 end
        slot.halo=part(folder,V(.10,1,1),white,Enum.PartType.Cylinder);slot.halo.Transparency=1
        table.insert(self.slots,slot)
    end
    -- One hexagonal guard cage around the pilot, reused for Aegis and barriers.
    self.guard={bars={},level=0,flash=0}
    for i=1,6 do self.guard.bars[i]=part(folder,V(.16,.14,3),white);self.guard.bars[i].Transparency=1 end
    -- Attack warnings: a lane whose rails close in until the shot lands.
    self.lanes={}
    for i=1,3 do
        local lane={parts={},seen=-1}
        for j=1,6 do lane.parts[j]=part(folder,V(1,1,1),white);lane.parts[j].Transparency=1 end
        self.lanes[i]=lane
    end
    self.guard.fill=part(folder,V(.10,6,6),white,Enum.PartType.Cylinder);self.guard.fill.Transparency=1
    return self
end
local function limit(self) return self.low and limits.low or limits.high end
local function take(self,kind)
    local p=table.remove(self.pool[kind])
    return p or part(self.folder,V(1,1,1),white,kind=="ball" and Enum.PartType.Ball or nil)
end
local function give(self,kind,p) p.Transparency=1;p.CFrame=hidden;table.insert(self.pool[kind],p) end
-- One particle. `streak` stretches along its travel; balls grow and cool.
local function emit(self,v)
    if #self.particles>=limit(self).particles then return end
    v.kind=(v.streak or v.yaw) and "block" or "ball";v.part=take(self,v.kind);v.part.Transparency=1
    v.part.Material=v.material or neon;v.part.Color=v.c0
    v.left=v.life;v.delay=v.delay or 0;v.drag=v.drag or 0;v.vx=v.vx or 0;v.vz=v.vz or 0;v.c1=v.c1 or v.c0;v.s1=v.s1 or v.s0
    v.a0=v.a0 or 0;v.y=v.y or .7
    table.insert(self.particles,v)
end
-- A short star of thin rays with a soft centre: impacts, muzzles and flashes.
local function pop(self,x,z,size,tint,rays,life)
    local turn=self.rng:NextNumber(0,6.28);rays=self.low and 4 or rays
    for i=1,rays do
        local a=turn+i*math.pi*2/rays+self.rng:NextNumber(-.2,.2);local long=size*self.rng:NextNumber(.7,1.25)
        emit(self,{yaw=a,x=x+math.sin(a)*long*.4,z=z+math.cos(a)*long*.4,y=1.25,vx=math.sin(a)*size*4,vz=math.cos(a)*size*4,drag=6,life=life,
            s0=size*.17,s1=.02,l0=long*.8,l1=long*1.3,c0=white,c1=tint})
    end
    emit(self,{x=x,z=z,y=1.1,life=life*.8,s0=size*.5,s1=size*.9,c0=white,c1=tint,a0=.30})
end
-- An expanding closed ring with a faint disc inside.
function FX.emit(self,x,z,tint,style,scale)
    if self.reduced then return end
    style=Look.Styles[style] and style or "light"
    local index=Look.slot(self.slots,style);if not index then return end
    local slot=self.slots[index];local spec=Look.Styles[style]
    slot.life=spec.life;slot.left=spec.life;slot.priority=spec.priority;slot.spec=spec
    slot.x=x;slot.z=z;slot.radius=spec.radius*(scale or 1);slot.style=style;slot.halo.Color=tint
    for _,p in ipairs(slot.ring) do p.Color=tint end
end
function FX.sparks(self,x,z,tint,count,speed,angle,spread)
    if self.reduced then return end
    if self.low then count=math.ceil(count*.35) end
    local rng=self.rng
    for _=1,count do
        local a=(angle or 0)+rng:NextNumber(-1,1)*(spread or math.pi);local v=speed*rng:NextNumber(.45,1.15)
        emit(self,{streak=true,x=x,z=z,y=.95,vx=math.sin(a)*v,vz=math.cos(a)*v,drag=2.4,life=rng:NextNumber(.20,.50),
            s0=rng:NextNumber(.10,.18),s1=.03,c0=tint:Lerp(white,.45),c1=tint})
    end
end
-- Real plates from the destroyed model fly apart and char.
local function shatter(self,model,x,z,count,force)
    local plates={}
    for _,p in ipairs(model:GetChildren()) do
        if p:IsA("BasePart") and p.Material~=neon and p.Transparency<.5 then table.insert(plates,{p,p.Size.X+p.Size.Y+p.Size.Z}) end
    end
    table.sort(plates,function(a,b) return a[2]>b[2] end)
    local rng=self.rng
    count=math.min(count,#plates,limit(self).chunks-#self.chunks)
    for i=1,count do
        -- Step through the larger plates so pieces come from every side.
        local p=plates[math.max(1,math.floor((i-1)*math.min(#plates,count*2)/count)+1)][1]
        if p.Parent~=self.folder then
            local dx,dz=p.Position.X-x,p.Position.Z-z;local d=math.sqrt(dx*dx+dz*dz)
            local a=d>.05 and math.atan2(dx,dz) or rng:NextNumber(0,6.28);a+=rng:NextNumber(-.5,.5)
            local v=force*rng:NextNumber(.45,1.1);local life=rng:NextNumber(.75,1.35)
            p.Parent=self.folder
            table.insert(self.chunks,{part=p,x=p.Position.X,z=p.Position.Z,y=.25,vx=math.sin(a)*v,vz=math.cos(a)*v,left=life,life=life,
                axis=rng:NextUnitVector(),spin=rng:NextNumber(3,9),color=p.Color,burn=i%3==0,next=0})
        end
    end
end
-- Flash, cooling fireball, smoke, sparks, ring and wreckage, scaled to the target.
function FX.explode(self,x,z,size,tint,model,style)
    if self.reduced then return end
    local rng=self.rng
    pop(self,x,z,size*1.5,hot,math.min(14,7+math.floor(size*2)),.16)
    local n=self.low and 4 or math.min(24,7+math.floor(size*5))
    for i=1,n do
        -- Many small lumps: white core, orange body, dark red edge.
        local a,d=rng:NextNumber(0,6.28),size*math.sqrt(rng:NextNumber(0,1));local s=size*rng:NextNumber(.20,.40)*(1.2-.5*d/size)
        emit(self,{x=x+math.sin(a)*d*.35,z=z+math.cos(a)*d*.35,y=.9+(1-d/size)*.3,vx=math.sin(a)*d*4.2,vz=math.cos(a)*d*4.2,drag=3.4,delay=i*.006,
            life=rng:NextNumber(.26,.55),s0=s*.7,s1=s*1.5,c0=hot,c1=ember:Lerp(tint,.25),c2=cinder,a0=.02})
    end
    if not self.low then
        for _=1,math.min(10,3+math.floor(size*2)) do
            local a,d=rng:NextNumber(0,6.28),size*rng:NextNumber(.2,.8);local s=size*rng:NextNumber(.28,.50)
            emit(self,{x=x+math.sin(a)*d,z=z+math.cos(a)*d,y=-.7,vx=math.sin(a)*size*1.3,vz=math.cos(a)*size*1.3,drag=1.5,delay=.07,
                life=rng:NextNumber(.6,1.2),s0=s*.7,s1=s*1.9,c0=smoke,c1=smoke,a0=.58,material=plastic})
        end
    end
    FX.sparks(self,x,z,ember:Lerp(tint,.25),math.floor(5+size*4),9+size*4)
    FX.emit(self,x,z,tint:Lerp(ember,.35),style or "light",math.clamp(size/1.6,.7,1.6))
    if model then shatter(self,model,x,z,math.floor(3+size*3),5+size*2.2) end
end
function FX.jolt(self,amount) if not self.reduced then self.shake=math.max(self.shake,amount) end end
function FX.offset(self)
    if self.reduced or self.shake<=.01 then return V(0,0,0) end
    local s=self.shake
    return V(math.noise(self.clock*21,3.7)*s*1.5,0,math.noise(9.1,self.clock*21)*s*1.5)
end
-- Beam-like stroke: glow, body and white core that thin out together.
function FX.ray(self,a,b,width,tint,life)
    local length=(b-a).Magnitude;if length<.05 then return end
    if #self.rays>=limit(self).bolts then return end
    local ray={left=life,life=life,parts={}}
    local layers=(self.low or self.reduced) and {{1,.25,tint}} or {{3,.76,tint},{1.15,.22,tint},{.42,0,tint:Lerp(white,.85)}}
    for i,v in ipairs(layers) do
        local p=take(self,"block");p.Material=neon;p.Color=v[3];p.Size=V(width*v[1],width*v[1]*.5,length)
        p.CFrame=CFrame.lookAt((a+b)*.5+V(0,i*.05,0),b+V(0,i*.05,0));p.Transparency=v[2]
        ray.parts[i]={part=p,width=width*v[1],alpha=v[2],length=length}
    end
    table.insert(self.rays,ray);return ray
end
local function bolt(self,a,b,width,tint,length,impact,delay)
    if #self.bolts>=limit(self).bolts then return end
    local glow,core=take(self,"block"),take(self,"block")
    glow.Material=neon;core.Material=neon;glow.Color=tint;core.Color=tint:Lerp(white,.80);glow.Transparency=1;core.Transparency=1
    table.insert(self.bolts,{a=a,b=b,t=-(delay or 0),duration=math.clamp((b-a).Magnitude/170,.05,.22),width=width,length=length,glow=glow,core=core,tint=tint,impact=impact})
end
local function lightning(self,a,b,width,tint,life,branches)
    if #self.arcs>=limit(self).bolts*.4 then return end
    local n=math.clamp(math.floor((b-a).Magnitude/1.5),5,13);local arc={a=a,b=b,n=n,left=life,life=life,next=0,width=width,branches=self.low and 0 or branches,parts={}}
    for i=1,n*(self.low and 1 or 2)+arc.branches do
        local p=take(self,"block");p.Material=neon
        p.Color=i>n and i<=n*2 and not self.low and tint or tint:Lerp(white,.72);arc.parts[i]=p
    end
    table.insert(self.arcs,arc)
end
local function jag(self,arc)
    local dir=(arc.b-arc.a).Unit;local normal=V(dir.Z,0,-dir.X);local rng=self.rng;local from=arc.a
    local full=(arc.b-arc.a).Magnitude/arc.n
    for i=1,arc.n do
        local to=arc.a:Lerp(arc.b,i/arc.n);if i<arc.n then to+=normal*rng:NextNumber(-.55,.55)*math.min(1.5,full*.95) end
        local length=(to-from).Magnitude+arc.width*.5;local pose=CFrame.lookAt((from+to)*.5,to)
        arc.parts[i].Size=V(arc.width*.5,arc.width*.4,length);arc.parts[i].CFrame=pose*CFrame.new(0,.08,0)
        local glow=not self.low and arc.parts[arc.n+i];if glow and #arc.parts>=arc.n*2 then glow.Size=V(arc.width*1.9,arc.width*.4,length);glow.CFrame=pose end
        if arc.branches>0 and i<=arc.branches and #arc.parts>=arc.n*2+i then
            local tip=to+normal*(i%2==0 and -1 or 1)*rng:NextNumber(.8,1.8)+dir*rng:NextNumber(.2,1.1);local p=arc.parts[arc.n*2+i]
            p.Size=V(arc.width*.35,arc.width*.3,(tip-to).Magnitude);p.CFrame=CFrame.lookAt((tip+to)*.5,tip)
        end
        from=to
    end
end
local colors={pulse=Color3.fromRGB(76,226,255),seeker=Color3.fromRGB(120,220,255),arc=Color3.fromRGB(122,168,255),lance=Color3.fromRGB(190,140,255),
    execution=Color3.fromRGB(255,255,255),storm=Color3.fromRGB(98,237,177),prism_engine=Color3.fromRGB(205,130,255),fortress=Color3.fromRGB(91,222,247)}
FX.colors=colors
-- Rank 5 and rank 10 visibly upgrade each weapon.
function FX.tier(rank) return (rank or 1)>=10 and 3 or (rank or 1)>=5 and 2 or 1 end
function FX.weapon(self,event,rank)
    local a,b=V(event.x,.72,event.z),V(event.tx,.72,event.tz)
    if (b-a).Magnitude<.05 then return end
    local tint=colors[event.kind] or colors.pulse;local tier=FX.tier(rank);local kind=event.kind
    local dir=(b-a).Unit;local side=V(dir.Z,0,-dir.X)
    if self.reduced then FX.ray(self,a,b,.12+.05*tier,tint,.14);return end
    if kind=="arc" or kind=="storm" then
        lightning(self,a,b,.16+.07*tier,tint,.20+.04*tier,tier)
        if not self.quiet then FX.sparks(self,b.X,b.Z,tint,2+tier*2,9);pop(self,b.X,b.Z,1.0+.45*tier,tint,5+tier,.13) end
    elseif kind=="lance" or kind=="prism_engine" or kind=="fortress" then
        FX.ray(self,a,b,.20+.13*tier,tint,.22+.06*tier)
        if tier>=2 and not self.quiet and not self.low then for s=-1,1,2 do FX.ray(self,a+side*s*(.32+.12*tier),b+side*s*(.32+.12*tier),.07,white,.16) end end
        pop(self,a.X,a.Z,.8+.35*tier,tint,6,.15);if not self.quiet then pop(self,b.X,b.Z,1.1+.5*tier,tint,6+tier,.18) end
    else
        local width=.12+.035*tier;local length=1.5+.55*tier
        if tier==1 or kind~="pulse" then bolt(self,a,b,width,tint,length,tier)
        else
            for s=-1,1,2 do bolt(self,a+side*s*(.28+.16*tier),b+side*s*.22,width,tint,length,s==1 and tier or 0) end
            if tier==3 then bolt(self,a,b,width*1.5,tint:Lerp(white,.35),length*1.2,0,.03) end
        end
        if not self.quiet then emit(self,{x=a.X,z=a.Z-.3,y=.9,life=.08,s0=.35+.14*tier,s1=.12,c0=white,c1=tint,a0=.12}) end
    end
end
-- Projectiles are small models. Hostile shots keep their own hues and shapes.
local shots={}
function FX.shot(parent,spec,kind,hostile,tier)
    local c=spec.color;local key=table.concat({kind,hostile and 1 or 0,tier or 1,c[1],c[2],c[3]},"/")
    if shots[key] then local copy=shots[key]:Clone();copy.Parent=parent;return copy end
    local m=Instance.new("Model");m.Name="Shot"
    local tint=Color3.fromRGB(table.unpack(spec.color));local s=spec.size;local x,y,z=s[1],s[2],s[3]
    local zero=CFrame.new();local core
    if kind=="mine" then
        core=oval(m,V(x*1.15,y,z*1.15),char,zero,plastic)
        for i=0,1 do box(m,V(x*1.75,y*.4,.16),char:Lerp(white,.25),CFrame.Angles(0,math.pi/4+i*math.pi/2,0),plastic) end
        local light=oval(m,V(x*.62,y*1.1,z*.62),tint,CFrame.new(0,y*.35,0));light.Name="Glow"
    elseif kind=="void" then
        core=box(m,V(.62,.24,.62),tint,CFrame.Angles(0,math.pi/4,0));box(m,V(.42,.30,.42),char,CFrame.new(0,.04,0)*CFrame.Angles(0,math.pi/4,0),plastic)
        oval(m,V(.20,.36,.20),white,CFrame.new(0,.08,0));oval(m,V(.5,.16,1.7),tint,CFrame.new(0,-.08,.7),neon,.70)
    elseif kind=="slag" then
        core=oval(m,V(.72,.42,.92),tint,zero);oval(m,V(.44,.50,.52),Color3.fromRGB(255,232,130),CFrame.new(.05,.06,-.08));oval(m,V(.46,.36,.5),tint:Lerp(char,.35),CFrame.new(-.2,.02,.35),plastic)
    elseif spec.heavy then
        -- Missile: body, coloured nose and band, fins and flame.
        local g=hostile and 1 or 1+(tier-1)*.18;local body=hostile and Color3.fromRGB(76,62,72) or Color3.fromRGB(226,238,250)
        core=box(m,V(.24,.22,.92)*g,body,zero,plastic);oval(m,V(.25,.23,.56)*g,tint,CFrame.new(0,0,-.46*g));box(m,V(.27,.25,.12)*g,tint,CFrame.new(0,0,.12*g))
        box(m,V(.66,.07,.24)*g,body:Lerp(char,.35),CFrame.new(0,0,.36*g),plastic);oval(m,V(.24,.2,.95)*g,hostile and ember or tint:Lerp(white,.35),CFrame.new(0,0,.86*g),neon,.15)
        m:SetAttribute("Trail",true)
    elseif hostile then
        core=oval(m,V(x*1.05,y,z*.72),tint:Lerp(white,.72),zero);oval(m,V(x*2.1,y*.7,z*1.35),tint,CFrame.new(0,-.10,.05),neon,.40)
    else
        core=box(m,V(x*.55,y*.8,z*1.05),tint:Lerp(white,.72),zero);box(m,V(x*1.35,y*.5,z*1.35),tint,CFrame.new(0,-.08,.12),neon,.58)
    end
    m.PrimaryPart=core;shots[key]=m;local copy=m:Clone();copy.Parent=parent;return copy
end
function FX.trail(self,o,dt,x,z,hostile)
    if self.low or self.reduced or not o.instance:GetAttribute("Trail") then return end
    o.puff=(o.puff or 0)-dt;if o.puff>0 then return end
    o.puff=.05;emit(self,{x=x,z=z+(hostile and -.7 or .7),y=.2,life=.34,s0=.24,s1=.52,c0=hostile and ember or Color3.fromRGB(150,205,240),c1=smoke,a0=.45})
end
-- Hits on the pilot: a curved shield ripple, torn hull plating, or a solid block.
function FX.hit(self,kind,x,z)
    if kind=="blocked" then self.guard.flash=1 end
    if self.reduced then return end
    if kind=="hull" then
        FX.explode(self,x+self.rng:NextNumber(-.8,.8),z-.7,.95,Color3.fromRGB(255,86,70),nil,"impact");FX.jolt(self,.42);self.pulse=1
    elseif kind=="blocked" then
        FX.emit(self,x,z,Color3.fromRGB(120,255,190),"blocked");FX.sparks(self,x,z-2.8,Color3.fromRGB(150,255,205),12,17,math.pi,1.1);FX.jolt(self,.10)
    else
        -- Two curved bands light up along the front of the shield.
        for band=0,1 do for i=-4,4 do
            local a=i*.21;local r=2.75-band*.45;emit(self,{yaw=a+math.pi/2,x=x-math.sin(a)*r,z=z-math.cos(a)*r,y=.9,vx=-math.sin(a)*1.8,vz=-math.cos(a)*1.8,life=.32-band*.08,
                s0=(.34-math.abs(i)*.055)*(1-band*.4),s1=.03,l0=.62,l1=.70,c0=white,c1=colors.fortress,a0=band*.35})
        end end
        FX.jolt(self,.06)
    end
end
function FX.shieldBreak(self,x,z)
    FX.emit(self,x,z,colors.fortress,"shield");FX.sparks(self,x,z,colors.fortress,26,19);FX.jolt(self,.30)
end
function FX.cast(self,x,z,tint,role,wide)
    if self.reduced then return end
    FX.emit(self,x,z,tint,wide and "nova" or "cast")
    if role=="support" then
        -- Repair motes gather onto the ship instead of leaving it.
        for i=1,self.low and 5 or 14 do local a=i*2.4;emit(self,{x=x+math.sin(a)*4.2,z=z+math.cos(a)*4.2,y=1,vx=-math.sin(a)*8.5,vz=-math.cos(a)*8.5,life=.46,s0=.34,s1=.12,c0=tint,c1=white,delay=i*.014}) end
    else FX.sparks(self,x,z,tint,wide and 30 or 10,wide and 30 or 13) end
    if wide then FX.jolt(self,.22) end
end
-- Motes stream into a charging emitter, then the shot itself lands as one heavy ray.
function FX.charge(self,x,z,progress,tint,dt)
    if self.reduced then return end
    self.chargeNext=(self.chargeNext or 0)-dt;if self.chargeNext>0 then return end
    self.chargeNext=self.low and .12 or .045
    local a=self.rng:NextNumber(0,6.28);local r=2.6+1.6*progress
    emit(self,{streak=true,x=x+math.sin(a)*r,z=z+math.cos(a)*r,y=1,vx=-math.sin(a)*r*3.6,vz=-math.cos(a)*r*3.6,life=.26,s0=.12+.10*progress,s1=.05,c0=tint,c1=white})
    emit(self,{x=x,z=z,y=1.1,life=.12,s0=.4+1.7*progress,s1=.3+1.4*progress,c0=white,c1=tint,a0=.30})
end
local lift=V(0,1.4,0)
function FX.beam(self,a,b,tint)
    local ray=FX.ray(self,a+lift,b+lift,1.5,tint,.42);if ray then ray.hostile=true end
    if not self.reduced then FX.sparks(self,b.X,b.Z,tint,16,20);FX.jolt(self,.5) end
end
function FX.telegraph(self,index,a,b,progress,tint)
    local lane=self.lanes[index];local length=(b-a).Magnitude;if not lane or length<.1 then return end
    lane.seen=self.clock;lane.a=a;lane.b=b;lane.used=true
    local pose=CFrame.lookAt((a+b)*.5,b);local half=1.9-1.45*progress;local p=lane.parts
    lane.run=((lane.run or 0)+self.dt*(.5+1.4*progress))%1
    for i=1,6 do p[i].Color=tint end
    p[1].Size=V(half*2,.10,length);p[1].CFrame=pose;p[1].Transparency=.88-.30*progress
    for i=2,3 do p[i].Size=V(.13+.12*progress,.14,length);p[i].CFrame=pose*CFrame.new((i==2 and -1 or 1)*half,.05,0);p[i].Transparency=.45-.35*progress end
    -- Bars run down the lane toward the pilot, faster as the shot nears.
    for i=4,6 do
        if self.reduced then p[i].Transparency=1 else
            local t=(lane.run+(i-4)/3)%1
            p[i].Size=V(half*1.7,.13,.28);p[i].CFrame=pose*CFrame.new(0,.08,length*(.5-t));p[i].Transparency=.35+.35*t
        end
    end
end
-- Resolve whatever was being telegraphed: a landed shot or a broken one.
function FX.resolveBeam(self,fired,blocked,tint)
    local found=false
    for _,lane in ipairs(self.lanes) do
        if lane.a and self.clock-lane.seen<.6 then
            found=true
            if fired then local dir=(lane.b-lane.a).Unit;FX.beam(self,lane.a,blocked and lane.b-dir*2.7 or lane.b,tint) else FX.fizzle(self,lane.a.X,lane.a.Z) end
        end
        lane.a=nil
    end
    return found
end
function FX.fizzle(self,x,z) FX.emit(self,x,z,colors.fortress,"phase",.6);FX.sparks(self,x,z,colors.fortress,20,16) end
-- Bosses char, burn and trail smoke as their hull falls past each quarter.
function FX.wounds(self,o,ratio,dt)
    if self.reduced or not o.instance.PrimaryPart then return end
    local stage=ratio<.25 and 3 or ratio<.5 and 2 or ratio<.75 and 1 or 0
    o.wounds=o.wounds or {}
    if #o.wounds<stage*2 then
        if not o.plates then
            o.plates={};for _,p in ipairs(o.instance:GetChildren()) do if p:IsA("WedgePart") and p.Material~=neon and p.Size.Magnitude>1.6 then table.insert(o.plates,p) end end
        end
        while #o.wounds<stage*2 and #o.plates>0 do
            local p=table.remove(o.plates,self.rng:NextInteger(1,#o.plates));p.Color=char;table.insert(o.wounds,p)
            for _=1,4 do if #o.plates>0 then local extra=table.remove(o.plates,self.rng:NextInteger(1,#o.plates));extra.Color=extra.Color:Lerp(char,.75) end end
            -- A glowing breach stays in the hull and moves with it.
            local at=CFrame.new(p.Position.X,p.Position.Y+p.Size.Y*.5+.3,p.Position.Z)*CFrame.Angles(0,self.rng:NextNumber(0,3),0)
            for i=0,2 do box(o.instance,V(.24+.1*i,.16,1.5-i*.35),i==0 and hot or ember,at*CFrame.new(0,-.04*i,0)*CFrame.Angles(0,i*1.05,0)).Name="Breach" end
            FX.explode(self,p.Position.X,p.Position.Z,1.5,ember,nil,"impact")
        end
    end
    o.burn=(o.burn or 0)-dt
    if o.burn<=0 and #o.wounds>0 then
        o.burn=self.low and .30 or .13/#o.wounds
        local p=o.wounds[self.rng:NextInteger(1,#o.wounds)].Position;local side=self.rng:NextNumber(-.4,.4)
        emit(self,{x=p.X+side,z=p.Z,y=3.4,vx=side*2,vz=-4.5,life=.42,s0=.95,s1=.22,c0=hot,c1=ember,c2=cinder,a0=.05})
        if not self.low then emit(self,{x=p.X+side,z=p.Z-.4,y=3,vx=side,vz=-6,life=1.0,s0=.7,s1=2.1,c0=smoke,c1=smoke,a0=.55,material=plastic}) end
    end
end
function FX.distress(self,x,z,dt)
    if self.reduced then return end
    self.distressNext=(self.distressNext or 0)-dt;if self.distressNext>0 then return end
    self.distressNext=self.low and .30 or .11;local side=self.rng:NextNumber(-.9,.9)
    emit(self,{x=x+side,z=z+.8,y=.8,vz=3,life=.30,s0=.42,s1=.1,c0=hot,c1=ember,a0=.15})
    if not self.low then emit(self,{x=x+side,z=z+1.1,y=.6,vz=5,life=.75,s0=.4,s1=1.2,c0=smoke,c1=smoke,a0=.5,material=plastic}) end
end
-- Destroyed ships are held until their server event arrives in the same update.
function FX.hold(self,id,o) self.corpses[id]=o end
function FX.release(self) for id,o in pairs(self.corpses) do o.instance:Destroy();self.corpses[id]=nil end end
function FX.destroyed(self,event,tint,boss,size)
    local o=event.target and self.corpses[event.target];local model=o and o.instance
    if self.reduced then return end
    if boss and model and not self.finale then
        self.corpses[event.target]=nil
        self.finale={model=model,x=event.x,z=event.z,t=0,next=0,tint=tint,base=model:GetPivot()};FX.jolt(self,.35);return
    end
    if not size then
        local extents=model and model:GetExtentsSize();size=extents and math.clamp(math.max(extents.X,extents.Z)*.34,.9,3.0) or .8
    end
    FX.explode(self,event.x,event.z,size,tint,model,event.heavy and "boss" or "light")
    if event.heavy then FX.jolt(self,.35) end
end
-- The pilot's own ship is lost: same wreckage, shorter hold.
function FX.lost(self,x,z,tint,model)
    if self.reduced then return end
    FX.explode(self,x,z,2.4,tint,model,"boss");FX.jolt(self,.8);self.finale={blown=true,t=1.0}
end
function FX.finishing(self) return self.finale~=nil end
local function finaleStep(self,dt)
    local f=self.finale;if not f then return end
    f.t+=dt
    if not f.blown then
        local k=math.min(1,f.t/1.15)
        f.model:PivotTo(f.base*CFrame.new(math.noise(f.t*18,1)*.5*k,-.4*k,math.noise(2,f.t*18)*.5*k)*CFrame.Angles(0,.16*k,.22*k))
        f.next-=dt
        if f.next<=0 then
            f.next=.13-.05*k;local a,d=self.rng:NextNumber(0,6.28),self.rng:NextNumber(.5,4.2)
            FX.explode(self,f.x+math.sin(a)*d,f.z+math.cos(a)*d,.9+k,f.tint);FX.jolt(self,.18+.2*k)
        end
        if k>=1 then
            f.blown=true
            pop(self,f.x,f.z,11,hot,16,.34)
            FX.explode(self,f.x,f.z,4.6,ember,f.model,"boss");FX.emit(self,f.x,f.z,white,"phase",1.7);FX.jolt(self,1);f.model:Destroy()
        end
    elseif f.t>=2.1 then self.finale=nil end
end
function FX.shield(self,state,x,z,dt)
    local g=self.guard;local want=state=="guard" and 1 or state=="barrier" and .5 or 0
    g.level+=(want-g.level)*math.min(1,dt*14);g.flash=math.max(0,g.flash-dt*3)
    local shown=math.max(g.level,g.flash);local tint=(state=="barrier" and colors.fortress or Color3.fromRGB(92,240,214)):Lerp(white,g.flash*.7)
    local r=2.75+.35*g.flash;local turn=self.reduced and 0 or self.clock*.7
    for i,p in ipairs(g.bars) do
        p.Transparency=1-.88*shown
        if shown>.01 then local a=turn+i*math.pi/3;p.Color=tint;p.Size=V(.15+.16*g.flash,.12,2*r*math.tan(math.pi/6)*1.02);p.CFrame=CFrame.new(x+math.cos(a)*r,-.35,z+math.sin(a)*r)*CFrame.Angles(0,-a,0) end
    end
    g.fill.Color=tint;g.fill.Size=V(.10,r*2,r*2);g.fill.CFrame=CFrame.new(x,-.6,z)*CFrame.Angles(0,0,math.pi/2);g.fill.Transparency=1-(.14*g.level+.20*g.flash)
end
local function ringStep(self,dt)
    for _,v in ipairs(self.slots) do
        if v.left>0 then
            v.left=math.max(0,v.left-dt);local fade=v.left/v.life
            local radius=.5+v.radius*(v.style=="arrival" and fade or (1-fade^2.6));local width=v.spec.band*(.3+.9*fade)
            local length=2*(radius+width*.5)*math.tan(math.pi/segments)+.02
            for i,p in ipairs(v.ring) do
                local a=i*math.pi*2/segments;p.Size=V(width,.10,length)
                p.CFrame=CFrame.new(v.x+math.cos(a)*radius,.5,v.z+math.sin(a)*radius)*CFrame.Angles(0,-a,0);p.Transparency=1-.85*fade
            end
            v.halo.Size=V(.10,radius*2,radius*2);v.halo.CFrame=CFrame.new(v.x,-.5,v.z)*CFrame.Angles(0,0,math.pi/2);v.halo.Transparency=1-v.spec.glow*fade
            if v.left<=0 then for _,p in ipairs(v.ring) do p.Transparency=1 end;v.halo.Transparency=1 end
        end
    end
end
function FX.tick(self,dt)
    self.dt=dt;self.clock+=dt;self.shake=self.shake*math.exp(-dt*7);self.pulse=math.max(0,self.pulse-dt*2.6)
    finaleStep(self,dt);ringStep(self,dt)
    for _,lane in ipairs(self.lanes) do
        if not lane.used and lane.shown then for _,p in ipairs(lane.parts) do p.Transparency=1 end end
        lane.shown=lane.used;lane.used=false
    end
    -- A charging hostile beam owns the visual channel, so friendly fire dims.
    local dim=self.quiet and .35 or 1
    for i=#self.particles,1,-1 do
        local v=self.particles[i]
        if v.delay>0 then v.delay-=dt else
            v.left-=dt
            if v.left<=0 then give(self,v.kind,v.part);self.particles[i]=self.particles[#self.particles];self.particles[#self.particles]=nil
            else
                local k=1-v.left/v.life;local slow=math.exp(-v.drag*dt);v.vx*=slow;v.vz*=slow;v.x+=v.vx*dt;v.z+=v.vz*dt
                local s=v.s0+(v.s1-v.s0)*(1-(1-k)^2);local p=v.part
                if v.streak then
                    local speed=math.sqrt(v.vx*v.vx+v.vz*v.vz);p.Size=V(s,s,math.max(s,speed*.055))
                    p.CFrame=CFrame.new(v.x,v.y,v.z)*CFrame.Angles(0,math.atan2(v.vx,v.vz),0)
                elseif v.yaw then p.Size=V(s,s*.5,v.l0+(v.l1-v.l0)*k);p.CFrame=CFrame.new(v.x,v.y,v.z)*CFrame.Angles(0,v.yaw,0)
                else p.Size=V(s,s,s);p.CFrame=CFrame.new(v.x,v.y,v.z) end
                p.Color=v.c2 and (k<.35 and v.c0:Lerp(v.c1,k/.35) or v.c1:Lerp(v.c2,(k-.35)/.65)) or v.c0:Lerp(v.c1,math.min(1,k*1.5));p.Transparency=1-(1-v.a0)*(1-k*k)
            end
        end
    end
    for i=#self.bolts,1,-1 do
        local v=self.bolts[i];v.t+=dt
        if v.t>=v.duration then
            give(self,"block",v.glow);give(self,"block",v.core);table.remove(self.bolts,i)
            if v.impact>0 and not self.quiet then
                FX.sparks(self,v.b.X,v.b.Z,v.tint,1+v.impact,8);pop(self,v.b.X,v.b.Z,.55+.28*v.impact,v.tint,4+v.impact,.10)
            end
        elseif v.t>0 then
            local distance=(v.b-v.a).Magnitude;local head=distance*v.t/v.duration;local tail=math.max(0,head-v.length);local dir=(v.b-v.a).Unit
            local a,b=v.a+dir*tail,v.a+dir*math.max(tail+.05,head);local pose=CFrame.lookAt((a+b)*.5,b);local length=(b-a).Magnitude
            v.glow.Size=V(v.width*2.7,v.width,length*1.06);v.glow.CFrame=pose*CFrame.new(0,-.08,0);v.glow.Transparency=1-.42*dim
            v.core.Size=V(v.width,v.width,length);v.core.CFrame=pose;v.core.Transparency=1-dim
        end
    end
    for i=#self.rays,1,-1 do
        local v=self.rays[i];v.left-=dt
        if v.left<=0 then for _,q in ipairs(v.parts) do give(self,"block",q.part) end;table.remove(self.rays,i)
        else
            local f=v.left/v.life
            for _,q in ipairs(v.parts) do local w=q.width*(.25+.75*f);q.part.Size=V(w,w*.5,q.length);q.part.Transparency=1-(1-q.alpha)*math.sqrt(f)*(v.hostile and 1 or dim) end
        end
    end
    for i=#self.arcs,1,-1 do
        local v=self.arcs[i];v.left-=dt;v.next-=dt
        if v.left<=0 then for _,p in ipairs(v.parts) do give(self,"block",p) end;table.remove(self.arcs,i)
        else
            if v.next<=0 then v.next=.045;jag(self,v) end
            local f=math.sqrt(v.left/v.life)*dim
            for j,p in ipairs(v.parts) do p.Transparency=1-f*(j>v.n and j<=v.n*2 and .38 or 1) end
        end
    end
    for i=#self.chunks,1,-1 do
        local v=self.chunks[i];v.left-=dt
        if v.left<=0 then v.part:Destroy();table.remove(self.chunks,i)
        else
            local k=1-v.left/v.life;local slow=math.exp(-1.1*dt);v.vx*=slow;v.vz*=slow;v.x+=v.vx*dt;v.z+=v.vz*dt
            v.part.CFrame=CFrame.new(v.x,v.y,v.z)*CFrame.fromAxisAngle(v.axis,v.spin*dt)*v.part.CFrame.Rotation
            v.part.Color=v.color:Lerp(char,k*.8);v.part.Transparency=math.clamp((k-.6)/.4,0,1)
            v.next-=dt
            if v.burn and v.next<=0 and k<.7 then v.next=.07;emit(self,{x=v.x,z=v.z,y=.3,life=.30,s0=.34,s1=.10,c0=hot,c1=ember,a0=.2}) end
        end
    end
end
function FX.clear(self)
    for _,v in ipairs(self.slots) do v.left=0;for _,p in ipairs(v.ring) do p.Transparency=1 end;v.halo.Transparency=1 end
    for _,v in ipairs(self.particles) do give(self,v.kind,v.part) end;table.clear(self.particles)
    for _,v in ipairs(self.bolts) do give(self,"block",v.glow);give(self,"block",v.core) end;table.clear(self.bolts)
    for _,v in ipairs(self.rays) do for _,q in ipairs(v.parts) do give(self,"block",q.part) end end;table.clear(self.rays)
    for _,v in ipairs(self.arcs) do for _,p in ipairs(v.parts) do give(self,"block",p) end end;table.clear(self.arcs)
    for _,v in ipairs(self.chunks) do v.part:Destroy() end;table.clear(self.chunks)
    if self.finale then if self.finale.model then self.finale.model:Destroy() end;self.finale=nil end
    for _,lane in ipairs(self.lanes) do lane.a=nil;lane.used=false;for _,p in ipairs(lane.parts) do p.Transparency=1 end end
    FX.release(self);self.shake=0;self.pulse=0;self.quiet=false
end
return FX
