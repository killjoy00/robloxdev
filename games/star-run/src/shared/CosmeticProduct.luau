-- Verified Roblox game passes for universe 10780526228. They only sell looks.
-- Ownership is checked by Roblox MarketplaceService on the server. `price` is only
-- shown in Studio practice; live screens ask Roblox for the player's real price.
-- A passId of 0 means the pass doesn't exist yet, so it can't be offered.
local P={}
P.Order={"collection","cosmic","supporter"}
P.Packs={
    collection={passId=2108293053,name="Starport Paint Collection",short="Starport",price=99,summary="5 paints, 2 flight suits, a visor, 2 decals and more."},
    cosmic={passId=2129289729,name="Cosmic Paint Collection",short="Cosmic",price=99,summary="5 paints, a flight suit, a visor, a decal and more."},
    supporter={passId=2132131777,name="Supporter Pack",short="Supporter",price=249,includesAll=true,summary="Supernova paint, trail and insignia, the Supporter title, and everything in the Starport and Cosmic packs."},
}
-- `owned` is the server's verified list, or true when every pack is unlocked.
function P.owns(owned,pack)
    if owned==true then return P.Packs[pack]~=nil end
    if type(owned)~="table" or not P.Packs[pack] then return false end
    if owned[pack]==true then return true end
    for id,spec in pairs(P.Packs) do if spec.includesAll and owned[id]==true then return true end end
    return false
end
function P.fromPass(passId)
    if type(passId)~="number" or passId<=0 then return nil end
    for id,spec in pairs(P.Packs) do if spec.passId==passId then return id end end
    return nil
end
return P
