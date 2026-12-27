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
-- A player whose device is still loading (or showing a pre-roll ad) waits too.
function Q.ready(st) return st.queued==true and st.browsing~=true and st.present~=false end
-- Who gets the match loop going: queued, on screen, and with their career read
-- settled (loaded, or failed), so the first-round decision has its facts.
function Q.waiting(st) return st.queued==true and st.present~=false and st.loaded==true end
-- Has this player finished a round, here or before? A failed career read counts
-- as yes: only a player known to be new skips the ballot.
function Q.played(st)
    return st.finishedMatch==true or st.loadError==true or (st.committed~=nil and (st.committed.rounds or 0)>0)
end
-- Fast first round: true when everyone queued is known to be new and at least
-- one of them can start now. Anyone queued who has finished a round, or whose
-- career is still loading, keeps the normal breather and ballot.
function Q.firstRound(states)
    local starter=false
    for _,st in pairs(states) do
        if st.queued then
            if not st.loaded or Q.played(st) then return false end
            if Q.ready(st) then starter=true end
        end
    end
    return starter
end
return Q
