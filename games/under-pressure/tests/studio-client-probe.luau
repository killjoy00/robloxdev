-- Run only via Studio MCP execute_luau in Client mode. Read-only.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0,"Only use in LOCAL-ONLY Studio place")
local player=game:GetService("Players").LocalPlayer
assert(player,"Client mode required")
local hud=player:WaitForChild("PlayerGui"):FindFirstChild("UnderPressureHUD")
assert(hud,"HUD not loaded")
local camera=workspace.CurrentCamera
local report={viewport={camera.ViewportSize.X,camera.ViewportSize.Y},hud={hud.AbsoluteSize.X,hud.AbsoluteSize.Y},visibleButtons={},textFitWarnings={},clippedCandidates={}}
local function intersect(a,b,c,d)
 return Vector2.new(math.max(a.X,c.X),math.max(a.Y,c.Y)),Vector2.new(math.min(b.X,d.X),math.min(b.Y,d.Y))
end
local function bounds(v)
 if not hud.Enabled then return nil end
 local a=v.AbsolutePosition;local b=a+v.AbsoluteSize
 local lo,hi=intersect(a,b,hud.AbsolutePosition,hud.AbsolutePosition+hud.AbsoluteSize)
 local node=v
 while node and node~=hud do
  if node:IsA("GuiObject") then
   if not node.Visible then return nil end
   if node~=v and (node.ClipsDescendants or node:IsA("ScrollingFrame")) then
    lo,hi=intersect(lo,hi,node.AbsolutePosition,node.AbsolutePosition+node.AbsoluteSize)
   end
  end
  node=node.Parent
 end
 if hi.X<=lo.X or hi.Y<=lo.Y then return nil end
 return a,b,lo,hi
end
for _,v in ipairs(hud:GetDescendants())do
 if v:IsA("GuiButton") or v:IsA("TextLabel") or v:IsA("TextBox")then
  local a,b,lo,hi=bounds(v)
  if a then
   local item={path=v:GetFullName(),size={v.AbsoluteSize.X,v.AbsoluteSize.Y},visibleSize={hi.X-lo.X,hi.Y-lo.Y},position={a.X,a.Y}}
   if v:IsA("GuiButton") or v:IsA("TextBox")then
    item.under44=v.AbsoluteSize.X<44 or v.AbsoluteSize.Y<44
    table.insert(report.visibleButtons,item)
   end
   if v:IsA("TextLabel") or v:IsA("TextButton") or v:IsA("TextBox")then
    if not v.TextFits then table.insert(report.textFitWarnings,item)end
   end
   if hi.X-lo.X<v.AbsoluteSize.X-1 or hi.Y-lo.Y<v.AbsoluteSize.Y-1 then table.insert(report.clippedCandidates,item)end
  end
 end
end
return report
