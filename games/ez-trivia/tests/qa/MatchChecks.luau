-- Run the actual shared rule modules through complete match scenarios.
-- Not a substitute for live server/client interaction, physics, or persistence.
return function(R,Modes,Team,Season,Shop,Credits,Room,Audio,Assets,catalog,rngFactory)
    local counts={classic=0,team=0,survival=0,rapid=0}
    local rng=rngFactory(6307)
    for _,mode in ipairs({"classic","team","survival","rapid"}) do
        for _,event in ipairs(Season.Events) do
            for trial=1,3 do
                local ids={101,102,103,104};local scores={};local eligible={}
                for _,id in ipairs(ids) do scores[id]=R.newScore();eligible[id]=true end
                local teams,slots=Team.assign(ids,rng)
                local lives=Modes.initLives(ids)
                local questions=mode=="rapid" and Modes.rapidQuestions(catalog,rng,event) or R.match(catalog,rng,event)
                assert(questions and #questions==Modes.rounds(mode))
                local seen={};local played=0;local cohort=ids
                local expected={};local streak={};local attempts={}
                for _,id in ipairs(ids) do expected[id]=0;streak[id]=0;attempts[id]=0 end
                for i,q in ipairs(questions) do
                    if mode=="survival" then
                        cohort=Modes.survivors(ids,lives)
                        if #cohort<2 and i>1 then break end
                    end
                    played=i
                    assert(not seen[q.id] and #q.answers==4 and q.correct>=1 and q.correct<=4)
                    seen[q.id]=true
                    local pub=R.public(q,false)
                    assert(pub.correct==nil and pub.explanation==nil and pub.visualKey==nil)
                    assert(R.public(q,true).correct==q.correct)
                    for _,id in ipairs(cohort) do
                        -- Guaranteed winner plus deliberately incorrect/skipped contestants.
                        local choice=id==101 and q.correct or id==102 and (i%2==0 and q.correct or q.correct%4+1) or id==103 and q.correct%4+1 or nil
                        attempts[id]+=1
                        local earned=0
                        if choice==q.correct then
                            streak[id]+=1
                            earned=(100+math.min(streak[id]-1,4)*25)*R.roundSpec(i).multiplier
                            expected[id]+=earned
                        else streak[id]=0 end
                        assert(R.grade(scores[id],choice,q.correct,i)==earned)
                        assert(scores[id].points==expected[id] and scores[id].attempts==attempts[id] and scores[id].streak==streak[id])
                        if mode=="survival" then Modes.lose(lives,id,choice,q.correct) end
                    end
                end
                local winners
                if mode=="team" then
                    local summary=Team.summary(teams,slots,scores,eligible)
                    local side,result=Team.result(summary)
                    assert(result=="win" or result=="draw")
                    winners=Team.winners(teams,eligible,scores,side)
                    if side~=0 then for _,id in ipairs(winners) do assert(teams[id]==side) end end
                    local departed=table.clone(eligible)
                    for id,team in pairs(teams) do if team==1 then departed[id]=nil end end
                    local _,status=Team.result(Team.summary(teams,slots,scores,departed))
                    assert(status=="incomplete")
                elseif mode=="survival" then
                    local survivors=Modes.survivors(ids,lives)
                    winners=Modes.survivalWinners(#survivors>0 and survivors or cohort,lives,scores,#ids)
                    assert(lives[101]==3 and lives[103]==0 and lives[104]==0)
                    assert(#winners==1 and winners[1]==101 and played>=3 and played<=10)
                elseif mode=="rapid" then winners=Modes.rapidWinners(scores);assert(played==5 and #winners==1 and winners[1]==101)
                else winners=R.winners(scores);assert(played==10 and #winners==1 and winners[1]==101) end
                for _,id in ipairs(ids) do assert(Modes.finish(mode,scores[id],lives,id,played)) end
                counts[mode]+=1
            end
        end
    end
    -- Separate practice/private access and idempotent purchases/badge eligibility.
    local cfg={members={["101"]=true}}
    assert(Room.member(cfg,101) and not Room.member(cfg,102) and not Room.member(nil,101))
    assert(Room.settings(1,"normal",true,#Season.Events) and not Room.settings(999,"normal",true,#Season.Events))
    assert(Modes.choose({"rapid","team","classic"},{[101]="rapid"},1,true)=="classic")
    local credit=Credits.grant(nil,"qa-receipt");credit=Credits.grant(credit,"qa-receipt")
    assert(credit.balance==1)
    credit=Credits.redeem(credit,"qa-use");credit=Credits.redeem(credit,"qa-use")
    assert(credit.balance==0)
    for _,v in pairs(Shop.badgeEligible({})) do assert(not v) end
    for _,v in pairs(Shop.badgeEligible({games=1,trophies={perfect=true},club={teamWins=1,stars={studio=true,spotlight=true,podium=true,seats=true,host=true},unlocks={arcadeHalo=true,flagMedal=true}}})) do assert(v) end
    local audioCount=0
    for name,recipe in pairs(Audio.cues) do
        assert(recipe.priority>=0 and recipe.priority<=5 and recipe.gap>=.1 and #recipe.layers<=Audio.maxVoices)
        local gain=0
        for _,layer in ipairs(recipe.layers) do
            assert(Assets[layer[1]] and layer[1]~="theme" and layer[1]~="lounge")
            assert(layer[2]>=0 and layer[2]<=1 and layer[3]>0 and layer[3]<=.5 and layer[4]>=.6 and layer[4]<=1.6)
            gain+=layer[3]
        end
        assert(gain<=.8,"cue too loud: "..name)
        audioCount+=1
    end
    assert(Audio.music.duck<Audio.music.lobby and Audio.music.duck<Audio.music.arena and Audio.maxVoices<=6)
    assert(Audio.timer(1)=="tick1" and Audio.timer(2)=="tick2" and Audio.timer(3)=="tick3" and not Audio.timer(4))
    assert(Audio.reveal(4,4,3,false,false)=="streak" and Audio.reveal(4,4,1,false,false)=="correct")
    assert(Audio.reveal(0,4,0,false,false)=="skipped" and Audio.reveal(2,4,0,true,false)=="eliminated")
    assert(Audio.reveal(2,4,0,false,true)=="teamSwing" and Audio.reveal(2,4,0,false,false)=="wrong")
    return counts,audioCount
end
