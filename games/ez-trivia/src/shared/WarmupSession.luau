-- A single session token owns the current question/reveal. No stale callback can
-- advance a canceled session, write a reward, or close its successor.
local W={}
function W.new(token,questions,game,handoff)
    return {token=token,questions=questions,index=0,correct=0,game=game,handoff=game=="warmup" and handoff==true,phase="ready"}
end
function W.blocksArena(s) return s~=nil and not s.handoff end
function W.advance(s,current,admitted,now)
    if not s or current~=s or not admitted or (s.phase~="ready" and s.phase~="reveal") then return nil end
    s.index+=1
    if s.index>#s.questions then s.phase="complete";return "complete" end
    s.phase="question"
    local duration=s.game=="lightning" and 9 or 18
    s.deadline=now+duration
    return "question",duration
end
function W.answer(s,current,admitted,token,index,answer,timeout,now)
    if not s or current~=s or not admitted or s.phase~="question" or s.token~=token or s.index~=index then return false end
    if timeout then
        if now<s.deadline then return false end
        answer=nil
    elseif now>=s.deadline or type(answer)~="number" or answer%1~=0 or answer<1 or answer>4 then return false end
    s.phase="reveal"
    if answer==s.questions[index].correct then s.correct+=1 end
    return true
end
return W
