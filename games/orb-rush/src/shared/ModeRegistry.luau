-- Unknown historical IDs retain classic rules but do not qualify for solo boards.
local Base=if script then require(script.Parent.ModeBase) else require("./ModeBase")
local Solo=if script then require(script.Parent.ModeSolo) else require("./ModeSolo")
local Teams=if script then require(script.Parent.ModeTeams) else require("./ModeTeams")
local Vault=if script then require(script.Parent.ModeVault) else require("./ModeVault")
local Haul=if script then require(script.Parent.ModeHaul) else require("./ModeHaul")
local Coop=if script then require(script.Parent.ModeCoop) else require("./ModeCoop")
local Power=if script then require(script.Parent.ModePower) else require("./ModePower")
local Registry={}
Registry.order={"solo","teams","vault","haul","coop","power"}
local modules={solo=Solo,teams=Teams,vault=Vault,haul=Haul,coop=Coop,power=Power}
local fallback=Base.new({})
function Registry.get(id) return modules[id] or fallback end
return Registry
