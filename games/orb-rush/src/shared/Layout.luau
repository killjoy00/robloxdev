-- Coordinates in actual usable ScreenGui pixels, not physical display pixels.
-- Pure module so CI can verify small/large, portrait/landscape layout.
local Layout={}
local function rect(x,y,w,h) return {x=math.floor(x),y=math.floor(y),w=math.floor(w),h=math.floor(h)} end
-- bar: optional free strip of Roblox's top bar ({x,y,w,h} in screen pixels,
-- from GuiService.TopbarInset). The match header is one row on every screen:
-- slim (44) on landscape phones, moved into that strip when it fits there, and
-- a roomier 64 on desktop and tablets.
Layout.SlimHeight=44
Layout.HeaderHeight=64
function Layout.plan(w,h,touch,bar)
    w=math.max(280,w); h=math.max(230,h)
    local short=h<390
    local compact=w<760 or h<570 or touch
    local slim=short
    local inBar=slim and bar~=nil and bar.w>=300 and bar.h>=Layout.SlimHeight
    local topW=inBar and math.min(bar.w-8,440) or math.min(w-16,slim and 440 or 500)
    local topH=slim and Layout.SlimHeight or Layout.HeaderHeight
    local y=inBar and 8 or topH+10
    local panelY=y+48
    local guideY=h-48
    local voteW=math.min(w-16,500)
    local resultW=math.min(w-16,460)
    local expandedResult=h>=500
    local resultH=short and 132 or (expandedResult and 256 or 194)
    local careerW=math.min(w-16,440)
    local careerH=math.min(500,math.max(86,h-panelY-4))
    local narrow=w<310
    local utilityW=narrow and 72 or 82
    local queueW=narrow and 94 or 104
    local dashW=compact and 76 or 88
    local dashH=compact and 56 or 60
    local dashY=touch and math.max(y+48,h-(short and 110 or 165)-dashH) or h-dashH-14
    local tiny=w<310 and h<300
    local guideW=math.min(compact and 182 or 236,w-16,tiny and w-dashW-28 or math.huge)
    local guideX=tiny and 8 or (w-guideW)/2
    if guideY<dashY+dashH and dashY<guideY+44 and guideX+guideW>w-12-dashW then
        guideX=8; guideW=math.min(guideW,w-dashW-28)
    end
    local leadW=math.min(198,tiny and w-dashW-28 or math.huge)
    local leadY=short and 54 or panelY
    local leadH=math.min(157,h-leadY-(short and 8 or (compact and 48 or 4)))
    local toastY=y+46
    local toastW=math.min(w-16,340)
    local toastX=(w-toastW)/2
    if toastY<dashY+dashH and dashY<toastY+28 and toastX+toastW>w-12-dashW then
        toastW=math.min(toastW,w-dashW-28); toastX=8
    end
    -- Results invite: below the results card at touch height; on screens too
    -- short for that, it sits inside the card's top-right corner.
    local resultY=math.min(y+6,h-resultH-4)
    local inviteW=math.min(resultW,220)
    local inviteBelow=resultY+resultH+6+44<=h-4
    local resultInvite=inviteBelow and rect((w-inviteW)/2,resultY+resultH+6,inviteW,44)
        or rect((w-resultW)/2+resultW-112,resultY+6,104,44)
    local expandedVote=h>=440
    local lobbyDetail=h>=550
    local voteH=expandedVote and (lobbyDetail and 218 or 178) or 112
    local voteY=math.min(short and y+46 or panelY,h-voteH-4)
    local voteOverlay=voteY<y+44
    if voteOverlay then voteY=54 end
    return {
        compact=compact,short=short,slim=slim,topInBar=inBar,minimapY=y+52,tiny=tiny,w=w,h=h,touch=touch,resultInviteInside=not inviteBelow,expandedVote=expandedVote,expandedResult=expandedResult,lobbyDetail=lobbyDetail,voteOverlay=voteOverlay,guideInLobby=voteY+voteH<=guideY-4,
        -- In the bar, top is in screen pixels (its own ScreenGui); otherwise HUD pixels.
        top=inBar and rect(bar.x+(bar.w-topW)/2,bar.y+(bar.h-topH)/2,topW,topH) or rect((w-topW)/2,6,topW,topH),
        mute=rect(8,y,utilityW,44),
        careerButton=rect(12+utilityW,y,utilityW,44),
        queueButton=rect(w-8-queueW,y,queueW,44),
        scoreButton=rect(w-84,y,76,44),
        lead=rect(compact and 8 or w-8-leadW,leadY,leadW,leadH),
        dash=rect(w-12-dashW,dashY,dashW,dashH),
        toast=rect(toastX,toastY,toastW,28),
        guide=rect(guideX,guideY,guideW,44),
        vote=rect((w-voteW)/2,voteY,voteW,voteH),
        career=rect((w-careerW)/2,panelY,careerW,careerH),
        result=rect((w-resultW)/2,resultY,resultW,resultH),
        resultInvite=resultInvite,
    }
end
function Layout.header(short)
    -- One row: captions and timer share the first line, numbers the second
    -- with the stage under the timer, then a thin meter. No hint line; the
    -- bottom guide already carries it. center: half-width of the timer column.
    if short then
        return {slim=true,height=Layout.SlimHeight,center=80,captionY=2,captionH=10,captionSize=9,timerY=1,timerH=18,timerSize=16,
            stageY=21,stageH=12,stageSize=10,numberY=12,numberH=22,numberSize=20,meterY=36,meterH=6,hintY=Layout.SlimHeight,hintH=0}
    end
    return {slim=false,height=Layout.HeaderHeight,center=100,captionY=3,captionH=12,captionSize=11,timerY=1,timerH=24,timerSize=21,
        stageY=27,stageH=15,stageSize=12,numberY=16,numberH=30,numberSize=27,meterY=50,meterH=8,hintY=Layout.HeaderHeight,hintH=0}
end
function Layout.overlap(a,b)
    return a.x<b.x+b.w and b.x<a.x+a.w and a.y<b.y+b.h and b.y<a.y+a.h
end
function Layout.fits(r,w,h)
    return r.x>=0 and r.y>=0 and r.w>=0 and r.h>=0 and r.x+r.w<=w and r.y+r.h<=h
end
return Layout
