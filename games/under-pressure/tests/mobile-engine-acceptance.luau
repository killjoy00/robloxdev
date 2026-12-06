-- Isolated headless engine task. Never call remotes, write DataStores, teleport or save a place.
-- Checks actual published module constructors/properties, NOT client rendering or touch input.
local RS=game:GetService("ReplicatedStorage")
local Client=game:GetService("StarterPlayer").StarterPlayerScripts.GameClient
local M=require(RS.Shared.MobileLayout)
assert(game.PlaceId==111700655370661 and game.GameId==10780662763,"wrong place")
local gui=Instance.new("ScreenGui")
local noop=function()end
local results={}
local function record(k,value)results[k]=value;print("DT_MOBILE",k,value)end
local function rectHeight(size,parent)return size.Y.Scale*parent+size.Y.Offset end
local plan=M.plan(570,240)
local Passage=require(Client.Passage)
local passage=Passage.new(gui)
if Passage.resize then Passage.resize(passage,plan) end
local passageH=rectHeight(passage.root.Size,plan.h)
local viewH=rectHeight(passage.view.Size,passageH)
record("departure_view_height",viewH)
local close=nil
for _,v in ipairs(passage.root:GetChildren())do if v:IsA("TextButton")then close=v;break end end
assert(close)
record("departure_close_height",rectHeight(close.Size,passageH))
Passage.play(passage,"departure",{id="engine-test",count=1,ship="classic"})
assert(passage.ship and passage.ship.PrimaryPart and passage.root.Visible)
Passage.frame(passage,false);Passage.hide(passage);assert(not passage.root.Visible)
Passage.play(passage,"homecoming",{id="engine-return",count=1,rank=1,total=20,ship="classic"});assert(passage.ship and passage.root.Visible);Passage.frame(passage,true);Passage.hide(passage)
local party=require(Client.RescueParty)
local scroll=Instance.new("ScrollingFrame");scroll.Parent=gui
local rescue=party.new(scroll,"qa",noop)
if party.resize then party.resize(rescue,plan) end
record("rescue_tile_height",rescue.tiles[1].Size.Y.Offset)
record("rescue_next_height",rescue.next.Size.Y.Offset)
local Guide=require(Client.GuideUI)
local guide=Guide.new(gui,noop,noop);Guide.resize(guide,plan)
record("welcome_button_height",guide.start.Size.Y.Offset)
local H=require(Client.HarborUI)
local harbor=H.new(gui,noop,noop,noop,noop,noop,noop);H.resize(harbor,plan)
record("harbor_berth_height",harbor.chips.practice.Size.Y.Offset)
record("harbor_route_height",harbor.routeButton.Size.Y.Offset)
harbor.beacon:Destroy()
if EXPECT_FIXED then
 local social=require(Client.SocialUI).new(gui,{InvokeServer=function()error("unexpected remote call")end},"qa")
 social.state={phase="dive"};social:resize(plan,false,true)
 assert(social.close.Size.Y.Offset==44 and social.strip.Size.X.Offset==-108)
 assert(social.chatButtons[1].Size.Y.Offset==44)
 record("drawer_close_height",social.close.Size.Y.Offset)
 local E=require(Client.ExteriorCamera);local exterior=E.new(gui,"qa");E.resize(exterior,plan);E.show(exterior,true)
 assert(exterior.caption.Parent==gui and exterior.caption.Size.Y.Offset==44 and not exterior.frame.Visible)
 exterior.collapsed=false;E.resize(exterior,plan);assert(exterior.frame.Visible and exterior.frame.Size.Y.Offset==plan.sceneHeight and exterior.view.Size.Y.Scale==1)
 record("exterior_full_view_height",exterior.frame.Size.Y.Offset)
 E.show(exterior,false);assert(not exterior.caption.Visible and not exterior.frame.Visible)
 local O=require(Client.OutcomeScreen);local outcome=O.new(gui,noop,"qa");O.resize(outcome,plan,true);assert(outcome.close.Size.Y.Offset==44)
 record("result_dismiss_height",outcome.close.Size.Y.Offset)
 local L=require(RS.Shared.CrewLayout);local Animal=require(Client.AnimalCrew)
 local actors=Instance.new("Folder");actors.Parent=gui
 local smallest=math.huge
 for _,dims in ipairs({{570,240},{667,284},{390,650},{320,480}})do
  local layout=M.plan(dims[1],dims[2]);local fullH=layout.h+54;local aspect=layout.w/fullH
  local roster={};for i=1,100 do roster[i]={id=tostring(i)}end
  local selected=M.stage(roster,"50",nil,M.stageLimit(layout.w/layout.h))
  local seats=L.seats(selected);local center,clear=M.cameraBand(layout,36,fullH);local fit=M.fit(seats,aspect,clear)
  local aim=Vector3.new(fit.x,fit.y,fit.z);local pos=aim+Vector3.new(0,math.min(6,fit.distance*.1),fit.distance)
  local tan=math.tan(math.rad(34));local pitch=math.clamp(math.atan((.5-center)*2*tan),-.24,.24)
  local cf=CFrame.lookAt(pos,aim)*CFrame.Angles(-pitch,0,0)
  for i,seat in ipairs(seats)do
   local rig=Animal.create(actors,seat.player.id,"QA",({"rabbit","axolotl","pufferfish"})[i],1,seat.player.id=="50","crown")
   rig.model:ScaleTo(seat.scale);Animal.pose(rig,seat,0,0,true,#seats)
   local box,sz=rig.model:GetBoundingBox();local top,bottom=math.huge,-math.huge
   for _,x in ipairs({-.5,.5})do for _,y in ipairs({-.5,.5})do for _,z in ipairs({-.5,.5})do
    local q=cf:PointToObjectSpace(box:PointToWorldSpace(Vector3.new(sz.X*x,sz.Y*y,sz.Z*z)))
    assert(q.Z<0)
    local px=layout.w*(.5+q.X/(-q.Z*2*tan*aspect));local py=fullH*(.5-q.Y/(-q.Z*2*tan))
    assert(px>=0 and px<=layout.w and py>=36+layout.sceneTop-3 and py<=36+layout.sceneBottom+3,"projected avatar outside clear scene")
    top=math.min(top,py);bottom=math.max(bottom,py)
   end end end
   smallest=math.min(smallest,bottom-top);rig.model:Destroy()
  end
 end
 actors:Destroy();record("smallest_projected_avatar_height",smallest);assert(smallest>=32)
 assert(viewH>=120,"departure view too small")
 assert(rectHeight(close.Size,passageH)>=44,"departure close too small")
 assert(rescue.tiles[1].Size.Y.Offset>=44 and rescue.next.Size.Y.Offset>=44,"rescue touch targets too small")
 assert(guide.start.Size.Y.Offset>=44 and harbor.chips.practice.Size.Y.Offset>=44 and harbor.routeButton.Size.Y.Offset>=44,"harbor touch targets too small")
else
 assert(viewH<100 and rectHeight(close.Size,passageH)<44 and rescue.tiles[1].Size.Y.Offset<44,"baseline no longer matches known defects")
end
gui:Destroy()
return "DT_MOBILE_ENGINE_COMPLETE",results
