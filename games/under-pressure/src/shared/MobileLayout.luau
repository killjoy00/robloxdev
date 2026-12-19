-- Device-safe pixel budgets; the actual game world takes priority over chrome.
local M={}
function M.plan(w,h)
 w=math.max(1,math.floor(w));h=math.max(1,math.floor(h))
 local compact=w<740 or h<500
 local short=compact and w>h and h<430
 local console=not compact and 188 or short and math.clamp(math.floor(h*.32),72,100) or math.clamp(math.floor(h*.26),148,162)
 local harbor=98
 local strip=44
 local top=strip+4
 local bottom=h-console-8
 return {w=w,h=h,compact=compact,short=short,console=console,harbor=harbor,strip=strip,sceneTop=top,sceneBottom=bottom,sceneHeight=math.max(1,bottom-top),sceneCenter=(top+bottom)/2}
end
-- Keep a larger crew region and a smaller non-overlapping exterior.
function M.sceneRegions(plan,hasCrew,showExterior)
 local gap=6
 local whole={x=4,y=plan.sceneTop,w=math.max(1,plan.w-8),h=plan.sceneHeight}
 if not showExterior then return whole,nil end
 if not hasCrew then return whole,whole end
 if plan.w<plan.h*.86 then
  local ph=math.max(1,math.min(math.floor(whole.h*.28),148))
  return {x=whole.x,y=whole.y+ph+gap,w=whole.w,h=math.max(1,whole.h-ph-gap)},{x=whole.x,y=whole.y,w=whole.w,h=ph}
 end
 local pw=math.max(1,math.min(320,math.floor(whole.w*.28)))
 local ph=math.max(1,math.min(whole.h,math.floor(pw*.72)))
 return {x=whole.x,y=whole.y,w=math.max(1,whole.w-pw-gap),h=whole.h},{x=whole.x+whole.w-pw,y=whole.y,w=pw,h=ph}
end
-- Projection includes physical safe insets and the bounded public callout feed.
function M.cameraRegion(plan,region,safeX,safeY,fullW,fullH,feed)
 local w,h=math.max(1,fullW),math.max(1,fullH)
 local rh=math.max(1,region.h-(feed and 22 or 0))
 return math.clamp((safeX+region.x+region.w/2)/w,.08,.92),
  math.clamp((safeY+region.y+rh/2)/h,.08,.92),
  math.clamp(region.w/w,.16,.99),math.clamp((rh-20)/h,.12,.9)
end
function M.quickBar(plan)
 local width=math.min(plan.compact and 820 or 650,math.floor(plan.w*.96))
 local menu=math.min(68,math.max(44,math.floor(width*.14)))
 local gap=4
 local tap=math.floor((width-menu-4*gap)/4)
 return {width=width,menu=menu,tap=tap,gap=gap,height=plan.strip}
end
-- Compact cabin is a clearly labeled close-up of real public roster members.
-- The local diver is always featured; spectators may select a specific diver.
-- Never use private choices or alter the authoritative roster.
function M.stageLimit(aspect)
 return aspect>=1.25 and 3 or 1
end
function M.stage(roster,own,watch,limit)
 if not limit or #roster==0 then return roster end
 local index=nil
 if watch then for i,p in ipairs(roster)do if p.id==watch then return {p} end end end
 for i,p in ipairs(roster)do if p.id==own then index=i;break end end
 index=index or 1
 if limit==1 then return {roster[index]} end
 if #roster<=limit then return roster end
 -- Center the featured actor, even when their public roster index is at an edge.
 local left=index>1 and index-1 or #roster
 local right=index<#roster and index+1 or 1
 return {roster[left],roster[index],roster[right]}
end
-- Project the world into the core-safe band, not the full physical screen.
-- safeTop is relative to the full viewport; reserve pixels for name tags.
function M.cameraBand(plan,safeTop,fullHeight)
 local h=math.max(1,fullHeight)
 local center=math.clamp((safeTop+plan.sceneCenter)/h,.08,.92)
 local fraction=math.clamp((plan.sceneHeight-24)/h,.16,.9)
 return center,fraction
end
-- Fit the actual seats, not an arbitrary width designed for a desktop cabin.
function M.fit(seats,aspect,clearFraction,clearWidth)
 if #seats==0 then return nil end
 local minX,maxX,minY,maxY,minZ,maxZ=math.huge,-math.huge,math.huge,-math.huge,math.huge,-math.huge
 for _,s in ipairs(seats)do
  local k=s.scale
  minX=math.min(minX,s.x-2.1*k);maxX=math.max(maxX,s.x+2.1*k)
  minY=math.min(minY,s.y);maxY=math.max(maxY,s.y+4.5*k)
  minZ=math.min(minZ,s.z-1.6*k);maxZ=math.max(maxZ,s.z+1.6*k)
 end
 local tan=math.tan(math.rad(34))
 local halfW=(maxX-minX)/2+1.4
 local halfH=(maxY-minY)/2+.8
 local depth=(maxZ-minZ)/2
 local dist=math.max(13,halfW/(tan*math.max(.35,aspect)*math.clamp(clearWidth or 1,.16,1)*.90)+depth+2,halfH/(tan*math.clamp(clearFraction,.12,.9)*.90)+depth+2)
 return {x=(minX+maxX)/2,y=(minY+maxY)/2,z=(minZ+maxZ)/2,distance=dist}
end
-- Decisions outrank optional panels; routine snapshots must not dismiss a drawer.
function M.closeForDecision(compact,previousKey,nextKey,choosing)
 return compact and choosing and previousKey~=nextKey
end
-- Outcome cards and explicitly opened drawers never compete for the same space.
-- On phones the result card temporarily owns the console's area, with Continue
-- returning to the normal rematch/harbor controls immediately.
function M.presentation(compact,phase,choosing,drawerOpen,outcomePending,keepConsole)
 local outcome=outcomePending and not drawerOpen and not choosing and (phase=="break" or phase=="finished")
 local console=not (compact and (outcome or (drawerOpen and not choosing and not keepConsole)))
 return outcome==true,console
end
-- One larger transition viewport, with fixed touch-sized controls.
function M.passage(plan)
 local height=math.max(1,math.min(340,plan.h-12))
 return {height=height,header=48,footer=42,view=math.max(1,height-90)}
end
function M.rescue(compact)
 local tap=compact and 44 or 26
 local header=compact and 44 or 30;local view=compact and 115 or 145
 local live=compact and 88 or 100
 return {tap=tap,header=header,view=view,live=live,base=header+live+view+2*tap+22,game=compact and 178 or 145}
end
-- Live Rescue derives only from public players and score fields; never private choices.
function M.rescueView(s,id,requested)
 local own=nil;local aboard={};local leader=0
 for _,p in ipairs(s.players)do if p.id==id then own=p end;if p.status~="spectator" then leader=math.max(leader,p.total or 0)end;if p.status=="aboard" then table.insert(aboard,p)end end
 table.sort(aboard,function(a,b)return a.total==b.total and a.id<b.id or a.total>b.total end)
 local watching=s.phase=="dive" and own~=nil and own.status~="aboard"
 local focus=nil;if watching and requested then for _,p in ipairs(aboard)do if p.id==requested then focus=p.id;break end end end
 local rank=nil;if own and own.status~="spectator"then rank=1;for _,p in ipairs(s.players)do if p.status~="spectator" and p.total>own.total then rank+=1 end end end
 local preview={};if watching then for _,p in ipairs(aboard)do if focus and p.id==focus or not focus and #preview<4 then table.insert(preview,p)end end end
 return {watching=watching,focus=focus,aboard=aboard,preview=preview,rank=rank,total=own and own.total or 0,leader=leader,points=s.points or 0,escaped=own~=nil and own.status=="escaped"}
end
-- Scrollable crew office rows preserve touch size while yielding the screen.
function M.crewOffice(compact,hold,rosterCount)
 local header=compact and 38 or 20
 local tap=compact and 44 or 31
 local holdTap=compact and 44 or 27
 local gap=4
 local first=header+4
 local holdY=first+tap+gap
 local findY=holdY+(hold and holdTap+gap or 0)
 local findTap=compact and 44 or 28
 local codeY=findY+findTap+3
 local codeTap=compact and 44 or 27
 local rosterY=codeY+codeTap+5
 local rosterH=math.max(86,math.ceil((rosterCount or 0)/3)*86)
 return {header=header,tap=tap,first=first,holdY=holdY,holdTap=holdTap,findY=findY,findTap=findTap,codeY=codeY,codeTap=codeTap,rosterY=rosterY,rosterH=rosterH,canvas=rosterY+rosterH+4}
end
function M.outcomeHeight(plan)
 return math.max(1,math.min(380,plan.h-plan.strip-4-8-52))
end
function M.resultLayout(plan)
 local h=M.outcomeHeight(plan)
 local side=plan.w>plan.h and h<220
 local header=48
 if side then
  local contentH=math.max(1,h-header-4)
  return {h=h,side=true,header=header,contentY=header,contentH=contentH,detailY=header,detailH=math.max(1,contentH-24),clockY=h-24,clockH=20,reactionH=48}
 end
 local detailH=math.min(68,math.max(32,math.floor(h*.18)))
 local clockH=22
 local detailY=h-clockH-detailH-6
 return {h=h,side=false,header=header,contentY=header,contentH=math.max(1,detailY-header-3),detailY=detailY,detailH=detailH,clockY=h-clockH-3,clockH=clockH,reactionH=48}
end
-- Four navigation buttons remain available in both waiting rooms and dives.
function M.navWidth(width,hasOutside)
 return math.min(820,width*.96-(hasOutside and 108 or 0))/4
end
-- Local accessibility policy, independent of the match engine.
function M.reducedMotion(system,user)
 return system==true or user==true
end
function M.backgroundTransparency(base,preferred)
 return math.clamp(base,0,1)*math.clamp(preferred,0,1)
end
function M.locker(width)
 local cols=width>=250 and 5 or 3
 local gap,tap=4,44
 local previewY=math.ceil(5/cols)*(tap+gap)+4
 local previewH=120
 local choiceY=previewY+previewH+6
 local summaryY=choiceY+tap+6
 local summaryH=68
 local footerY=summaryY+summaryH+6
 return {cols=cols,gap=gap,tap=tap,previewY=previewY,previewH=previewH,choiceY=choiceY,summaryY=summaryY,summaryH=summaryH,footerY=footerY,height=footerY+tap+6}
end
return M
