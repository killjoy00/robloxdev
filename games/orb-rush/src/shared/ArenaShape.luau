-- Playable outline of each arena, in studs on the floor plane (x, z; north
-- is -z). The square 114-stud field is cut into a distinct silhouette per
-- arena. The bank, spawn ring, vault stops, raised decks, flight rings,
-- mechanisms and bank-cut runways all stay inside (tests/rules.luau).
-- Pure: geometry only, no instances.
local S={}
S.Edge=57 -- inner face of the original square boundary
local E=S.Edge
local function arc(out,cx,cz,r,a0,a1,n)
    for i=0,n do
        local a=a0+(a1-a0)*i/n
        table.insert(out,{cx+r*math.cos(a),cz+r*math.sin(a)})
    end
end
local function mirrorX(points)
    local out=table.clone(points)
    for i=#points,1,-1 do table.insert(out,{-points[i][1],points[i][2]}) end
    return out
end
local function mirrorZ(points)
    local out=table.clone(points)
    for i=#points,1,-1 do table.insert(out,{points[i][1],-points[i][2]}) end
    return out
end
local outlines={}
do -- Neon Stadium: a rounded racing oval.
    local r=36; local c=E-r; local p={}
    arc(p,c,c,r,0,math.pi/2,8); arc(p,-c,c,r,math.pi/2,math.pi,8)
    arc(p,-c,-c,r,math.pi,1.5*math.pi,8); arc(p,c,-c,r,1.5*math.pi,2*math.pi,8)
    outlines.stadium=p
end
-- Lost Temple: a stepped cross of four courts.
outlines.temple=mirrorZ(mirrorX({{E,37},{37,37},{37,47},{30,47},{30,E}}))
-- Reactor Core: a chamfered containment octagon.
outlines.reactor={{E,-29},{E,29},{29,E},{-29,E},{-E,29},{-E,-29},{-29,-E},{29,-E}}
-- Frost Station: a jagged, asymmetric ice floe with inlets.
outlines.frost={{-30,-E},{-6,-E},{0,-48},{7,-E},{28,-E},{44,-50},{E,-34},{E,-10},{53,-4},{E,4},{E,40},{46,52},{30,E},{8,E},{-10,E},{-20,51},{-34,E},{-46,50},{-E,40},{-E,32},{-50,27},{-E,22},{-E,-30},{-48,-46}}
-- Sunset Harbor: two north dock fingers around a slip, a west boat slip and
-- cut southern quays.
outlines.harbor={{-11,-41},{-11,-E},{-48,-E},{-48,-30},{-E,-30},{-E,-16},{-47,-16},{-47,16},{-E,16},{-E,44},{-40,E},{40,E},{E,44},{E,-30},{48,-30},{48,-E},{11,-E},{11,-41}}
-- Sky Circuit: floating islands with open-air bays at every corner and a
-- southern rift.
outlines.sky={{-26,-E},{30,-E},{30,-26},{E,-26},{E,36},{44,40},{24,40},{24,47},{-9,47},{-9,E},{-46,E},{-46,18},{-E,18},{-E,-34},{-38,-40},{-26,-40}}
local function area(poly)
    local a=0
    for i=1,#poly do
        local p,q=poly[i],poly[i%#poly+1]
        a+=p[1]*q[2]-q[1]*p[2]
    end
    return a/2
end
-- Positive signed area everywhere, so the interior is left of each edge
-- and the outward normal of edge (dx,dz) is (dz,-dx).
for id,poly in pairs(outlines) do
    if area(poly)<0 then
        local r={}; for i=#poly,1,-1 do table.insert(r,poly[i]) end
        outlines[id]=r
    end
end
S.Outline=outlines
function S.has(id) return outlines[id]~=nil end
function S.area(id) return area(outlines[id]) end
function S.inside(id,x,z)
    local poly=outlines[id]
    if not poly then return math.abs(x)<=E and math.abs(z)<=E end
    local c=false
    local n=#poly
    for i=1,n do
        local a,b=poly[i],poly[i%n+1]
        if (a[2]>z)~=(b[2]>z) and x<a[1]+(z-a[2])*(b[1]-a[1])/(b[2]-a[2]) then c=not c end
    end
    return c
end
local function segment(px,pz,a,b)
    local dx,dz=b[1]-a[1],b[2]-a[2]
    local t=math.clamp(((px-a[1])*dx+(pz-a[2])*dz)/(dx*dx+dz*dz),0,1)
    local ex,ez=px-a[1]-t*dx,pz-a[2]-t*dz
    return math.sqrt(ex*ex+ez*ez)
end
-- Signed distance to the outline: positive inside, negative outside.
function S.margin(id,x,z)
    local poly=outlines[id]
    if not poly then
        local d=E-math.max(math.abs(x),math.abs(z))
        return d
    end
    local best=math.huge
    for i=1,#poly do best=math.min(best,segment(x,z,poly[i],poly[i%#poly+1])) end
    return S.inside(id,x,z) and best or -best
end
-- Wall runs: one per outline edge with its outward normal and whether
-- each end is a convex corner (walls only extend past convex corners).
function S.edges(id)
    local poly=outlines[id]; local n=#poly; local out={}
    local function turn(i)
        local p,q,r=poly[(i-2)%n+1],poly[i],poly[i%n+1]
        return (q[1]-p[1])*(r[2]-q[2])-(q[2]-p[2])*(r[1]-q[1])
    end
    for i=1,n do
        local a,b=poly[i],poly[i%n+1]
        local dx,dz=b[1]-a[1],b[2]-a[2]
        local len=math.sqrt(dx*dx+dz*dz)
        table.insert(out,{a=a,b=b,len=len,dx=dx/len,dz=dz/len,nx=dz/len,nz=-dx/len,
            convexA=turn(i)>0,convexB=turn(i%n+1)>0})
    end
    return out
end
-- Ear-clipping triangulation of the walkable floor.
local cache={}
function S.triangles(id)
    if cache[id] then return cache[id] end
    local poly=outlines[id]
    local index={}; for i=1,#poly do index[i]=i end
    local tris={}
    local function cross(o,a,b) return (a[1]-o[1])*(b[2]-o[2])-(a[2]-o[2])*(b[1]-o[1]) end
    local function contains(a,b,c,p)
        return cross(a,b,p)>=-1e-9 and cross(b,c,p)>=-1e-9 and cross(c,a,p)>=-1e-9
    end
    local guard=0
    while #index>3 and guard<10000 do
        guard+=1
        local clipped=false
        for k=1,#index do
            local ia,ib,ic=index[(k-2)%#index+1],index[k],index[k%#index+1]
            local a,b,c=poly[ia],poly[ib],poly[ic]
            if cross(a,b,c)>1e-9 then
                local ear=true
                for _,j in ipairs(index) do
                    if j~=ia and j~=ib and j~=ic and contains(a,b,c,poly[j]) then ear=false; break end
                end
                if ear then
                    table.insert(tris,{a,b,c}); table.remove(index,k); clipped=true; break
                end
            end
        end
        if not clipped then break end
    end
    assert(#index==3,"arena outline is not a simple polygon: "..tostring(id))
    table.insert(tris,{poly[index[1]],poly[index[2]],poly[index[3]]})
    cache[id]=tris
    return tris
end
-- Outermost walkable x on row z, scanning in from the square edge.
function S.edgeX(id,side,z)
    for x=E,0,-.25 do if S.inside(id,side*x,z) then return side*x end end
    return 0
end
-- True when an axis-aligned footprint stays at least `margin` outside the
-- walkable outline (scenery that must never overhang the field).
function S.boxClear(id,cx,cz,hx,hz,margin)
    margin=margin or 0
    local steps=math.max(2,math.ceil(math.max(hx,hz)*2/3))
    for i=0,steps do for j=0,steps do
        local x=cx-hx+2*hx*i/steps; local z=cz-hz+2*hz*j/steps
        if S.margin(id,x,z)>-margin then return false end
    end end
    for _,p in ipairs(outlines[id] or {}) do
        if math.abs(p[1]-cx)<hx+margin and math.abs(p[2]-cz)<hz+margin then return false end
    end
    return true
end
return S
