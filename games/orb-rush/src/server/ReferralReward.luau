-- "Beat my score" reward: when an invited friend who is new to Orb Rush banks
-- their first orbs, both friends get the Duo Comet trail. Looks only.
-- The inviter comes from Roblox's own join data, never from a client message.
-- Pure apart from the injected calls, so CI can test it. See docs/invite-reward.md.
local R={}
R.Entry={kind="duo"}
-- Roblox user ID of the friend who sent the invite, or nil.
function R.inviter(joinData,userId)
    local id=type(joinData)=="table" and joinData.ReferredByPlayerId or nil
    if type(id)~="number" or id~=id or id<=0 or id>=2^53 or id~=math.floor(id) or id==userId then return nil end
    return id
end
-- profile: the saved career as it was when this visit loaded.
function R.newcomer(profile)
    return profile.rounds==0 and profile.points==0 and profile.orbs==0 and profile.duo~=true
end
-- Called for each scored deposit. Returns the inviter's ID once, when this
-- player qualifies; a failed career load never qualifies.
function R.claim(st)
    local id=st.invitedBy
    if not id or not st.newcomer or not st.loaded or st.loadError then return nil end
    st.invitedBy=nil; st.newcomer=false
    return id
end
-- The inviter may be offline or on another server. This stands in for them in
-- the normal save queue, so the grant gets the same retries and shutdown wait.
function R.absent(id,emptyProfile)
    return {id=id,name="",committed=emptyProfile,pending={table.clone(R.Entry)},loaded=true,saving=false,saveError=false,loadError=false}
end
return R
