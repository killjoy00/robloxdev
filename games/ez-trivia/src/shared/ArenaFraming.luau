-- Perspective fit of the complete answer area into the unoccupied screen rectangle.
-- Inputs are screen-space limits divided by measured focal lengths (x right, y up).
local F={}
F.pitch=math.rad(77)
local sin,cos=math.sin(F.pitch),math.cos(F.pitch)
local points={}
for _,x in ipairs({-31,31}) do
    for _,z in ipairs({-31,31}) do
        for _,y in ipairs({0,7}) do
            table.insert(points,{x=x,u=y*cos-z*sin,d=-y*sin-z*cos})
        end
    end
end
function F.bounds(distance,xmin,xmax,ymin,ymax)
    local lx,hx,ly,hy=-math.huge,math.huge,-math.huge,math.huge
    for _,p in ipairs(points) do
        local depth=distance+p.d
        if depth<=1 then return nil end
        lx=math.max(lx,p.x-xmax*depth);hx=math.min(hx,p.x-xmin*depth)
        ly=math.max(ly,p.u-ymax*depth);hy=math.min(hy,p.u-ymin*depth)
    end
    if lx>hx or ly>hy then return nil end
    return (lx+hx)/2,(ly+hy)/2
end
function F.fit(xmin,xmax,ymin,ymax)
    assert(xmax>xmin and ymax>ymin,"invalid visible arena region")
    local low,high=24,100
    while F.bounds(high,xmin,xmax,ymin,ymax)==nil and high<10000 do high*=2 end
    assert(F.bounds(high,xmin,xmax,ymin,ymax)~=nil,"cannot fit answer area")
    for _=1,22 do
        local mid=(low+high)/2
        if F.bounds(mid,xmin,xmax,ymin,ymax)~=nil then high=mid else low=mid end
    end
    local distance=high*1.025
    local x,y=F.bounds(distance,xmin,xmax,ymin,ymax)
    return distance,x,y
end
function F.project(x,y,z,distance,shiftX,shiftY)
    local depth=distance-y*sin-z*cos
    return (x-shiftX)/depth,(y*cos-z*sin-shiftY)/depth
end
return F
