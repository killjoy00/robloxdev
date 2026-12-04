local R=require("../src/shared/Rules")
local s=R.new(100,function()return .99 end)
for i=1,100 do assert(R.add(s,tostring(i),"Diver "..i,false))end
assert(R.start(s,"1",0))
assert(R.choose(s,"1",s.match,s.round,s.turn,"stay",1,1))
assert(R.choose(s,"2",s.match,s.round,s.turn,"escape",1,1))
local public=R.snapshot(s,nil)
assert(#public.players==100 and public.ownChoice==nil and public.choices==nil and public.fragility==nil)
for _,p in ipairs(public.players)do assert(p.choice==nil and p.ownChoice==nil and p.fragility==nil)end
assert(R.snapshot(s,"1").ownChoice.choice=="stay" and R.snapshot(s,"2").ownChoice.choice=="escape")
for i=1,100 do assert(R.react(s,tostring(i),"wave",2))end
assert(#s.messages==24 and s.messages[#s.messages].id==100)
assert(R.snapshot(s,nil).ownChoice==nil)
print("100-diver public snapshot privacy and bounded reaction history passed")

local Routing=require("../src/shared/Routing")
local id="f062b018-436f-4fae-8445-0432518c82f3";local place=111700655370661;local now=1000
assert(Routing.reservedId(id)==id and not Routing.reservedId("access-code") and not Routing.reservedId(id.."x"))
local ticket={privateId=id,place=place,expires=now+1800,mode="practice",ids={"17"}}
assert(Routing.expeditionTicket(ticket,id,place,now)==ticket)
assert(not Routing.expeditionTicket(ticket,"f062b018-436f-4fae-8445-0432518c82f4",place,now))
assert(not Routing.expeditionTicket(ticket,id,place+1,now))
assert(not Routing.expeditionTicket(ticket,id,place,now+1800))
ticket.ids={"17","18"};assert(not Routing.expeditionTicket(ticket,id,place,now));ticket.mode="public";assert(not Routing.expeditionTicket(ticket,id,place,now));ticket.ids={"17","18","19"};assert(Routing.expeditionTicket(ticket,id,place,now));ticket.ids={"17","18","17"};assert(not Routing.expeditionTicket(ticket,id,place,now))
assert(Routing.partyEntry({privateId=id,place=place,expires=now+7200},place,now));assert(not Routing.partyEntry({privateId="access",place=place,expires=now+7200},place,now))
assert(Routing.retryDelay(1,"TransferError")==1.5 and Routing.retryDelay(2,"Flooded")==5 and not Routing.retryDelay(3,"Failure") and not Routing.retryDelay(1,"Unauthorized"))
print("Modern reserved-server ID, ticket roster and bounded transfer retries passed")
