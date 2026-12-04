-- All original looks remain free. New unlocks have namespaced IDs.
local C={}
C.rewards={
 animal={golden_otter={stat="wins",goal=5,label="Golden otter"},moon_axolotl={stat="deepest",goal=800,label="Moon axolotl"},coral_otter={stat="matches",goal=15,label="Coral otter"}},
 suit={treasure={stat="matches",goal=5,label="Treasure gold"},midnight={stat="online",goal=10,label="Midnight blue"},aurora={stat="weekly",goal=1,label="Aurora suit"}},
 accessory={pearl={stat="closeCalls",goal=5,label="Pearl tiara"},lantern={stat="solos",goal=3,label="Glow lantern"},star={stat="solos",goal=5,label="Star crown"}},
 pod={shell={stat="soloLaunches",goal=5,label="Scallop pod"},jelly={stat="dives",goal=60,label="Jelly pod"},lantern={stat="dives",goal=90,label="Lantern pod"}},
}
C.titles={{"Deckhand","matches",1},{"Deep Diver","deepest",600},{"Captain","wins",5},{"Last Aboard Legend","solos",3},{"Expedition Veteran","matches",25}}
function C.key(category,value)return category..":"..tostring(value)end
function C.reward(category,value)return C.rewards[category] and C.rewards[category][value]end
function C.allowed(owned,category,value)local rule=C.reward(category,value);return not rule or (owned or {})[C.key(category,value)]==true end
function C.earn(stats,owned)
 local result=table.clone(owned or {})
 for category,values in pairs(C.rewards)do for value,rule in pairs(values)do if (stats[rule.stat] or 0)>=rule.goal then result[C.key(category,value)]=true end end end
 return result
end
function C.title(stats)
 local title="New Diver";for _,r in ipairs(C.titles)do if (stats[r[2]] or 0)>=r[3] then title=r[1]end end;return title
end
function C.requirement(category,value,stats)
 local r=C.reward(category,value);if not r then return nil end
 if r.stat=="weekly" then return "Aurora suit • Complete all weekly challenges" end
 local names={wins="first-place finishes",matches="expeditions",deepest="m deepest escape",online="online expeditions",closeCalls="close calls",solos="last-aboard escapes",soloLaunches="solo launches",dives="dives"}
 return r.label.." • "..math.min(stats[r.stat] or 0,r.goal).."/"..r.goal.." "..names[r.stat]
end
return C
