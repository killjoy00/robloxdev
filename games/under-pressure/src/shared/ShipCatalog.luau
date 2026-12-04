local S={}
S.order={"classic","coral","gold","aurora"}
S.catalog={classic={label="Harbor Classic",color={76,171,158},trim={247,226,171}},coral={label="Coral Flyer",color={223,109,111},trim={255,215,167},stat="matches",goal=3},gold={label="Golden Nautilus",color={224,174,72},trim={255,239,184},stat="wins",goal=5},aurora={label="Aurora Explorer",color={91,119,188},trim={150,231,213},weekly=true}}
function S.allowed(k,stats,p)local r=S.catalog[k];if not r then return false end;if r.weekly then return p and p.weeklyReward==true end;return not r.stat or (stats[r.stat] or 0)>=r.goal end
function S.describe(k)local r=S.catalog[k] or S.catalog.classic;return r.weekly and "Complete all three weekly challenges" or r.stat and (r.goal.." "..r.stat) or "Available from the start" end
return S
