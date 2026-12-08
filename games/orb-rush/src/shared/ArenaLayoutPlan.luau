-- Authored playable topologies. The common safe recovery floor is retained;
-- actual solid platforms, access ramps, collectible nodes and paths differ.
-- Deck entries: name, center x/z, width/depth, height, travel axis, ramp length.
local L={}
L.Maps={
 stadium={name="Grand Prix loop",material="Metal",decks={
    {"West sprint straight",-43,0,8,32,2.4,"z",11},
    {"East sprint straight",43,0,8,32,2.4,"z",11},
 },hotspots={{-25,-25},{25,-25},{-25,25},{25,25}},lanes={{{-32,-33},{-32,33},{32,33},{32,-33},{-32,-33}}}},
 sky={name="Flight islands",material="Metal",decks={
    {"South flight perch",-28,44,12,7,3.2,"x",9},
 },hotspots={{-25,-18},{25,-18},{-20,25},{25,22}},lanes={{{-33,-30},{-18,-15},{0,-28},{18,-15},{33,-30}},{{-30,22},{-15,12},{15,12},{30,22}}}},
 temple={name="Four ruin terraces",material="Sandstone",decks={
    {"Northwest treasure court",-43,-20,10,13,3.0,"z",8},
    {"Northeast treasure court",43,-20,10,13,3.0,"z",8},
    {"Southwest relic court",-43,20,10,13,3.0,"z",8},
    {"Southeast relic court",43,20,10,13,3.0,"z",8},
 },hotspots={{-24,-22},{24,-22},{-22,24},{22,24}},lanes={{{-31,-31},{-31,-12},{-16,-12}},{{31,-31},{31,-12},{16,-12}},{{-31,31},{-31,12},{-16,12}},{{31,31},{31,12},{16,12}}}},
 reactor={name="Offset power catwalks",material="Metal",decks={
    {"West coolant catwalk",-43,-12,7,23,4.6,"z",12},
    {"East exhaust catwalk",43,12,7,23,4.6,"z",12},
 },hotspots={{-26,-23},{25,-23},{-25,23},{26,23}},lanes={{{-31,-33},{-31,-12},{-18,-12},{-18,16}},{{31,33},{31,12},{18,12},{18,-16}}}},
 frost={name="Asymmetric ice shelves",material="Ice",decks={
    {"West glacier shelf",-43,-5,12,18,2.8,"z",10},
    {"East research shelf",43,18,9,18,3.6,"z",10},
 },hotspots={{-23,-22},{24,-20},{-26,21},{22,26}},lanes={{{-32,-32},{-25,-22},{-22,-7},{-30,9}},{{30,-20},{25,-8},{27,10},{34,29}}}},
 harbor={name="Dock fingers",material="WoodPlanks",decks={
    {"West loading dock",-29,-46,18,7,2.4,"x",7},
    {"East loading dock",29,-46,18,7,2.4,"x",7},
    {"South cargo pier",43,16,9,23,3.0,"z",9},
 },hotspots={{-24,-19},{24,-19},{-26,24},{26,23}},lanes={{{-45,-36},{-20,-36},{-20,-18}},{{45,-36},{20,-36},{20,-18}},{{31,15},{31,33},{20,33}}}},
}
return L
