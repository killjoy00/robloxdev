local T=require("../src/shared/Typography")
-- Deterministic glyph-measure stand-ins exercise sizing without Roblox services.
local function single(s,w) return s*8,s+2 end
assert(T.choose(18,12,180,30,single)==18)
assert(T.choose(18,12,110,30,single)==13)
assert(T.choose(18,12,10,30,single)==12) -- readable floor, never vanishing text
assert(T.choose(18,12,0,0,single)==18) -- before layout
assert(T.choose(16.9,12,200,30,single)==16)
assert(T.choose(16,20,200,30,single)==16)
assert(T.choose(120,14,900,150,single)==100)
local function wrapped(s,w)
    local rows=math.ceil((32*s*.5)/w)
    return math.min(32*s*.5,w),rows*(s+2)
end
assert(T.choose(18,12,160,30,wrapped)==13)
assert(T.choose(18,12,320,30,wrapped)==18)
assert(T.choose(16,12,160,36,wrapped)==16)
print("Typography: integer glyph fitting, narrow layouts, wrap height, readable floors and initialization passed")
return true
