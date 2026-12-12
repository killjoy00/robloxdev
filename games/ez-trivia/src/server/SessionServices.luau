-- All Studio play sessions use volatile storage, even for a cloud-backed edit.
-- Live servers retain the original DataStoreService and service behavior.
local Run=game:GetService("RunService")
local S={studio=Run:IsStudio()}
if S.studio then
    S.stores=require(game:GetService("ReplicatedStorage").Shared.LocalStore).new()
else
    S.stores=game:GetService("DataStoreService")
end
return S
