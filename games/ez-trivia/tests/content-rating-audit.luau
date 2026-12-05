-- A conservative review inventory, NOT an automated maturity-rating determination.
local groups={
    require("../src/server/Questions/Animals"),
    require("../src/server/Questions/ArtArchitecture"),
    require("../src/server/Questions/Basketball"),
    require("../src/server/Questions/BooksLiterature"),
    require("../src/server/Questions/FoodDrink"),
    require("../src/server/Questions/Football"),
    require("../src/server/Questions/Geography"),
    require("../src/server/Questions/History"),
    require("../src/server/Questions/InventionsTechnology"),
    require("../src/server/Questions/Movies"),
    require("../src/server/Questions/Music"),
    require("../src/server/Questions/MythologyLegends"),
    require("../src/server/Questions/Science"),
    require("../src/server/Questions/Soccer"),
    require("../src/server/Questions/TV"),
    require("../src/server/Questions/VideoGames"),
    require("../src/server/Questions/WordplayLanguage"),
    require("../src/server/Questions/WorldFlags"),
    require("../src/server/Questions/Roblox"),
    require("../src/server/Questions/GamingCulture"),
    require("../src/server/Questions/InternetCulture"),
}
for _,g in ipairs(require("../src/server/VisualPuzzles").groups) do table.insert(groups,g) end
local topics={
    violence={"murder","kill","assassin","weapon","battle","war","combat","shoot","gun","execution","blood","horror","death","dead","suicide","torture"},
    substances={"alcohol","beer","wine","whiskey","vodka","tequila","cocaine","heroin","drug","smok","tobacco","cannabis","marijuana","cigar"},
    mature={"sex","naked","nudity","prostitu","porn","rape","adult","erotic","explicit","swear"},
    gambling={"casino","gambl","poker","lottery","roulette","slot machine","betting"},
    fear={"horror","terror","scary","nightmare","ghost","zombie","demon","haunted"},
}
local count,flagged=0,0
local counts={}
for _,g in ipairs(groups) do
    for _,q in ipairs(g.questions) do
        count+=1
        local all=string.lower(q[3].." "..table.concat(q[4]," ").." "..q[6])
        local found={}
        for topic,words in pairs(topics) do
            for _,word in ipairs(words) do
                if string.find(all,word,1,true) then table.insert(found,topic);counts[topic]=(counts[topic] or 0)+1;break end
            end
        end
        if #found>0 then flagged+=1;table.sort(found);print("REVIEW",g.name,q[1],table.concat(found,","),q[3]) end
    end
end
assert(count==5193)
for k,v in pairs(counts) do print("EZ_RATINGS_TOPIC",k,v) end
print("EZ_RATINGS_INVENTORY",count,flagged,"lexical review leads only; human review required")
