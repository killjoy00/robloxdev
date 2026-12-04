-- Roblox-native analytics only. No names, user-entered text, choices or risk.
local A=game:GetService("AnalyticsService");local Run=game:GetService("RunService")
local Players=game:GetService("Players");local T={};local visits={}
local names={"Harbor entered","Boarded submarine","Expedition joined","First accepted choice","Six dives completed"}
local function invoke(fn)if not Run:IsStudio()then task.spawn(function()pcall(fn)end)end end
function T.event(p,name,value,mode)
 if not p or p.Parent~=Players then return end
 local fields=mode and {[Enum.AnalyticsCustomFieldKeys.CustomField01.Name]=mode} or {}
 invoke(function()A:LogCustomEvent(p,name,value or 1,fields)end)
end
function T.step(p,n)
 if not p or p.Parent~=Players then return end;local v=visits[p.UserId] or {};visits[p.UserId]=v;if v[n] then return end;v[n]=true
 invoke(function()A:LogOnboardingFunnelStepEvent(p,n,names[n])end)
end
function T.departed(p,phase,mode)
 if phase=="dive" or phase=="break" then
  -- PlayerRemoving can run immediately before removal, so attempt synchronously.
  if not Run:IsStudio()then pcall(function()A:LogCustomEvent(p,"ExpeditionAbandoned",1,{[Enum.AnalyticsCustomFieldKeys.CustomField01.Name]=mode or "unknown"})end)end
 end
 visits[p.UserId]=nil
end
return T
