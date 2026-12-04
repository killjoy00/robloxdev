-- Separate, permanent studio lobby outside every arena/theme footprint.
local L={}
L.Bounds={minX=-39,maxX=39,minZ=88,maxZ=148}
L.Spawn={x=0,z=133}
L.Gate={x=0,z=94}
L.Stations={
    {id="practice",name="PRACTICE ARCADE",sub="3 questions • earn a chime",x=-25,z=101,color={94,231,196}},
    {id="daily",name="DAILY SHOW",sub="One official attempt",x=-25,z=117,color={101,169,255}},
    {id="club",name="CONTESTANT CLUB",sub="Missions • trophies • season",x=-25,z=133,color={174,132,255}},
    {id="prizes",name="PRIZE GALLERY",sub="Collect • unlock • equip",x=25,z=101,color={255,210,104}},
    {id="career",name="DRESSING ROOM",sub="Outfits • pets • effects",x=25,z=117,color={255,132,183}},
    {id="friends",name="FRIENDS LOUNGE",sub="Host a private show",x=25,z=133,color={110,218,243}},
}
L.Stars={studio={x=-34,z=94},spotlight={x=12,z=91},podium={x=33,z=110},seats={x=-34,z=140},host={x=7,z=144}}
function L.contains(x,z)
    local b=L.Bounds;return x>=b.minX and x<=b.maxX and z>=b.minZ and z<=b.maxZ
end
function L.canQueue(phase,participant)
    return not participant or phase=="waiting" or phase=="lobby" or phase=="results"
end
function L.eligible(autoJoin,departing,holding,daily,practice)
    return autoJoin~=false and not departing and not holding and not daily and not practice
end
function L.spawn(index)
    return ((math.max(1,index)-1)%5-2)*3,L.Spawn.z+math.floor((math.max(1,index)-1)/5)%3*2
end
return L
