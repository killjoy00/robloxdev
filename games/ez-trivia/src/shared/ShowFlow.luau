-- Presentation only: never grants points, XP, rewards or enrollment.
local S={}
-- Viewed from the audience on the -Z side: second on the left, third on the right.
S.PodiumSlots={{x=0,height=1.2},{x=6,height=.8},{x=-6,height=.5}}
function S.tutorial(seen,override)
    if override~=nil then return override==true end
    return seen~=true
end
-- Existing players keep their legacy completion. New completions require learning.
function S.profileTutorialSeen(old)
    return old.tutorialSeen==true or (old.tutorialLearningVersion==nil and (tonumber(old.games) or 0)>0)
end
function S.recordTutorial(old,learned)
    local seen=S.profileTutorialSeen(old)
    old.tutorialLearningVersion=1
    old.tutorialSeen=seen or learned==true
    return not seen and old.tutorialSeen
end
function S.noteLock(locks,index,selection)
    if type(index)=="number" and index>=1 and index%1==0 and type(selection)=="number" and selection>=1 and selection<=4 and selection%1==0 then locks[index]=true end
end
function S.lockCount(locks)
    local n=0
    for _,valid in pairs(locks or {}) do if valid then n+=1 end end
    return n
end
function S.learned(locks) return S.lockCount(locks)>=2 end
-- Shared broadcast timing. Results and queue actions remain available throughout.
S.Ceremony={reveal=.65,champion=1.30,release=1.8,settle=3.4}
function S.ceremonyStep(elapsed,reduced)
    if reduced or elapsed>=S.Ceremony.settle then return "settled" end
    if elapsed<S.Ceremony.reveal then return "anticipation" end
    if elapsed<S.Ceremony.champion then return "finalists" end
    return "celebration"
end
function S.guideProgress(count)
    return count>=2 and "GUIDE: TWO ANSWERS LOCKED • FINISH SHOW" or
        count==1 and "GUIDE: LOCK ONE MORE ANSWER" or "GUIDE: MOVE TO A PAD BEFORE ZERO"
end
function S.welcome(queued,auto,private)
    if private then return "QUIZZY'S GUIDE","Private practice. Read, move, and stay on your answer." end
    if queued then return "FIRST SHOW • YOU'RE QUEUED","Read, run to A–D, and stay until the clock hits zero." end
    return "FIRST SHOW • JOIN NEXT","Tap JOIN NEXT for one match. AUTO is optional."
end
function S.intro(mode,index,spec)
    if index==1 then
        if mode=="survival" then return "STEP 1 • READ THE QUESTION. You have 3 lives; misses cost one."
        elseif mode=="rapid" then return "STEP 1 • READ FAST. You'll have 9 seconds to move."
        elseif mode=="team" then return "STEP 1 • READ. Your answers contribute to your team's score."
        else return "STEP 1 • READ THE QUESTION. Then run to the matching A, B, C or D platform." end
    end
    if spec and spec.tiebreak then return "Tied leaders: one more question to decide the winner." end
    if spec and spec.multiplier>1 then return tostring(spec.multiplier).."x points! Read, choose, and stay until the timer ends." end
    return "Correct answers build a streak for bonus points. You can change platforms before time runs out."
end
function S.choice(zone,letters,index)
    if zone then return (index==1 and "STEP 3 • " or "")..letters[zone].." SELECTED • CHANGE OR STAY TO LOCK" end
    return index==1 and "STEP 2 • RUN TO A, B, C OR D" or "RUN TO AN ANSWER PLATFORM"
end
function S.reveal(selection,correct,earned,letters,mode,lives,tiebreak)
    if mode=="survival" and lives==0 then return "OUT OF LIVES • WATCH OR EXPLORE" end
    if not selection or selection==0 then return "NO PICK • STAY ON A PLATFORM UNTIL LOCK" end
    if selection==correct then
        if tiebreak then return letters[selection].." LOCKED • CORRECT" end
        return letters[selection].." LOCKED • +"..tostring(earned or 0).." PTS"
    end
    return letters[selection].." LOCKED • ANSWER: "..letters[correct]
end
function S.outcome(mode,winners,teamWinner,teamResult,id)
    local won=table.find(winners,id)~=nil
    if mode=="team" then
        if teamResult=="incomplete" then return "TEAM MATCH INCOMPLETE",false end
        if teamResult=="draw" or not teamWinner or teamWinner==0 then return "TEAM DRAW",false end
        return (teamWinner==1 and "RED TEAM WINS" or "BLUE TEAM WINS"),won
    end
    if #winners==0 then return "SHOW COMPLETE • NO WINNER",false end
    if #winners>1 then return "SHARED VICTORY",won end
    return won and "YOU ARE THE CHAMPION!" or "SHOW CHAMPION",won
end
function S.podiumLabel(row,winners,mode)
    if table.find(winners,row.id) then
        return mode=="team" and "TEAM WINNER" or #winners>1 and "CO-WINNER" or "CHAMPION"
    end
    return mode=="team" and "TOP SCORER" or "FINALIST"
end
function S.personal(row,private)
    if not row or not row.active then return "Thanks for watching the show!" end
    return string.format("%d PTS  •  %d/%d correct  •  %s",row.points or 0,row.correct or 0,row.attempts or 0,private and "Practice" or ("Best streak "..tostring(row.bestStreak or row.streak or 0)))
end
-- The ranked list places actual winners first. Every overflow winner gets a card.
function S.podiumPage(ranked,winners,page)
    local pages=math.max(1,math.ceil(#winners/3))
    page=math.clamp(page or 1,1,pages)
    local out={}
    for i=(page-1)*3+1,math.min(page*3,#ranked) do
        if pages==1 or table.find(winners,ranked[i].id) then table.insert(out,ranked[i]) end
    end
    return out,pages,page
end
-- Only transaction-local deltas, never predicted awards.
function S.progressSnapshot(old)
    return {xp=old.xp or 0,trophies=table.clone(old.trophies or {}),unlocks=table.clone(type(old.club)=="table" and old.club.unlocks or {})}
end
function S.progressDelta(before,after)
    local out={xp=math.max(0,after.xp-before.xp),trophies={},unlocks={}}
    for key,value in pairs(after.trophies) do if value and not before.trophies[key] then table.insert(out.trophies,key) end end
    for key,value in pairs(after.unlocks) do if value and not before.unlocks[key] then table.insert(out.unlocks,key) end end
    table.sort(out.trophies);table.sort(out.unlocks)
    return out
end
-- Result cards are above the arena on portrait, beside it on landscape.
-- A fixed action row keeps Play Again / Close / Sound accessible.
function S.resultLayout(w,h,moreWinners)
    local side=w>=520 and w/h>=1.18
    local width=side and math.min(390,math.floor(w*.45)) or math.min(500,w-12)
    local height=math.min(side and h-12 or math.floor(h*.49),242)
    height=math.max(184,height)
    local margin=6
    local titleH=25
    local summaryH=30
    local footerH=20
    local buttonH=44
    local cardsY=titleH+summaryH+4
    local cardsH=height-cardsY-footerH-buttonH-8
    local rects={}
    local function rect(n,x,y,rw,rh) rects[n]={x=x,y=y,w=rw,h=rh} end
    rect("title",8,2,width-16,titleH-2)
    rect("summary",8,titleH,width-16,summaryH)
    local cardW=math.floor((width-2*margin-8)/3)
    for i=1,3 do rect("card"..i,margin+(i-1)*(cardW+4),cardsY,cardW,cardsH) end
    rect("clock",8,cardsY+cardsH+2,width-16,footerH-2)
    local actions=moreWinners and {"again","close","sound","more"} or {"again","close","sound"}
    local bw=math.floor((width-2*margin-4*(#actions-1))/#actions)
    for i,key in ipairs(actions) do rect(key,margin+(i-1)*(bw+4),height-buttonH-4,bw,buttonH) end
    local region=side and {left=8,top=8,right=w-width-12,bottom=h-8} or {left=8,top=height+12,right=w-8,bottom=h-8}
    return {side=side,width=width,height=height,rects=rects,region=region}
end
-- Fit the full podium (three positions and the standing contestant models) to
-- the screen space left by results. Coordinates are relative to (0,4,33).
S.pitch=math.rad(12)
local sin,cos=math.sin(S.pitch),math.cos(S.pitch)
local function bounds(distance,xmin,xmax,ymin,ymax)
    local lx,hx,ly,hy=-math.huge,math.huge,-math.huge,math.huge
    for _,x in ipairs({-9.5,9.5}) do
        for _,y in ipairs({-4,5}) do
            for _,z in ipairs({-3.5,3.5}) do
                local depth=distance-y*sin+z*cos
                if depth<=1 then return nil end
                local u=y*cos+z*sin
                lx=math.max(lx,-x-xmax*depth);hx=math.min(hx,-x-xmin*depth)
                ly=math.max(ly,u-ymax*depth);hy=math.min(hy,u-ymin*depth)
            end
        end
    end
    if lx>hx or ly>hy then return nil end
    return (lx+hx)/2,(ly+hy)/2
end
function S.fitPodium(xmin,xmax,ymin,ymax,extra)
    assert(xmax>xmin and ymax>ymin)
    local low,high=12,50
    while bounds(high,xmin,xmax,ymin,ymax)==nil and high<10000 do high*=2 end
    assert(bounds(high,xmin,xmax,ymin,ymax)~=nil)
    for _=1,22 do
        local mid=(low+high)/2
        if bounds(mid,xmin,xmax,ymin,ymax)~=nil then high=mid else low=mid end
    end
    local d=high*(1.045+(extra or 0))
    local x,y=bounds(d,xmin,xmax,ymin,ymax)
    return d,x,y
end
function S.projectPodium(x,y,z,d,sx,sy)
    local depth=d-y*sin+z*cos
    return (-x-sx)/depth,(y*cos+z*sin-sy)/depth
end
return S
