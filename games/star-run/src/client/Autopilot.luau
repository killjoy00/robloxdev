-- Flies the player's ship on screen along the same seeded course the server uses,
-- so it moves smoothly between updates and can show where it is about to go.
local Course=require(game:GetService("ReplicatedStorage").Shared.Course)
local A={}
local Dots=11
local Ahead=2 -- seconds of path shown, as in the original game
local hidden=CFrame.new(0,-400,0)
function A.new(world,color)
    local self={x=Course.Home.x,z=Course.Home.z,heading=0,bank=0,t=0,dots={},wings={}}
    for i=1,Dots do
        local p=Instance.new("Part");p.Name="PathDot";p.Shape=Enum.PartType.Ball;p.Size=Vector3.new(.26,.26,.26);p.Color=color
        p.Material=Enum.Material.Neon;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
        p.CFrame=hidden;p.Parent=world;self.dots[i]=p
    end
    return self
end
function A.observe(self,r)
    local c=r and r.course
    if not c then self.course=nil;self.key=nil;self.run=r;return end
    local key=table.concat({c.seed,c.ship,tostring(c.wing)},"/")
    if key~=self.key or r.t<self.t-1 then self.key=key;self.course=Course.new(c.seed,c.ship,c.wing);self.t=r.t end
    self.run=r;self.since=0
end
function A.tick(self,dt,combat,beam,still)
    local r=self.run
    if not self.course then self.x=Course.Home.x;self.z=Course.Home.z;self.heading=0;self.bank=0
    else
        if combat then
            -- Run ahead of the last update at flight speed, easing out any drift.
            local speed=r.speed or 1
            self.since=math.min(.3,self.since+dt)
            self.t+=dt*speed
            self.t+=(r.t+self.since*speed-self.t)*(1-math.exp(-dt*6))
        end
        self.x,self.z=Course.at(self.course,self.t)
        local ahead=Course.at(self.course,self.t+.12);local behind=Course.at(self.course,self.t-.12)
        local drift=combat and not still and (ahead-behind)/.24 or 0
        local k=1-math.exp(-dt*9)
        self.heading+=(math.clamp(-drift*.034,-.30,.30)-self.heading)*k
        self.bank+=(math.clamp(-drift*.075,-.62,.62)-self.bank)*k
    end
    for i,p in ipairs(self.dots) do
        if self.course and combat then
            local x,z=Course.at(self.course,self.t+.18+(Ahead-.18)*i/Dots)
            p.CFrame=CFrame.new(x,-.5,z);p.Transparency=(beam and .25 or .55)+(i/Dots)*(beam and .45 or .38)
        elseif p.CFrame~=hidden then p.CFrame=hidden end
    end
end
-- Shots are recorded where the ship was on the server; draw them from where it is now.
function A.shift(self,r) return self.x-(r.shipX or self.x),self.z-(r.shipZ or self.z) end
return A
