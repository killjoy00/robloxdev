-- Local depth-only cabin damage; no knowledge of hidden failure.
local D={}
local C=Color3.fromRGB
local function part(root,name,color,shape)
 local p=Instance.new("Part");p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Material=Enum.Material.SmoothPlastic;p.Color=color;p.Shape=shape or Enum.PartType.Block;p.Transparency=1;p.Size=Vector3.one*.1;p.Parent=root;return p
end
local function segment(p,a,b,width)
 local dist=(b-a).Magnitude;if dist<.01 then p.Transparency=1;return end
 p.Size=Vector3.new(dist,width,width);p.CFrame=CFrame.lookAt((a+b)/2,b)*CFrame.Angles(0,math.pi/2,0);p.Transparency=0
end
local function crack(root,x,y,start,sign)
 local paths={{Vector3.new(x,y,-22.22),Vector3.new(x+sign*.65,y-1.4,-22.22),Vector3.new(x-sign*.6,y-2.7,-22.22),Vector3.new(x+sign*.5,y-4.3,-22.22),Vector3.new(x-sign*.2,y-6.5,-22.22)},{Vector3.new(x+sign*.65,y-1.4,-22.20),Vector3.new(x+sign*2.1,y-1.9,-22.20),Vector3.new(x+sign*3.0,y-1.3,-22.20)},{Vector3.new(x-sign*.6,y-2.7,-22.18),Vector3.new(x-sign*2.2,y-3.2,-22.18),Vector3.new(x-sign*3.2,y-4.8,-22.18)}}
 local cracks={};for k,pts in ipairs(paths)do for i=1,#pts-1 do local q=part(root,"Growing window fracture",C(51,105,131),Enum.PartType.Cylinder);local highlight=part(root,"Fracture highlight",C(218,246,229),Enum.PartType.Cylinder);table.insert(cracks,{p=q,h=highlight,a=pts[i],b=pts[i+1],at=(i-1)/(#pts-1)+ (k-1)*.26,span=1/(#pts-1)})end end
 return {start=start,segments=cracks}
end
function D.new(root)
 local f=Instance.new("Folder");f.Name="WhimsicalHullDamage";f.Parent=root
 local self={root=f,cracks={},ribs={},pipes={},jets={},last=0}
 for _,a in ipairs({{-14,18,240,-1},{15,18,365,1},{4,17,470,-1},{-27,10,555,1},{28,11,615,-1}})do table.insert(self.cracks,crack(f,a[1],a[2],a[3],a[4]))end
 for _,x in ipairs({-11,11})do local ribs={};for i=1,10 do ribs[i]=part(f,"Buckling hull rib",C(91,161,167),Enum.PartType.Cylinder)end;table.insert(self.ribs,{x=x,segments=ribs})end
 for _,x in ipairs({-26,26})do local p=part(f,"Rattling pipe",C(83,152,162),Enum.PartType.Cylinder);local clips={};for i=1,3 do clips[i]=part(f,"Loose pipe collar",C(238,221,179),Enum.PartType.Cylinder)end;table.insert(self.pipes,{p=p,clips=clips,x=x})end
 for i,a in ipairs({{-31,17,-14,350},{31,17,-14,435},{-11,19,-20,550},{11,19,-20,630}})do
  local source=Vector3.new(a[1],a[2],a[3]);local droplets={};for j=1,16 do droplets[j]=part(f,"Water spray",C(178,237,240),Enum.PartType.Ball)end
  table.insert(self.jets,{source=source,start=a[4],sign=a[1]<0 and 1 or -1,drops=droplets})
 end
 return self
end
function D.frame(self,depth,reduced,active)
 local now=os.clock();if now-self.last<.035 then return end;self.last=now
 depth=active and depth or 100;local t=reduced and .22 or now;local stress=math.clamp((depth-100)/600,0,1)
 for _,g in ipairs(self.cracks)do local growth=math.clamp((depth-g.start)/130,0,1);for _,v in ipairs(g.segments)do local q=math.clamp((growth-v.at)/v.span,0,1);if q<=0 then v.p.Transparency=1;v.h.Transparency=1 else local endPos=v.a:Lerp(v.b,q);segment(v.p,v.a,endPos,.16);local offset=Vector3.new(.06,0,.045);segment(v.h,v.a+offset,endPos+offset,.075);v.h.Transparency=.25 end end end
 for _,g in ipairs(self.ribs)do for i,p in ipairs(g.segments)do if depth<200 then p.Transparency=1 else local function pt(k)local a=k/10;return Vector3.new(g.x-(g.x<0 and -1 or 1)*math.sin(a*math.pi)*(stress*2.0+(reduced and 0 or math.sin(t*15)*.12)),4+a*16,-21.95)end;segment(p,pt(i-1),pt(i),.65)end end end
 for _,g in ipairs(self.pipes)do local x=g.x;local tilt=reduced and 0 or math.sin(t*(8+stress*13)+x)*stress*.48;local a=Vector3.new(x-3,22+tilt,-15);local b=Vector3.new(x+3,22-tilt,-15);segment(g.p,a,b,.52);g.p.Transparency=depth>=200 and 0 or 1;for i,p in ipairs(g.clips)do local q=a:Lerp(b,i/4);segment(p,q-Vector3.new(.18,0,0),q+Vector3.new(.18,0,0),.78);p.Transparency=depth>=200 and 0 or 1 end end
 for _,g in ipairs(self.jets)do local power=math.clamp((depth-g.start+40)/250,0,1);for i,p in ipairs(g.drops)do if depth<g.start or i>4+math.floor(power*12)then p.Transparency=1 else local a=(t*(.65+power*.9)+i/16)%1;local dx=g.sign*(.25+a*(1.5+power*4));p.Position=g.source+Vector3.new(dx,-a*a*(3+power*6),a*.8+math.sin(i*2)*.32);p.Size=Vector3.new(.1+power*.12,.15+power*.26,.1+power*.12);p.Transparency=.17+a*.48 end end end
end
return D
