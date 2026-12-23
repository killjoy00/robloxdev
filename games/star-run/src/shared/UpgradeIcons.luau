-- Line icons for upgrade cards, drawn on a 24-unit grid. No image assets.
-- A stroke is a list of points; `closed` joins the last point to the first and
-- `dot` is a filled circle {x,y,radius}.
local I={}
local function line(...) return {points={...}} end
local function shape(...) return {points={...},closed=true} end
local function dot(x,y,r) return {dot=true,x=x,y=y,r=r or 1.4} end
local function arc(x,y,r,from,to)
    local points={}
    local steps=math.max(3,math.ceil(math.abs(to-from)/24))
    for i=0,steps do
        local a=math.rad(from+(to-from)*i/steps)
        table.insert(points,x+math.cos(a)*r);table.insert(points,y+math.sin(a)*r)
    end
    return {points=points}
end
local function ring(x,y,r)
    local s=arc(x,y,r,0,337.5);s.points=table.clone(s.points);s.closed=true;return s
end
local function rays(x,y,from,to,count,offset)
    local list={}
    for i=1,count do
        local a=math.rad((offset or 0)+i*360/count)
        table.insert(list,line(x+math.cos(a)*from,y+math.sin(a)*from,x+math.cos(a)*to,y+math.sin(a)*to))
    end
    return list
end
local function join(...)
    local list={}
    for _,part in ipairs({...}) do
        if part.points or part.dot then table.insert(list,part) else for _,s in ipairs(part) do table.insert(list,s) end end
    end
    return list
end
-- Repeats a drawing at another size and place.
local function moved(list,scale,x,y)
    local out={}
    for _,s in ipairs(list) do
        if s.dot then table.insert(out,dot(s.x*scale+x,s.y*scale+y,s.r*scale))
        else
            local points={}
            for i=1,#s.points,2 do table.insert(points,s.points[i]*scale+x);table.insert(points,s.points[i+1]*scale+y) end
            table.insert(out,{points=points,closed=s.closed})
        end
    end
    return out
end
local shield=shape(12,2.5, 20,5.5, 20,11.5, 17,17.5, 12,21.5, 7,17.5, 4,11.5, 4,5.5)
local ship=shape(12,2.5, 15,10, 21,17, 14.5,16.5, 12,20.5, 9.5,16.5, 3,17, 9,10)
local bolt=shape(13.5,2.5, 5.5,13.5, 11,13.5, 10,21.5, 18.5,10, 13,10)
local smallBolt=moved({bolt},.5,6,6)
local plus={line(12,7.5,12,16.5),line(7.5,12,16.5,12)}
local cross={line(8,8,16,16),line(16,8,8,16)}
local missile={shape(12,2.5, 15,7, 15,16, 9,16, 9,7),line(9,12,6,17,9,16),line(15,12,18,17,15,16),line(12,18.5,12,21.5)}
local bullet={shape(12,3, 15,8, 15,20.5, 9,20.5, 9,8),line(9,16,15,16)}
local target={ring(12,12,6.5),line(12,2,12,7),line(12,17,12,22),line(2,12,7,12),line(17,12,22,12)}
local core={shape(12,2.5, 20,7.2, 20,16.8, 12,21.5, 4,16.8, 4,7.2),dot(12,12,3)}
local cycle={arc(12,12,8,200,350),line(20.5,6,20,10.8,15.4,9.6),arc(12,12,8,20,170),line(3.5,18,4,13.2,8.6,14.4)}
local coil={line(6,21,6,15),line(18,21,18,15),line(3.5,21,20.5,21),ring(6,11.5,3),ring(18,11.5,3),line(9.5,10,11.5,12.5,12.5,9.5,14.5,12)}
local prism={shape(12,5,20,19,4,19),line(1.5,14,8.5,12),line(15.5,12,22.5,9),line(16.5,14,22.5,14),line(17.5,16,22.5,19)}
local up={line(15.5,8.5,18.5,5.5,21.5,8.5),line(18.5,5.5,18.5,14)}
I.Shapes={
    pulse={line(7,20,7,11),line(17,20,17,11),line(7,7,7,4),line(17,7,17,4),line(12,15,12,3)},
    seeker=missile,
    arc=coil,
    lance=join(line(12,1.5,12,8),shape(12,8,16,13,12,18,8,13),line(12,18,12,22.5),line(5,5,7.5,7.5),line(19,5,16.5,7.5)),
    damage=join(moved(bullet,1,-4,0),up),
    munitions=join(moved(bullet,.8,-3.8,2.4),moved(bullet,.8,8.6,2.4)),
    rate={line(4,6,9.5,12,4,18),line(9.5,6,15,12,9.5,18),line(15,6,20.5,12,15,18)},
    autoloader=join(moved(bullet,.62,-3,8.5),moved(bullet,.62,4.6,8.5),moved(bullet,.62,12.2,8.5),line(5,5,19,5),line(16,2,19,5,16,8)),
    hull={ship},
    armor={shape(12,3,21,7.5,12,12,3,7.5),line(3,12,12,16.5,21,12),line(3,16.5,12,21,21,16.5)},
    shield={shield},
    regen=join(moved({shield},.58,5,5.2),arc(12,12,10,-60,75),arc(12,12,10,120,255),line(8.6,.8,9.6,2.4,7.4,4.4),line(15.4,23.2,14.4,21.6,16.6,19.6)),
    repair=join(ring(12,12,9.5),plus),
    repair_bots=join(shape(7,8,17,8,17,17,7,17),line(12,8,12,4),dot(12,3.4,1.5),moved(plus,.55,5.4,5.9),line(4,11,4,14.5),line(20,11,20,14.5)),
    coolant=join(line(12,2,12,22),line(3.4,7,20.6,17),line(20.6,7,3.4,17),line(9,3.6,12,6.4,15,3.6),line(9,20.4,12,17.6,15,20.4)),
    amplifier={line(4,20.5,4,16),line(9.3,20.5,9.3,12),line(14.6,20.5,14.6,8),line(20,20.5,20,3.5)},
    targeting=join(target,dot(12,12,1.6)),
    harvester={shape(12,2.5,18,8.5,12,14.5,6,8.5),line(3,15,3,20.5,21,20.5,21,15),dot(12,17.6,1.3)},
    boss_hunter=join(line(3,8,3,3,8,3),line(16,3,21,3,21,8),line(21,16,21,21,16,21),line(8,21,3,21,3,16),shape(7,8,17,8,15,14,12,17.5,9,14)),
    finisher=join(ring(12,12,9.5),cross),
    opening_salvo=join(dot(12,12,2.6),rays(12,12,5.5,10,8,0)),
    blast_plating={shield,line(8,15,15.5,6.5),line(11,18,17,11)},
    insulation={shape(12,2.5,17.5,9,18.5,14,16,19,12,21.5,8,19,5.5,14,7,10,9.5,12),line(12,13.5,14,16,12,18.5,10,16,12,13.5)},
    shield_surge=join(shield,smallBolt),
    field_medic=join(shape(3.5,7,20.5,7,20.5,20,3.5,20),line(8.5,7,8.5,3.5,15.5,3.5,15.5,7),moved(plus,.7,3.6,5.1)),
    last_stand={shape(12,20.5,3.5,12,3.5,7,7.5,3.8,12,8,16.5,3.8,20.5,7,20.5,12),line(3.5,12.5,8.5,12.5,10.5,9.5,13,15,14.8,12.5,20.5,12.5)},
    shield_focus=join(shield,ring(12,11.5,3.6),dot(12,11.5,1.2)),
    afterburn=join(moved({ship},.72,3.4,-.6),line(7,17.5,7,21),line(12,17.5,12,22.5),line(17,17.5,17,21)),
    aegis=join(shield,moved({shield},.5,6,5.8)),
    nova=join(ring(12,12,4.5),rays(12,12,7.5,11,8,22.5)),
    barrage=join(moved(missile,.7,-2.4,6.4),moved(missile,.7,3.6,.2),moved(missile,.7,9.6,6.4)),
    overdrive={line(5,10,12,3.5,19,10),line(5,16,12,9.5,19,16),line(5,22,12,15.5,19,22)},
    chrono={ring(12,12,9.5),line(12,6,12,12,16.5,14.5)},
    flak=join(shape(12,7,17,12,12,17,7,12),dot(4,5),dot(20,5),dot(4,19),dot(20,19),dot(12,2.6),dot(12,21.4)),
    emp=join(moved({bolt},.62,4.4,4.4),arc(12,12,10,-50,50),arc(12,12,10,130,230)),
    deflector=join(arc(12,21,9.5,195,345),line(4,3,11,11,20,4),line(15.6,3.4,20,4,19.2,8.4)),
    strike=join(line(12,2,12,14),line(8,10.5,12,14.5,16,10.5),arc(12,16.5,7,-20,200),line(3,16.5,6.5,16.5),line(17.5,16.5,21,16.5)),
    prism=prism,
    barrier=join(dot(3,14,1.7),dot(6,8.4,1.7),dot(12,6,1.7),dot(18,8.4,1.7),dot(21,14,1.7),arc(12,20,7,200,340)),
    capacitor=join(shape(3,7,18.5,7,18.5,17,3,17),line(21.5,10.5,21.5,13.5),line(6.8,10,6.8,14),line(10.7,10,10.7,14),line(14.6,10,14.6,14)),
    focus={ring(12,12,9.5),ring(12,12,5.2),dot(12,12,1.8)},
    decoy=join(moved({ship},.6,4.8,8.6),arc(12,13,8,215,325),arc(12,13,11.5,220,320)),
    jammer=join(line(12,21.5,12,12),dot(12,10,2),arc(12,10,6,-45,45),arc(12,10,6,135,225),arc(12,10,10,-42,42),arc(12,10,10,138,222),line(7,21.5,17,21.5)),
    siphon=join(shape(12,2.5,18,11.5,18,15.5,15,19.5,12,20.5,9,19.5,6,15.5,6,11.5),line(12,9,12,16),line(9,13.5,12,16.5,15,13.5)),
    overload={ring(5.5,17.5,3.5),ring(18.5,17.5,3.5),ring(12,5.5,3.5),line(7.4,14,10.2,8.8),line(16.6,14,13.8,8.8),line(9.4,17.5,14.6,17.5)},
    reboot={arc(12,13,8.5,-55,235),line(12,2.5,12,12)},
    salvage=core,
    wing_drones=join(moved({ship},.58,-1.2,7),moved({ship},.58,11.2,7),moved({ship},.42,7,-.5)),
    guard_drones=join(moved({ship},.6,4.8,4.8),arc(12,12,10,-65,65),arc(12,12,10,115,245),dot(12,2.4,1.9),dot(12,21.6,1.9)),
    ion_mine=join(ring(12,12,5.5),dot(12,12,1.8),rays(12,12,7,10.5,8,0)),
    guidance={line(4,20.5,4,15,8,11,16,11,20,7),line(15.5,5.5,20.5,6,21,11),dot(4,20,2)},
    emergency=join(shield,line(12,7,12,13),dot(12,16.6,1.5)),
    cards={shape(3,8,13,8,13,21.5,3,21.5),line(8,8,8,3,20.5,3,20.5,17,13,17),line(8,12,8,17.5),line(5.3,14.8,10.7,14.8)},
    rerolls=cycle,
    reroll_focus=join(cycle,dot(12,12,2.2)),
    banishes={line(4,6.5,20,6.5),line(9,6.5,9,3.5,15,3.5,15,6.5),line(6,6.5,7,21,17,21,18,6.5),line(10,10.5,10,17),line(14,10.5,14,17)},
    banish_relay=join(moved({line(4,6.5,20,6.5),line(9,6.5,9,3.5,15,3.5,15,6.5),line(6,6.5,7,21,17,21,18,6.5)},.75,-1.5,5),moved(plus,.8,8.6,-3.6)),
    skips={shape(4,5,12,12,4,19),shape(12,5,20,12,12,19),line(21.5,5,21.5,19)},
    skip_patch=join(moved({shape(4,5,12,12,4,19),shape(12,5,20,12,12,19)},.7,-1.5,6.5),moved(plus,.8,8.8,-3)),
    xp={shape(12,2.5,15,9,21.8,9.6,16.6,14.2,18.2,21,12,17.4,5.8,21,7.4,14.2,2.2,9.6,9,9)},
    contract={shape(5,2.5,15,2.5,19.5,7,19.5,21.5,5,21.5),line(8.5,9.5,15.5,9.5),line(8.5,13.5,15.5,13.5),line(8.5,17.5,12.5,17.5)},
    clean_clear={shape(5,2.5,15,2.5,19.5,7,19.5,21.5,5,21.5),line(8.5,13.5,11.3,16.3,16,10)},
    bounty=join(moved(core,.72,7,7),line(2.5,9,2.5,2.5,9,2.5),line(6.5,6.5,2.8,2.8)),
    module_salvage=join(moved(core,.7,-.8,6.8),moved(up,1,0,-1.5)),
    warp_repairs=join(moved({ship},.72,3.4,.4),line(3,21,21,21),line(3,17.5,3,21),line(21,17.5,21,21)),
    hot_start=join(ring(12,13.5,8),line(12,13.5,15.5,9.5),line(9,2.5,15,2.5),line(12,2.5,12,5.5)),
    pilot=join(ring(12,8,5),line(3.5,21.5,5,17,9,15,15,15,19,17,20.5,21.5),line(8,8,16,8)),
    breaker={shape(12,2.5,20,7.2,20,16.8,12,21.5,4,16.8,4,7.2),line(12,2.5,10,8.5,14,11.5,10.5,16,12,21.5)},
    point_defense=join(arc(12,20,8.5,195,345),line(12,11.5,18,5.5),dot(20,3.5),dot(5,5),dot(11,3.5)),
}
I.Shapes.mend=I.Shapes.field_medic
I.For={
    ablative="blast_plating",beam_plating="blast_plating",hazard_seals="insulation",shield_restart="shield_surge",
    fire_rate="rate",pulse_start="pulse",pulse_tuning="pulse",seeker_start="seeker",ordnance_damage="seeker",arc_start="arc",arc_tuning="arc",
    lance_start="lance",lance_tuning="lance",boss_damage="boss_hunter",module_breaker="breaker",ability_cooldown="coolant",ability_power="amplifier",
    reserve_shield="capacitor",cast_repair="field_medic",opening_charge="hot_start",signature_rank="pilot",extra_card="cards",cores="salvage",stipend="contract",
    second_wind="last_stand",
    bastion_lattice="regen",volatile_core="damage",null_harmonics="coolant",salvage_charter="salvage",
    breach_optics="breaker",mirror_cell="shield",echo_coil="amplifier",emergency_safeguard="emergency",
    shipyard="repair_bots",research="cards",blockade="boss_hunter",rift="overload",
    pirates="bounty",graveyard="module_salvage",smugglers="contract",uncharted="xp",
}
-- A fusion shows the two abilities it is made from.
function I.fusion(parts)
    return join(moved(I.get(parts[1]),.6,-.6,-.6),moved(I.get(parts[2]),.6,10.2,10.2),line(15,9,9,15))
end
function I.get(id,spec)
    if spec and spec.parts then return I.fusion(spec.parts) end
    return I.Shapes[I.For[id] or id]
end
return I
