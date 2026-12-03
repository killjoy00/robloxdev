local S={}
S.Events={
    {name="Classic Showdown",theme="studio"},
    {name="Movie & TV Night",theme="island",categories={"Movies","TV","Music","Books & Literature"}},
    {name="Sports Spotlight",theme="castle",categories={"Basketball","Football","Soccer"}},
    {name="Gaming Night",theme="space",categories={"Video Games","Inventions & Technology"}},
    {name="Science Lab",theme="space",categories={"Science","Inventions & Technology","Animals"}},
    {name="Around the World",theme="island",categories={"World Flags","Geography","History","Food & Drink"}},
    {name="Legends & Lore",theme="castle",categories={"Mythology & Legends","History","Art & Architecture"}},
}
S.Bots={
    {id=-1,name="Bolt",skill={easy=.85,medium=.63,hard=.37},color={85,166,255}},
    {id=-2,name="Pip",skill={easy=.72,medium=.50,hard=.30},color={255,170,88}},
    {id=-3,name="Nova",skill={easy=.90,medium=.69,hard=.44},color={169,125,255}},
}
function S.event(matchNumber)
    return S.Events[(math.max(1,matchNumber)-1)%#S.Events+1]
end
function S.botChoice(bot,tier,correct,rng)
    if rng:NextNumber() < (bot.skill[tier] or .5) then return correct end
    local n=rng:NextInteger(1,3)
    return n>=correct and n+1 or n
end
function S.validPrediction(phase,competing,now,deadline,index,expected,answer)
    return phase=="question" and not competing and now<deadline and index==expected and type(answer)=="number" and answer%1==0 and answer>=1 and answer<=4
end
return S
