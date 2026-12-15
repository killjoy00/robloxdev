local Base=if script then require(script.Parent.ModeBase) else require("./ModeBase")
return Base.new({name="Solo Rush",goal="Bank the most points",soloRanked=true})
