-- Original licensed-to-this-experience audio only. Each layer is
-- {asset, offsetSeconds, gain, pitch}; the bounded mixer plays these as one cue.
local A={}
A.maxVoices=6
A.music={lobby=.080,arena=.115,duck=.036,fade=.26}
A.cues={
    vote={priority=1,gap=.16,layers={{"choose",0,.15,1.14},{"tick",.085,.065,1.28}}},
    ready={priority=2,gap=.30,layers={{"intro",0,.26,1},{"choose",.15,.09,.80}}},
    question={priority=2,gap=.30,layers={{"choose",0,.17,.92},{"tick",.09,.095,1.12}}},
    tick3={priority=1,gap=.55,layers={{"tick",0,.18,.88}}},
    tick2={priority=1,gap=.55,layers={{"tick",0,.20,1.02}}},
    tick1={priority=2,gap=.55,layers={{"tick",0,.25,1.20}}},
    lock={priority=3,gap=.30,layers={{"choose",0,.16,.65},{"tick",.08,.19,.78}}},
    correct={priority=3,gap=.35,duck=1.0,layers={{"correct",0,.39,1},{"choose",.18,.12,1.50}}},
    streak={priority=4,gap=.35,duck=1.4,layers={{"correct",0,.38,1.12},{"crowd",.16,.18,1.10},{"choose",.36,.10,1.55}}},
    wrong={priority=3,gap=.35,duck=.65,layers={{"wrong",0,.30,.94}}},
    skipped={priority=3,gap=.35,layers={{"wrong",0,.22,.77}}},
    eliminated={priority=4,gap=.35,duck=1.1,layers={{"wrong",0,.32,.76},{"tick",.22,.11,.65}}},
    teamSwing={priority=4,gap=.4,duck=1.25,layers={{"intro",0,.29,1.10},{"crowd",.22,.15,1.16}}},
    victory={priority=5,gap=.7,duck=2.2,layers={{"victory",0,.41,1},{"crowd",.46,.22,1},{"correct",.76,.10,1.12}}},
    finish={priority=4,gap=.7,duck=1.1,layers={{"intro",0,.22,.86},{"crowd",.28,.14,1.04}}},
    crowd={priority=1,gap=1,layers={{"crowd",0,.18,1}}},
    notice={priority=1,gap=.35,layers={{"choose",0,.10,1.25}}},
}
function A.buzzer(style)
    local pitch=style=="practiceBuzzer" and 1.32 or style=="teamBuzzer" and .78 or 1
    local layers={{"choose",0,.19,pitch}}
    if style=="teamBuzzer" then table.insert(layers,{"tick",.13,.08,.83}) end
    return {priority=1,gap=.18,layers=layers}
end
function A.reveal(selection,correct,streak,eliminated,swing)
    if eliminated then return "eliminated" end
    if selection==0 then return "skipped" end
    if selection==correct then return (streak or 0)>=3 and "streak" or "correct" end
    if swing then return "teamSwing" end
    return "wrong"
end
function A.timer(second)
    return second==1 and "tick1" or second==2 and "tick2" or second==3 and "tick3" or nil
end
return A
