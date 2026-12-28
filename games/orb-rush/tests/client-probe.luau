-- Headless engine UI property/contract checks, NOT a rendered LocalScript test.
assert(game.PlaceId==130425295935465 and game.GameId==10780662936)
local folder=Instance.new("Folder"); folder.Name="OrbRushClientProbe"; folder.Parent=workspace
local guiParent=Instance.new("Folder"); guiParent.Name="PlayerGui"; guiParent.Parent=folder
local orbs=Instance.new("Folder"); orbs.Name="Orbs"; orbs.Parent=folder
local bots=Instance.new("Folder"); bots.Name="Bots"; bots.Parent=folder
local char=Instance.new("Model"); char.Parent=folder
local root=Instance.new("Part"); root.Name="HumanoidRootPart"; root.Anchored=true; root.Position=Vector3.new(0,100,0); root.Parent=char
local player={Character=char,UserId=101,WaitForChild=function(_,name) assert(name=="PlayerGui"); return guiParent end}
local sends={}
local action={FireServer=function(_,kind,id) table.insert(sends,{kind,id}) end}
local view=__HudView.create(player,action,bots)
assert(view.meter and view.meter.Parent==view.top and view.fill.Parent==view.meter,"missing real carry meter export")
assert(view.toastStroke.Parent==view.toast)
local profile=__Profile.public(__Profile.normalize(nil))
local sizes={{280,230,true},{300,280,true},{320,568,true},{360,640,true},{390,780,true},{568,280,true},{640,320,true},{844,350,true},{768,1024,true},{1280,720,false},{1920,1080,false}}
local function bottom(obj) return obj.Position.Y.Offset+obj.Size.Y.Offset end
local layouts=0
for _,size in ipairs(sizes) do
    local p=__Layout.plan(size[1],size[2],size[3])
    for _,large in ipairs({false,true}) do
        __HudLayout.apply(view,p,{largeText=large})
        -- One-row header everywhere: slim on phones, roomier on desktop/tablet.
        assert(view.meter.Size.Y.Offset==(p.short and 6 or 8) and p.top.h==(p.short and __Layout.SlimHeight or __Layout.HeaderHeight) and p.top.w<=500)
        assert(view.top.Parent==view.gui and view.slim==p.short and not view.hint.Visible and not view.rank.Visible)
        assert(view.bank.TextSize>view.timer.TextSize and view.carry.TextSize>view.timer.TextSize,"bank/carry should dominate timer")
        assert(bottom(view.meter)<=view.hint.Position.Y.Offset,"meter/hint overlap")
        assert(bottom(view.hint)<=p.top.h,"hint overflow")
        for _,remaining in ipairs({90,75,71,15,11}) do
            local hotText,active=__HotBank.hudText(remaining)
            __HudLayout.hot(view,hotText,active)
            assert(view.hotBank.Visible==(hotText~=""))
            if view.hotBank.Visible then
                assert(bottom(view.hotBank)<=p.top.h)
                assert(not view.stage.Visible,"slim header shows stage under the hot countdown")
                local bounds=game:GetService("TextService"):GetTextSize(hotText,view.hotBank.TextSize,view.hotBank.Font,Vector2.new(10000,10000))
                assert(bounds.X<=view.hotBank.Size.X.Offset,"hot countdown does not fit")
            end
        end
        for _,score in ipairs({"CYAN 999 : 999","GOLD 999 : 999","VAULT 1999/180"}) do
            for _,remaining in ipairs({90,75,11,5}) do
                local text,active=__HotBank.hudText(remaining,score)
                __HudLayout.hot(view,text,active,Color3.new(1,1,1))
                assert(view.hotBank.Visible and not view.stage.Visible and view.hotBank.Text:sub(1,#score)==score)
                local bounds=game:GetService("TextService"):GetTextSize(text,view.hotBank.TextSize,view.hotBank.Font,Vector2.new(10000,10000))
                assert(bounds.X<=view.hotBank.Size.X.Offset,"shared score does not fit: "..text.." "..bounds.X)
            end
        end
        __HudLayout.hot(view,"",false)
        assert(view.stage.Visible)
        do
            -- Numbers and captions never reach the centre stage/timer column.
            local w,c=p.top.w,__Layout.header(p.short).center
            for _,obj in ipairs({view.bank,view.bankCaption}) do assert(w*obj.Position.X.Scale+obj.Position.X.Offset+w*obj.Size.X.Scale+obj.Size.X.Offset<=w*.5-c+.1) end
            for _,obj in ipairs({view.carry,view.carryCaption}) do assert(w*obj.Position.X.Scale+obj.Position.X.Offset>=w*.5+c-.1) end
            assert(view.timer.Size.X.Offset<=2*c)
            assert(bottom(view.stage)<=view.meter.Position.Y.Offset and bottom(view.carry)<=view.meter.Position.Y.Offset)
        end
        local ballot=__TrialBallot.plan(p.w,p.h,p.touch)
        -- The vote footer is hidden since the lobby polish; check it only when shown.
        assert(not view.voteSub.Visible or bottom(view.voteSub)<=ballot.panel.h,"vote footer overflow")
        assert(view.quickPlay.dock.Size.Y.Offset==ballot.dock.h and view.quickPlay.close.Size.Y.Offset>=44 and not view.quickPlay.panel:FindFirstChild("Vote next step"))
        assert(not view.quickPlay.auto.Visible and not view.quickPlay.ranks.Visible and not view.mute.Visible)
        assert(view.quickPlay.open.Parent==view.quickPlay.context and view.quickPlay.watch.Parent==view.quickPlay.context)
        do -- Jump in sits beside Watch, both full touch height, and leaves when the offer ends.
            local quick=view.quickPlay; local w,h=ballot.context.w,ballot.context.h
            assert(quick.jump.Parent==quick.context and quick.roundActions(true,true)==quick.jump and quick.jump.Visible and quick.jump.Selectable)
            local jumpWidth=quick.jump.Size.X.Scale*w+quick.jump.Size.X.Offset; local watchLeft=quick.watch.Position.X.Scale*w+quick.watch.Position.X.Offset
            local watchWidth=quick.watch.Size.X.Scale*w+quick.watch.Size.X.Offset
            assert(h>=44 and jumpWidth>=44 and watchWidth>=44 and jumpWidth<=watchLeft and watchLeft+watchWidth<=w+.01)
            assert(quick.roundActions(true,false)==quick.watch and not quick.jump.Visible and not quick.jump.Active and quick.watch.Size.X.Scale==1)
            assert(quick.roundActions(false,false)==nil)
        end
        assert(ballot.context.h>=44 and ballot.context.w>=44)
        for _,b in ipairs({view.quickPlay.queue,view.quickPlay.invite,view.quickPlay.locker,view.quickPlay.goals,view.quickPlay.profile}) do
            assert(b.Size.Y.Offset>=44 and ballot.dock.w*b.Size.X.Scale+b.Size.X.Offset>=44 and bottom(b)<=ballot.dock.h)
        end
        assert(view.pass.Parent==view.guide and not view.pass.Visible and view.pass.Size.Y.Scale==1)
        assert(p.guide.h>=44)
        assert(view.quickPlay.panel.Size.Y.Offset==ballot.panel.h)
        local t=workspace:GetServerTimeNow()
        for _,stage in ipairs({"arena","mode"}) do
            view.quickPlay.update({phase="INTERMISSION",queued=true,tutorial=3,voteStage=stage,mapChoices={"sky","temple","frost"},mapVoteEndsAt=t+8,endsAt=t+15,lockedMap="sky",eventMode="power",counts={sky=12},modeCounts={solo=12},vote="sky",modeVote="solo"})
            local visible=0
            for _,entries in ipairs({view.quickPlay.maps,view.quickPlay.modes}) do
                for _,entry in pairs(entries) do
                    if entry.button.Visible then
                        visible+=1
                        local bh=entry.button.Size.Y.Offset
                        local bw=ballot.panel.w*entry.button.Size.X.Scale+entry.button.Size.X.Offset
                        assert(bottom(entry.button)<=ballot.footerY and bh>=44 and bw>=44)
                        for _,obj in ipairs({entry.title,entry.sub,entry.count,entry.preview}) do
                            if obj.Visible then
                                local x=obj.Position.X.Scale*bw+obj.Position.X.Offset
                                local y=obj.Position.Y.Scale*bh+obj.Position.Y.Offset
                                local w=obj.Size.X.Scale*bw+obj.Size.X.Offset
                                local h=obj.Size.Y.Scale*bh+obj.Size.Y.Offset
                                assert(x>=0 and y>=0 and x+w<=bw+.1 and y+h<=bh+.1,"card content outside")
                            end
                        end
                        assert(entry.title.Text==entry.heading and entry.preview:IsA("Frame"))
                        if stage=="arena" then assert(entry.preview["Original arena thumbnail"].Image:match("^rbxassetid://%d+$")) end
                    end
                end
            end
            assert(visible==3)
        end
        local footer=p.result.h+view.resultPersonal.Position.Y.Offset
        assert(bottom(view.awards)<=footer,"awards/personal overlap")
        if view.haulAward.Visible then
            assert(bottom(view.awards)<=view.haulAward.Position.Y.Offset,"awards/haul overlap")
            assert(bottom(view.haulAward)<=footer,"haul/personal overlap")
        end
        assert(view.dash.Size.X.Offset>=44 and view.dash.Size.Y.Offset>=44)
        assert(not __Layout.overlap(p.toast,p.dash),"feedback covers dash")
        if p.short then
            for _,row in ipairs(view.leaderRows) do assert(row.Visible,"short screen loses a standings row") end
        end
        layouts+=1
    end
end
local quick=view.quickPlay
local t=workspace:GetServerTimeNow()
local offers={"sky","temple","frost"}
quick.update({phase="INTERMISSION",queued=true,tutorial=3,voteStage="arena",mapChoices=offers,mapVoteEndsAt=t+8,endsAt=t+15,counts={},modeCounts={}})
quick.sync(quick.opened)
assert(quick.opened and quick.panel.Visible and quick.shade.Visible,"queued players should see map vote automatically")
assert(not quick.panel:FindFirstChild("arena") and not quick.panel:FindFirstChild("mode") and not quick.setPage,"no manual stage navigation")
assert(quick.auto.Text=="Repeat off" and quick.toggleAuto() and sends[#sends][1]=="autoJoin" and sends[#sends][2]==true)
for _,id in ipairs(offers) do
    assert(quick.maps[id].button.Visible and quick.choose("arena",id))
    assert(sends[#sends][1]=="vote" and sends[#sends][2]==id)
end
assert(not quick.choose("arena","harbor") and not quick.choose("mode","solo"))
quick.update({phase="INTERMISSION",queued=true,tutorial=3,voteStage="arena",mapChoices=offers,mapVoteEndsAt=t+8,endsAt=t+15,vote="frost",counts={frost=1}})
assert(quick.page=="arena" and string.find(quick.maps.frost.selected.Text,"✓",1,true),"ack must not advance")
assert(quick.maps.frost.count.Visible and not quick.maps.sky.count.Visible and not quick.footer.Visible)
quick.setOpen(false); assert(not quick.opened and not quick.panel.Visible)
quick.update({phase="INTERMISSION",queued=true,tutorial=3,voteStage="mode",mapChoices=offers,mapVoteEndsAt=t,endsAt=t+7,lockedMap="frost",vote="frost",eventMode="vault",modeCounts={}})
quick.sync(quick.opened)
assert(quick.opened and quick.page=="mode" and not quick.maps.frost.button.Visible and quick.modes.solo.button.Visible)
assert(string.find(quick.panel["Stage detail"].Text,"Frost Station",1,true) and quick.close.NextSelectionDown==quick.modes.solo.button)
assert(not quick.choose("arena","frost"))
for i,event in ipairs(__Arcade.EventModes) do
    quick.update({phase="INTERMISSION",queued=true,tutorial=3,voteStage="mode",mapChoices=offers,mapVoteEndsAt=t+i,endsAt=t+7+i,lockedMap="frost",eventMode=event,modeCounts={[event]=2}})
    quick.sync(quick.opened)
    assert(quick.modes[event].title.Text==__Arcade.ModeInfo[event].name and quick.modes[event].count.Text=="2 votes")
    local n=0; for _,entry in pairs(quick.modes) do if entry.button.Visible then n+=1; assert(bottom(entry.button)<=quick.footer.Position.Y.Offset) end end
    assert(n==3)
    for _,id in ipairs({"solo","teams",event}) do
        assert(quick.modes[id].button.Visible and quick.choose("mode",id))
        assert(sends[#sends][1]=="mode" and sends[#sends][2]==id)
    end
    for _,other in ipairs(__Arcade.EventModes) do if other~=event then assert(not quick.choose("mode",other)) end end
end
quick.update({phase="INTERMISSION",queued=true,tutorial=3,voteStage="mode",mapChoices=offers,mapVoteEndsAt=t+4,endsAt=t+11,lockedMap="frost",eventMode="power",modeVote="solo",modeCounts={solo=1}})
assert(string.find(quick.modes.solo.selected.Text,"✓",1,true) and not quick.footer.Visible and not quick.modes.teams.count.Visible)
quick.update({phase="COUNTDOWN",queued=true,tutorial=3,seconds=3})
assert(not quick.opened and not quick.panel.Visible and not quick.shade.Visible and not quick.choose("mode","solo"))
quick.update({phase="WAITING",queued=false,tutorial=3,seconds=0}); assert(not quick.status.Visible and quick.queue.Size.X.Scale==1 and quick.queue.TextSize>quick.invite.TextSize,"idle play must dominate")
-- Auto-joined: "Next match in Ns" is the headline and Sit out is secondary (still a 44 px target).
quick.update({phase="INTERMISSION",queued=true,tutorial=3,seconds=17,endsAt=workspace:GetServerTimeNow()+17})
assert(quick.status.Visible and string.find(quick.status.Text,"Next match in",1,true),"queued headline missing")
assert(quick.queue.Text=="Sit out" and quick.status.TextSize>quick.queue.TextSize and quick.queue.Size.X.Scale<.5 and quick.queue.Size.Y.Offset>=44,"Sit out must be secondary")
quick.update({phase="WAITING",queued=true,tutorial=3,seconds=0}); assert(quick.status.Visible and quick.status.Text=="Queued for the next match")
quick.update({phase="WAITING",queued=false,tutorial=3,seconds=0}); assert(not quick.status.Visible and quick.queue.Size.X.Scale==1 and quick.queue.Text=="PLAY")
quick.update({phase="INTERMISSION",queued=true,tutorial=3,voteStage="arena",mapChoices=offers,mapVoteEndsAt=t+18,endsAt=t+25,activity={start=t,next=1,order={1,2,3},deadline=t+30}})
assert(quick.eligible and not quick.opened,"don't interrupt active arcade attempt")
-- Phone landscape with room in Roblox's top bar: the slim header moves there.
local barPlan=__Layout.plan(733,313,true,{x=164,y=0,w=560,h=58})
assert(barPlan.topInBar)
__HudLayout.apply(view,barPlan,{})
assert(view.top.Parent==view.barGui and view.barGui.IgnoreGuiInset and view.top.Size.Y.Offset==__Layout.SlimHeight)
__HudLayout.apply(view,__Layout.plan(733,313,true),{})
assert(view.top.Parent==view.gui)
local held=view.meter; view.meter=nil
local ok,err=pcall(function() __HudLayout.apply(view,__Layout.plan(360,640,true),{}) end)
assert(not ok and string.find(tostring(err),"HudView must export carry meter",1,true),"missing-export regression must fail explicitly")
view.meter=held
for _,tab in ipairs({"Career","Locker","Goals","Ranks"}) do
    view.careerPanel.tab=tab; view.careerPanel.signature=nil
    view.careerPanel:update({profile=profile,saveStatus="LOCAL • NO SAVE",rankings={global={},weekly={},status="Local"}})
    assert(#view.career:FindFirstChild("Career content"):GetChildren()>1,"empty "..tab)
end
view.careerPanel.tab="Locker"; view.careerPanel.category="Effects"; view.careerPanel.signature=nil
view.careerPanel:update({profile=profile,saveStatus="LOCAL • NO SAVE",rankings={global={},weekly={}}})
local pulseCard=view.career:FindFirstChild("Career content"):FindFirstChild("Item deposit_pulse",true)
assert(pulseCard and pulseCard:IsA("TextButton") and not pulseCard:FindFirstChild("Inspect"),"cosmetic card must be directly tappable")
local highlights=view.career:FindFirstChild("Locker highlights",true)
assert(highlights and highlights:FindFirstChild("EQUIPPED"):IsA("TextButton") and highlights:FindFirstChild("NEXT UNLOCK"):IsA("TextButton"),"locker highlight previews missing")
-- Celebration previews replay the effect with a cheering mannequin, not static sticks.
do
    local holder=Instance.new("Frame"); holder.Size=UDim2.fromOffset(600,400); holder.Visible=true; holder.Parent=view.gui
    local preview=__CosmeticPreview.create(holder)
    for _,item in ipairs(__Career.Celebrations) do
        preview:show("celebration",item,true,false)
        local model=holder:FindFirstChild("Orb Rush mannequin",true)
        local sparks,rings=0,0
        for _,p in ipairs(model:GetChildren()) do
            if p.Name=="Celebration spark" then sparks+=1 elseif p.Name=="Celebration ring" then rings+=1 end
            assert(p.Name~="Victory sample","static celebration sample left in "..item.id)
        end
        assert(sparks==__CelebrationPreview.Balls and rings==__CelebrationPreview.Rings and preview.celebration and #preview.celebration.arms==6,item.id)
    end
    preview:show("trail",__Career.item("trail",__Career.Trails[1].id),true,false)
    assert(preview.celebration==nil)
    holder:Destroy()
end
view.careerPanel.category="Shop"; view.careerPanel.shopSection="Bundles"; view.careerPanel.signature=nil
view.careerPanel:render(true)
assert(view.career:FindFirstChild("Career content"):FindFirstChild("Item starter_bundle",true),"missing bundle")
local guide=__Guidance.create(orbs,view.guide,view.arrow,view.guideText,view.cyan,view.gold,view.purple)
view.guide.Visible=true
local state={profile=profile,playing=false,inMatch=false,queued=false,tutorial=2,trialTarget=Vector3.new(8,100,0),trial={next=1,start=100},practiceOrb=Vector3.new(5,100,0),practiceBank=Vector3.new(-5,100,0),practiceBoost=Vector3.new(0,100,5)}
guide.update(state,root,100)
assert(string.find(view.guideText.Text,"PRACTICE BANK",1,true) and view.arrow.Visible,"first bank guidance missing")
state.tutorial=0; guide.update(state,root,101)
assert(string.find(view.guideText.Text,"PRACTICE ORB",1,true) and view.arrow.Visible)
state.tutorial=1; guide.update(state,root,102)
assert(string.find(view.guideText.Text,"BOOST PAD",1,true) and view.arrow.Visible)
state.tutorial=3; guide.update(state,root,103)
assert(string.find(view.guideText.Text,"TRIAL START",1,true))
state.playing=true; state.inMatch=true; state.mode="haul"; state.carry=11; state.capacity=12; state.seconds=50
guide.update(state,root,104)
assert(view.guideText.Text=="FIND FITTING ORBS" and not view.arrow.Visible,"invalid haul bank recommendation")
state.carry=12; guide.update(state,root,105)
assert(string.find(view.guideText.Text,"BANK",1,true))
state.mode="power"; state.carry=0; state.powerTargets={{kind="magnet",pos=root.Position+Vector3.new(8,0,0)}}
guide.update(state,root,106); assert(string.find(view.guideText.Text,"MAGNET",1,true),"power target guidance")
state.carry=12; state.eventName="ORB STORM"; state.eventPos=root.Position+Vector3.new(5,0,0); state.eventUntil=120
guide.update(state,root,107); assert(string.find(view.guideText.Text,"BANK",1,true),"storm overrode full load")
state.carry=0; state.powerTargets=nil; state.eventPos=nil; state.eventName=""
-- Exercise real proxy construction, then simulate late-streamed mesh pieces.
local art=__OrbArt.create(folder)
local collectible=Instance.new("Part")
collectible.Name="Gold stream test"; collectible.Anchored=true
collectible.Position=root.Position+Vector3.new(4,0,0)
collectible:SetAttribute("Kind","gold"); collectible:SetAttribute("Generation",1); collectible.Parent=orbs
local source=Instance.new("Model"); source.Name="Imported sun-orb"; source.Parent=collectible
local function jewel(name)
    local mesh=Instance.new("MeshPart"); mesh.Name=name; mesh.Anchored=true
    mesh.CFrame=CFrame.new(collectible.Position); mesh.LocalTransparencyModifier=.25
    mesh.Parent=source; return mesh
end
local first=jewel("First facet")
local quality={avatarDistance=105,orbDistance=75,particles=1}
art.update(orbs,root.Position,110,quality,true)
assert(first.LocalTransparencyModifier==1,"initial facet not hidden")
local proxyFolder=folder:FindFirstChild("Local polished collectibles")
assert(proxyFolder and #proxyFolder:GetChildren()==1)
local late=jewel("Late facet")
task.wait()
art.update(orbs,root.Position,110.1,quality,true)
assert(first.LocalTransparencyModifier==1 and late.LocalTransparencyModifier==1,"late facet escaped proxy")
assert(#proxyFolder:GetChildren()==1 and #proxyFolder:GetChildren()[1]:GetChildren()==2,"proxy was not rebuilt")
late.Parent=folder
task.wait()
art.update(orbs,root.Position,110.2,quality,true)
assert(late.LocalTransparencyModifier==.25,"departed facet transparency leaked")
assert(#proxyFolder:GetChildren()[1]:GetChildren()==1,"old facet retained")
art.update(orbs,root.Position,110.3,quality,false)
assert(first.LocalTransparencyModifier==.25 and #proxyFolder:GetChildren()==0,"reduced-motion teardown leaked")
art.destroy(); collectible:Destroy(); late:Destroy()
-- Real native jewels must remain centered even when an orb is pooled/moved.
local actual=Instance.new("Part"); actual.Anchored=true; actual.Size=Vector3.one*2.6; actual.Position=root.Position+Vector3.new(5,0,0); actual:SetAttribute("Kind","purple"); actual:SetAttribute("Generation",2); actual.Parent=orbs
assert(__OrbJewels.build(actual,"purple"))
local native=__OrbArt.create(folder)
native.update(orbs,root.Position,120,quality,true)
local localJewel=folder:FindFirstChild("Local polished collectibles"):GetChildren()[1]
assert(localJewel and #localJewel:GetChildren()==17)
assert((localJewel:FindFirstChild("Polished jewel core").Position-actual.Position).Magnitude<.2)
actual.CFrame=CFrame.new(root.Position+Vector3.new(9,1,0)); actual:SetAttribute("Generation",3)
native.update(orbs,root.Position,120.3,quality,true)
localJewel=folder:FindFirstChild("Local polished collectibles"):GetChildren()[1]
assert((localJewel:FindFirstChild("Polished jewel core").Position-actual.Position).Magnitude<.2,"pooled local jewel drift")
native.update(orbs,root.Position,120.4,quality,false)
assert(#folder:FindFirstChild("Local polished collectibles"):GetChildren()==0)
for _,p in ipairs(actual:FindFirstChild("Orb jewel"):GetChildren()) do assert(p.LocalTransparencyModifier==0) end
-- The blocked-capacity marker is local and must follow the actual capacity
-- boundary, including pooled generations, and restore native transparency.
native.update(orbs,root.Position,120.5,quality,false,4)
local polish=folder:FindFirstChild("Local polished collectibles")
local marker=polish:FindFirstChild("Won't fit ring")
assert(marker and marker.Adornee==actual and not marker.AlwaysOnTop)
for _,p in ipairs(actual:FindFirstChild("Orb jewel"):GetChildren()) do assert(p.LocalTransparencyModifier>=.58-1e-6) end -- engine stores transparency as float32
native.update(orbs,root.Position,120.6,quality,false,5)
assert(not polish:FindFirstChild("Won't fit ring"))
for _,p in ipairs(actual:FindFirstChild("Orb jewel"):GetChildren()) do assert(p.LocalTransparencyModifier==0) end
actual:SetAttribute("Generation",4)
native.update(orbs,root.Position,120.9,quality,false,0)
assert(polish:FindFirstChild("Won't fit ring"))
native.destroy()
for _,p in ipairs(actual:FindFirstChild("Orb jewel"):GetChildren()) do assert(p.LocalTransparencyModifier==0) end
actual:Destroy()
-- Test the exact runtime local fade controller using real rotated geometry.
local tags=game:GetService("CollectionService")
local function scenePart(name,position,collide,tag)
    local p=Instance.new("Part"); p.Name=name; p.Size=Vector3.new(2,5,2)
    p.CFrame=CFrame.new(position)*CFrame.Angles(0,.55,0); p.Anchored=true
    p.CanCollide=collide; p.CanTouch=false; p.CanQuery=collide
    p.Parent=folder; p.LocalTransparencyModifier=.18
    if tag then tags:AddTag(p,"OrbRushCameraRelief") end
    return p
end
local camera=CFrame.lookAt(Vector3.new(0,104,14),Vector3.new(0,101,0))
local prop=scenePart("Nonqueryable scenic obstruction",Vector3.new(0,102,7),false,true)
local wall=scenePart("Actual gameplay obstacle",Vector3.new(0,102,4),true,true)
local orb=scenePart("Unmarked target",Vector3.new(0,102,3),false,false)
local relief=__CameraClarity.create(folder)
assert(relief.update(1,camera,Vector3.new(0,100,0),Vector3.zero)==1)
local function alphaIs(p,expected) return math.abs(p.LocalTransparencyModifier-expected)<.0001 end
assert(alphaIs(prop,.84) and alphaIs(wall,.18) and alphaIs(orb,.18),"fade leaked beyond safe scenery")
relief.clear()
assert(alphaIs(prop,.18),"original opacity not restored")
-- Preserve the previous LOD alpha, including a mid-fade value.
prop.LocalTransparencyModifier=.42
assert(relief.update(1.1,camera,Vector3.new(0,100,0),Vector3.zero)==1)
local away=CFrame.lookAt(Vector3.new(0,104,14),Vector3.new(0,104,24))
assert(relief.update(1.2,away,Vector3.new(0,100,0),Vector3.zero)==0)
assert(alphaIs(prop,.42),"LOD opacity not restored")
-- Camera-to-runner clear, but the look-ahead route is obstructed.
prop.CFrame=CFrame.new(5,102,7)
assert(relief.update(1.4,camera,Vector3.new(0,100,0),Vector3.new(35,0,0))==1)
relief.update(1.5,nil,nil,nil)
assert(alphaIs(prop,.42),"lost camera did not restore opacity")
-- A coarse local architecture clone is eligible, but unrelated tagged
-- geometry and scenery that became collidable must never fade.
local coarse=Instance.new("Folder"); coarse.Name="Orb Rush coarse architecture"; coarse.Parent=workspace
local low=scenePart("Coarse blocker",Vector3.new(0,102,7),false,true); low.Parent=coarse
local outside=scenePart("Other scene",Vector3.new(0,102,7),false,true); outside.Parent=workspace
prop.CanCollide=true
assert(relief.update(2,camera,Vector3.new(0,100,0),Vector3.zero)==1)
assert(alphaIs(low,.84) and alphaIs(outside,.18) and alphaIs(prop,.42))
relief.clear(); assert(alphaIs(low,.18))
coarse:Destroy(); outside:Destroy()
prop:Destroy(); wall:Destroy(); orb:Destroy()
-- A stale interpolation tag may exist during streaming or place migration;
-- the local controller must still refuse to proxy a physical deck.
local deckModel=Instance.new("Folder"); deckModel.Parent=folder
local deck=Instance.new("Part"); deck.Name="Moving deck"; deck.Anchored=true; deck.Position=Vector3.new(0,100,5); deck.Parent=deckModel
tags:AddTag(deck,"OrbRushInterpolate")
local interp=__VisualInterpolation.create(folder)
interp.update(.05,10,Vector3.new(0,100,0),quality,true,root,{inMatch=true})
assert(deck.LocalTransparencyModifier==0 and #workspace:FindFirstChild("Orb Rush interpolated visuals"):GetChildren()==0,"physical deck proxied")
deck.Position+=Vector3.new(1,0,0)
interp.update(.05,10.5,Vector3.new(0,100,0),quality,true,root,{inMatch=true})
assert(deck.LocalTransparencyModifier==0 and #workspace:FindFirstChild("Orb Rush interpolated visuals"):GetChildren()==0)
workspace:FindFirstChild("Orb Rush interpolated visuals"):Destroy(); deckModel:Destroy()
-- Run the actual client scene controller against every authored set piece.
local sceneParts=0
for _,id in ipairs(__Rules.Maps) do
    local sceneWorld=Instance.new("Folder"); sceneWorld.Parent=folder
    local scene=__ArenaKinetics.build({scenery=sceneWorld},id,{ground=Color3.fromRGB(35,46,58),accent=Color3.fromRGB(53,232,255)})
    local controller=__SceneDetail.create(sceneWorld)
    local bases={}
    for _,p in ipairs(scene.parts) do bases[p]={cf=p.CFrame,alpha=p.Transparency}; sceneParts+=1 end
    local q={avatarDistance=105,particles=1}
    controller.update(100,Vector3.zero,q,true,false)
    controller.update(101.4,Vector3.zero,q,true,true)
    local changed=0
    for _,p in ipairs(scene.parts) do
        if p.CFrame~=bases[p].cf or math.abs(p.Transparency-bases[p].alpha)>.01 then changed+=1 end
    end
    assert(changed>0,id.." client choreography not running")
    controller.update(102,Vector3.zero,q,false,false)
    for _,p in ipairs(scene.parts) do assert(p.CFrame==bases[p].cf and p.Transparency==bases[p].alpha,id.." reduced motion did not restore art") end
    controller.update(103,Vector3.zero,{avatarDistance=48,particles=.3},true,false)
    for _,p in ipairs(scene.parts) do assert(p.CFrame==bases[p].cf and p.Transparency==bases[p].alpha,id.." low-graphics choreography still active") end
    controller.update(104,Vector3.zero,q,true,false)
    for _,p in ipairs(scene.parts) do tags:RemoveTag(p,"OrbRushSceneDetail") end
    controller.update(105,Vector3.zero,q,true,false)
    for _,p in ipairs(scene.parts) do assert(p.CFrame==bases[p].cf and p.Transparency==bases[p].alpha,"removed tag retained animation") end
    sceneWorld:Destroy()
end
local handler
local lastText,lastPriority
local effects=__WorldVisuals.create({player=player,world=folder,orbs=orbs,bots=bots,
    fxEvent={OnClientEvent={Connect=function(_,fn) handler=fn end}},getState=function() return state end,
    flash=function(msg,_,priority) lastText=msg; lastPriority=priority end,play=function() end,cue=function() end,
    cameraFX=view.cameraFX,bank=view.bank,white=view.white,cyan=view.cyan,gold=view.gold,purple=view.purple,colors=view.colors})
assert(handler,"effect listener not installed")
effects.update(nil,110,root,true)
-- Regression: the lobby checkpoint needs the Vector3, not the trial state table.
local lobbyState=table.clone(state)
lobbyState.playing=false; lobbyState.inMatch=false; lobbyState.queued=false; lobbyState.tutorial=3
lobbyState.activityTarget=nil; lobbyState.trial={next=1}; lobbyState.trialTarget=Vector3.new(8,100,0)
effects.update(lobbyState,110.01,root,true)
local markerFolder=workspace:FindFirstChild("Local Orb Rush Effects")
local checkpoint=markerFolder and markerFolder:FindFirstChild("Next checkpoint")
assert(checkpoint and (checkpoint.Position-(lobbyState.trialTarget-Vector3.new(0,2.62,0))).Magnitude<.01,"lobby checkpoint position")
lobbyState.trialTarget={next=1}
effects.update(lobbyState,110.02,root,true)
assert(not markerFolder:FindFirstChild("Next checkpoint"),"invalid checkpoint position was not cleared")
lobbyState.trialTarget=Vector3.new(8,100,0); lobbyState.queued=true
effects.update(lobbyState,110.03,root,true)
assert(markerFolder:FindFirstChild("Next checkpoint"),"checkpoint should remain visible while queued")
effects.update(nil,110.04,root,true)
handler("pickup","purple",root.Position+Vector3.new(3,0,0),5)
assert(lastPriority==2 and string.find(lastText,"+5",1,true))
handler("bank",12,root.Position,Vector3.zero)
assert(lastPriority==3 and string.find(lastText,"FULL HAUL",1,true))
handler("capacity",5,1)
assert(lastPriority==0)
handler("event","TEST EVENT",Vector3.zero)
handler("vaultMove",Vector3.zero,20)
handler("speed",root.Position)
handler("power","MAGNET",root.Position); assert(lastText=="MAGNET ACQUIRED")
handler("carryUpgrade",root.Position,13); assert(string.find(lastText,"13",1,true))
handler("teamGoal",Vector3.zero); assert(lastText=="TEAM GOAL COMPLETE • MAGNET!")
handler("coopGoal",Vector3.zero); assert(lastText=="SHARED VAULT FILLED!")
handler("rail",false,root.Position); assert(lastText=="GRIND RAIL")
handler("launchRing",root.Position,Vector3.new(34,60,0),workspace:GetServerTimeNow()); assert(lastText=="LAUNCH RING")
handler("teamPass",4,true,root.Position,root.Position+Vector3.new(4,0,0)); assert(string.find(lastText,"PASSED +4",1,true))
handler("teamPass",4,false,root.Position,root.Position+Vector3.new(4,0,0)); assert(string.find(lastText,"RECEIVED +4",1,true))
handler("finalRush","SKY SURGE",Color3.new(1,1,1)); assert(lastText=="SKY SURGE • FINAL RUSH")
state.finalRush=true; state.identity={color={158,194,255}}
effects.update(state,workspace:GetServerTimeNow(),root,true)
local lighting=game:GetService("Lighting")
local grade=lighting:FindFirstChild("Orb Rush Final Rush Grade"); assert(grade and grade.Brightness>=0 and grade.Contrast<.025)
state.finalRush=false; effects.update(state,workspace:GetServerTimeNow(),root,true)
assert(not lighting:FindFirstChild("Orb Rush Final Rush Grade"),"final grade leaked")
for _,style in ipairs({"pulse","shockwave","prism","firework","crown"}) do handler("bank",12,root.Position,Vector3.zero,style); assert(string.find(lastText,"FULL HAUL",1,true)) end
state.profile.settings.motion=false
handler("dash",root.Position,Vector3.new(1,0,0))
effects.update(state,workspace:GetServerTimeNow(),root,false)
task.wait(.8)
local fx=workspace:FindFirstChild("Local Orb Rush Effects")
if fx then fx:Destroy() end
folder:Destroy()
return "ORB_CLIENT_CONTRACT_PASS",game.PlaceVersion,layouts,4,"real widgets, layout, tabs, guidance, effects, scene animation and reduced motion; no rendered client",sceneParts
