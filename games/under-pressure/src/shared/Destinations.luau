-- Pure presentation: round chooses a destination; public depth shades it.
local D={}
D.themes={
 {name="Kelp Carnival",water={156,235,221},deep={38,124,145},accent={230,255,206}},
 {name="Coral Crossing",water={173,232,243},deep={57,120,174},accent={255,240,186}},
 {name="The Sunken Snack Bar",water={197,223,213},deep={76,119,143},accent={255,229,187}},
 {name="Jellyfish Parade",water={212,201,238},deep={70,91,158},accent={255,224,250}},
 {name="Midnight Canyon",water={126,175,195},deep={41,59,109},accent={164,234,220}},
 {name="Deep Trouble",water={124,173,219},deep={48,60,133},accent={199,246,228}},
}
function D.at(round)return D.themes[math.clamp(math.floor(tonumber(round) or 1),1,6)]end
function D.launch(age,lane,reduced)
 local a=reduced and .48 or math.clamp(age/2.15,0,1);local r=math.clamp((a-.13)/.87,0,1)
 return {a=a,rise=r*r*(3-2*r),kick=math.sin(math.clamp(a/.22,0,1)*math.pi),tilt=math.sin(r*math.pi)*.15*(lane%2==0 and 1 or -1),visible=age>=0 and age<2.15}
end
function D.collapse(age,reduced)
 local a=reduced and 1 or math.clamp(age/1.65,0,1);local s=math.clamp(a/.29,0,1)
 return {a=a,squeeze=s,burst=math.clamp((a-.29)/.71,0,1),scale=math.max(.025,1-s*s*.975),showHull=a<.29}
end
return D
