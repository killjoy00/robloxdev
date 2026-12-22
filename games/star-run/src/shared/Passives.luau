-- Original 1.5 system-card catalog. Rank effects are run-local.
local P={}
P.Specs={
    armor={id="armor",name="Reactive armor",description="Take less damage from small bullets.",max=10,rank5="Blocks more from small bullets",rank10="Blocks even more from small bullets"},
    regen={id="regen",name="Regenerator",description="Your shield recharges faster.",max=10,rank5="+0.55 shield per second",rank10="+1 more shield per second"},
    hull={id="hull",name="Hull plating",description="More max hull. Repairs some right away.",max=10,rank5="+25 max hull",rank10="+50 more max hull"},
    coolant={id="coolant",name="Coolant loop",description="Abilities recharge faster.",max=10,rank5="Recharge 5% faster",rank10="Recharge 10% faster"},
    shield={id="shield",name="Shield capacitor",description="More max shield. Recharges right away.",max=10,rank5="+18 max shield",rank10="+35 more max shield"},
    autoloader={id="autoloader",name="Autoloader",description="Your guns fire faster.",max=10,rank5="+15% fire rate",rank10="+25% more fire rate"},
    munitions={id="munitions",name="Munitions",description="Your guns hit harder.",max=10,rank5="+14% damage",rank10="+22% more damage"},
    repair_bots={id="repair_bots",name="Repair bots",description="Slowly repairs your hull.",max=10,rank5="+0.35 hull per second",rank10="+0.7 more hull per second"},
    harvester={id="harvester",name="Data collector",description="Get more XP from kills.",max=10,rank5="+15% XP",rank10="+25% more XP"},
    targeting={id="targeting",name="Targeting computer",description="Your guns can land critical hits.",max=10,rank5="Critical hits do 2.5x damage",rank10="Critical hits do 3x damage"},
    amplifier={id="amplifier",name="Ability amplifier",description="Abilities do more damage, heal more and last longer.",max=10,rank5="+15% ability power",rank10="+25% more ability power"},
    boss_hunter={id="boss_hunter",name="Siege rounds",description="Your guns do +5% damage to bosses per rank.",max=10,rank5="+15% more boss damage",rank10="+25% more boss damage",minWorld=2},
    finisher={id="finisher",name="Finisher rounds",description="Your guns do +4% damage per rank to badly hurt enemies.",max=10,rank5="+15% more",rank10="+25% more",minWorld=2},
    opening_salvo={id="opening_salvo",name="First strike",description="Your guns do +4% damage per rank to healthy enemies.",max=10,rank5="+15% more",rank10="+25% more",minWorld=2},
    ablative={id="ablative",name="Blast plating",description="Take 3% less damage per rank from beams, missiles, mines and slag.",max=10,rank5="5% more protection",rank10="5% more protection",minWorld=2},
    insulation={id="insulation",name="Insulation",description="Status effects like ion, heat and corrosion are shorter and weaker.",max=10,rank5="Even shorter, 3% less damage",rank10="Even shorter, 4% less damage",minWorld=2},
    shield_surge={id="shield_surge",name="Shield reserve",description="Using an ability restores a little shield.",max=10,rank5="Restores 2.5% more shield",rank10="Restores 5% more shield",minWorld=2},
    field_medic={id="field_medic",name="Combat repairs",description="Each kill repairs a little hull.",max=10,rank5="+0.25 hull per kill",rank10="+0.5 more hull per kill",minWorld=2},
    last_stand={id="last_stand",name="Last stand",description="Your guns hit harder when your hull is below 60%.",max=10,rank5="+10% more",rank10="+20% more",minWorld=2},
    shield_focus={id="shield_focus",name="Shield focus",description="Your guns hit harder while your shield is above 75%.",max=10,rank5="+10% more, +12% at full hull",rank10="+15% more, +18% at full hull",minWorld=2},
    afterburn={id="afterburn",name="Follow-through",description="Using an ability makes your guns fire faster for 4 seconds.",max=10,rank5="+10% more fire rate",rank10="+15% more fire rate",minWorld=2},
}
P.Missing={"ablative","insulation","shield_surge","field_medic","last_stand","afterburn"}
local added={}
for _,id in ipairs(P.Missing) do added[id]=true; P.Specs[id].newOnly=true end
function P.rank(s,id)
    return (s.ranks or s.systemRanks or {})[id] or 0
end
function P.available(s,spec)
    return not (spec.newOnly and not s.parityProgression) and (not spec.minWorld or s.world>=spec.minWorld or s.mode=="endless")
end
function P.cap(s,spec)
    return s.parityProgression and P.Specs[spec.id] and 10 or (spec.max or 5)
end
function P.nextRank(s,spec)
    local before=P.rank(s,spec.id)
    if spec.id=="repair" then return before+1 end
    local cap=P.cap(s,spec)
    local after=before+(s.parityProgression and P.Specs[spec.id] and 3 or 1)
    if s.parityProgression and P.Specs[spec.id] and after==cap-1 then after=cap end
    return math.min(after,cap)
end
function P.crossed(before,after,threshold)
    return before<threshold and after>=threshold
end
function P.extra(s,id,five,ten)
    if not s.parityProgression then return 0 end
    local rank=P.rank(s,id)
    return (rank>=5 and five or 0)+(rank>=10 and ten or 0)
end
function P.bonus(s,id,per,five,ten)
    if not s.parityProgression then return 0 end
    return P.rank(s,id)*per+P.extra(s,id,five,ten)
end
function P.capacity(s,id,before,after)
    if not s.parityProgression then return id=="hull" and 20 or 18 end
    local n=(after-before)*(id=="hull" and 18 or 10)
    if P.crossed(before,after,5) then n+=id=="hull" and 25 or 18 end
    if P.crossed(before,after,10) then n+=id=="hull" and 50 or 35 end
    return n
end
function P.critical(s,id)
    if not s.parityProgression or P.rank(s,"targeting")<=0 or (id~="pulse" and id~="seeker" and id~="arc" and id~="lance") then return 1 end
    local rank=P.rank(s,"targeting")
    local chance=rank*.05+((id=="pulse" and s.linkFlags.smart_pulse) and .05 or 0)+((id=="lance" and s.linkFlags.lance_sight) and .08 or 0)
    s.critRng=(s.critRng*48271)%2147483647
    if s.critRng/2147483647>=chance then return 1 end
    return rank>=10 and 3 or (rank>=5 and 2.5 or 2)
end
function P.statusDamage(s)
    return 1-P.bonus(s,"insulation",.008,.03,.04)
end
function P.statusDuration(s)
    return 1-P.bonus(s,"insulation",.03,.10,.10)
end
function P.rate(s)
    return (s.effects.afterburn or 0)>0 and 1+P.bonus(s,"afterburn",.03,.10,.15) or 1
end
function P.cardText(s,spec)
    local native=P.Specs[spec.id]
    if not s.parityProgression or not native then return spec.description,nil end
    local before=P.rank(s,spec.id); local after=P.nextRank(s,spec)
    local milestone=nil
    if P.crossed(before,after,5) then milestone="Rank 5: "..native.rank5 end
    if P.crossed(before,after,10) then milestone=(milestone and milestone.." · " or "").."Rank 10: "..native.rank10 end
    return native.description,milestone
end
return P
