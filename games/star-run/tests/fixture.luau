-- Regression fixture for the pre-fleet combat tests. It deliberately restores
-- the original test chassis and two starting abilities; campaign tests exercise
-- the actual seven ship loadouts through Run.new without modification.
local Run=require("../src/shared/Run")
return function(seed,hangar)
    hangar=hangar or {}
    local s=Run.new(seed,hangar,"vanguard")
    s.hull=100+12*(hangar.hull or 0); s.maxHull=s.hull
    s.shield=44+8*(hangar.shield or 0); s.maxShield=s.shield
    s.slots={"aegis","nova"}; s.abilityRanks={aegis=1,nova=1}; s.cooldowns={aegis=0,nova=0}
    s.weaponRanks={pulse=1}
    -- Preserve the earlier fixture\'s flat damage scaling, not the production meta formula.
    s.damage=12+2*(hangar.damage or 0); s.hangarDamage=hangar.damage or 0; s.meta.damage=0
    return s
end
