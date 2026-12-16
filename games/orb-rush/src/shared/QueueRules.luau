-- Queue intent is independent of tutorial progress and persistent career.
-- Auto-join: everyone starts queued and stays queued round after round until
-- they sit out. Sitting out also stops the repeat; Play turns it back on.
local Q={}
function Q.fresh(st) st.queued=true; st.autoJoin=true end
function Q.join(st,yes)
    st.queued=yes==true
    st.autoJoin=yes==true
end
function Q.setAuto(st,yes,participating)
    st.autoJoin=yes==true
    if not yes and participating then st.queued=false end
end
function Q.nextRound(st) st.queued=st.autoJoin==true end
-- A round that ends with nothing banked and the player still standing at their
-- spawn sits them out, so idle players don't hold seats round after round
-- (orbs can drift into a still player, so pickups alone don't prove activity).
-- travel: studs between the round spawn and where they finished. Play brings them back.
Q.IdleRadius=8
function Q.idle(st,score,travel)
    if score and (score.bank or 0)==0 and type(travel)=="number" and travel<Q.IdleRadius then
        st.queued=false; st.autoJoin=false
        return true
    end
    return false
end
-- Who starts the next round: queued players not browsing the locker or shop.
-- A browsing player stays queued and joins the round after they close it.
function Q.ready(st) return st.queued==true and st.browsing~=true end
return Q
