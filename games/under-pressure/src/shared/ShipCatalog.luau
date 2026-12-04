local S={}
S.order={"classic","coral","gold","aurora","cup","patron"}
S.catalog={classic={label="Harbor Classic",color={76,171,158},trim={247,226,171}},coral={label="Coral Flyer",color={223,109,111},trim={255,215,167},stat="matches",goal=3},gold={label="Golden Nautilus",color={224,174,72},trim={255,239,184},stat="wins",goal=5},aurora={label="Aurora Explorer",color={91,119,188},trim={150,231,213},weekly=true},cup={label="Cup Challenger",color={120,181,225},trim={248,205,112},event=true},patron={label="Pearlescent Patron",color={218,158,205},trim={160,232,217},patron=true}}
function S.allowed(k,stats,p,patron)local r=S.catalog[k];if not r then return false end;if r.patron then return patron==true end;if r.event then return p and (p.eventCount or 0)>=3 end;if r.weekly then return p and p.weeklyReward==true end;return not r.stat or (stats[r.stat] or 0)>=r.goal end
function S.describe(k)local r=S.catalog[k] or S.catalog.classic;return r.patron and "Optional Harbor Patron pass" or r.event and "Complete three Weekend Dive Cup expeditions" or r.weekly and "Complete all three weekly challenges" or r.stat and (r.goal.." "..r.stat) or "Available from the start" end
return S
