-- Public destination-specific cabin art. Cosmetics only.
local T={}
T.themes={
 {name="Kelp Club",wall={44,138,140},seat={29,123,137},trim={151,221,201},accent={232,195,106},motif="kelp"},
 {name="Coral Lounge",wall={197,95,112},seat={128,69,109},trim={255,195,165},accent={255,219,130},motif="coral"},
 {name="Snack Bar",wall={56,137,157},seat={184,79,80},trim={250,217,166},accent={253,190,92},motif="diner"},
 {name="Jelly Lantern",wall={112,92,164},seat={74,68,142},trim={216,187,246},accent={245,174,211},motif="jelly"},
 {name="Crystal Cabin",wall={43,92,138},seat={38,88,130},trim={127,219,222},accent={179,207,240},motif="crystal"},
 {name="Whale Watch",wall={35,110,151},seat={30,80,122},trim={164,221,239},accent={246,202,115},motif="whale"},
}
function T.at(round)return T.themes[math.clamp(math.floor(tonumber(round) or 1),1,#T.themes)]end
return T
