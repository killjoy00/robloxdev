local D=require("../src/shared/Destinations")
assert(#D.themes==6)
local colors={};for i=1,6 do local t=D.at(i);assert(t==D.themes[i]);local k=table.concat(t.water,",");assert(not colors[k]);colors[k]=true end
assert(D.at(0)==D.themes[1] and D.at(99)==D.themes[6])
assert(not D.launch(-.01,0,false).visible and D.launch(0,0,false).rise==0)
assert(D.launch(1.1,1,false).rise>0 and not D.launch(2.2,0,false).visible)
assert(D.launch(.5,0,true).a==.48)
assert(D.collapse(0,false).scale==1 and D.collapse(.45,false).scale<.3 and not D.collapse(1.7,false).showHull and D.collapse(.01,true).a==1)
print("Six distinct destination palettes and bounded resolved cinematic curves passed")
