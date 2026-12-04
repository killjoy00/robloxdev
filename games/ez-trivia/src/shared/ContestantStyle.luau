local Style={}
-- Broadcast varsity palettes deliberately differ from the four answer-pad colors.
Style.Palettes={
    {name="Midnight",base={26,32,54},accent={187,165,255}},
    {name="Lagoon",base={16,49,58},accent={112,244,219}},
    {name="Sunbeam",base={64,44,25},accent={255,219,125}},
    {name="Cherry",base={69,29,53},accent={255,157,185}},
    {name="Glacier",base={31,48,77},accent={166,221,255}},
    {name="Orchid",base={49,32,75},accent={228,177,255}},
}
local outfits={vipGold={name="VIP Gold",base={57,33,20},accent={255,216,112}},vipMidnight={name="VIP Midnight",base={25,19,53},accent={220,171,255}},sunrise={name="Sunrise",base={130,62,49},accent={255,207,103}},seasonJacket={name="Season",base={43,76,120},accent={132,245,214}},astral={name="Astral",base={29,25,75},accent={106,229,255}},reef={name="Reef",base={18,72,63},accent={255,164,111}},velvet={name="Velvet",base={92,24,56},accent={255,216,145}},starlight={name="Starlight",base={30,33,52},accent={233,244,255}},neon={name="Neon League",base={15,32,48},accent={58,255,202}},royal={name="Royal League",base={43,28,83},accent={237,179,255}},gold={name="Golden Legend",base={73,51,21},accent={255,220,109}}}
function Style.palette(id,outfit)
    return outfits[outfit] or Style.Palettes[math.abs(id)%#Style.Palettes+1]
end
function Style.badge(kind,score,earned)
    if kind=="champion" then return "SHOWDOWN CHAMPION","gold" end
    if kind=="tieCorrect" then return "TIEBREAKER CORRECT","green" end
    if kind=="correct" then
        return "+"..tostring(earned or 0).." PTS  /  "..tostring(score and score.streak or 0).." STREAK","green"
    end
    if kind=="miss" then return "NEXT QUESTION","muted" end
    if score and score.streak>=3 then return tostring(score.streak).." ANSWER STREAK","accent" end
    return "CONTESTANT","accent"
end
return Style
