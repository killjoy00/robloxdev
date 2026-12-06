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
local harbor=H.new(gui,noop,noop,noop,noop,noop);H.resize(harbor,plan)
record("harbor_berth_height",harbor.chips.practice.Size.Y.Offset)
record("harbor_route_height",harbor.routeButton.Size.Y.Offset)
harbor.beacon:Destroy()
if EXPECT_FIXED then
 assert(viewH>=120,"departure view too small")
 assert(rectHeight(close.Size,passageH)>=44,"departure close too small")
 assert(rescue.tiles[1].Size.Y.Offset>=44 and rescue.next.Size.Y.Offset>=44,"rescue touch targets too small")
 assert(guide.start.Size.Y.Offset>=44 and harbor.chips.practice.Size.Y.Offset>=44 and harbor.routeButton.Size.Y.Offset>=44,"harbor touch targets too small")
else
 assert(viewH<100 and rectHeight(close.Size,passageH)<44 and rescue.tiles[1].Size.Y.Offset<44,"baseline no longer matches known defects")
end
gui:Destroy()
return "DT_MOBILE_ENGINE_COMPLETE",results
