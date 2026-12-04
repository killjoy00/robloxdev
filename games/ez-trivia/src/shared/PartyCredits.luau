-- A purchased celebration is a durable credit, not a momentary effect.
-- Never discard purchase IDs: duplicate ProcessReceipt calls remain idempotent.
local C={}
function C.profile(old)
    old=type(old)=="table" and old or {}
    old.balance=math.max(0,math.floor(tonumber(old.balance) or 0))
    old.purchases=type(old.purchases)=="table" and old.purchases or {}
    old.redeemed=type(old.redeemed)=="table" and old.redeemed or {}
    return old
end
function C.grant(old,id)
    old=C.profile(old)
    if type(id)~="string" or id=="" then return old,false end
    if old.purchases[id] then return old,true end
    old.purchases[id]=true;old.balance+=1;return old,true
end
function C.redeem(old,id)
    old=C.profile(old)
    if type(id)~="string" or id=="" then return old,false end
    if old.redeemed[id] then return old,true end
    if old.balance<=0 then return old,false end
    old.balance-=1;old.redeemed[id]=true;return old,true
end
return C
