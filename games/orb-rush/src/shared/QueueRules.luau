-- Queue intent is independent of tutorial progress and persistent career.
local Q={}
function Q.join(st,yes)
    st.queued=yes==true
    if not yes then st.autoJoin=false end
end
function Q.setAuto(st,yes,participating)
    st.autoJoin=yes==true
    if not yes and participating then st.queued=false end
end
function Q.nextRound(st) st.queued=st.autoJoin==true end
return Q
