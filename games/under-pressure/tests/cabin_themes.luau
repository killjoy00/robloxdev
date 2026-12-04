local T=require("../src/shared/CabinThemes")
local names,colors,motifs={},{},{}
for i=1,6 do local t=T.at(i);assert(not names[t.name] and not motifs[t.motif]);names[t.name]=true;motifs[t.motif]=true
 for _,palette in ipairs({t.wall,t.seat,t.trim,t.accent})do assert(#palette==3);for _,v in ipairs(palette)do assert(v>=0 and v<=255)end end
 local color=table.concat(t.seat,",");assert(not colors[color]);colors[color]=true
end
assert(T.at(0)==T.at(1) and T.at(99)==T.at(6))
print("Six distinct public cabin palettes and safe round bounds passed")
