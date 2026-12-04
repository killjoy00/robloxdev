-- Pixel geometry for the broadcast HUD, independent of Roblox UI APIs so CI can
-- check small phones, tablets, desktop, and all view modes.
local L={}
function L.compute(viewWidth,viewHeight,phase,mode,visual)
    local w=math.max(240,math.floor(viewWidth))
    local h=math.max(160,math.floor(viewHeight))
    local wide=w>=560 and w/h>=1.15
    local live=phase=="question" or phase=="intro"
    local compact=not live or mode~="expanded"
    local collapsed=live and mode=="collapsed"
    local width=math.min(w-12,wide and 900 or 560)
    local pad=6
    local headerH=wide and 22 or 24
    local statusH=16
    local cols=wide and 4 or 2
    local height
    if collapsed then
        height=headerH+statusH+7
    elseif not compact then
        height=math.min(math.floor(h*.48),wide and 300 or 360)
        height=math.max(height,wide and 98 or 136)
    elseif wide then
        height=math.clamp(math.floor(h*(live and .19 or .23)),86,154)
    else
        height=math.clamp(math.floor(h*(live and .235 or .25)),128,198)
    end
    if visual and not collapsed and compact then
        height=math.max(height,math.min(wide and 174 or 215,math.floor(h*.29)))
    end
    height=math.min(height,h-18)
    local bodyTop=headerH+5
    local footerY=height-statusH-3
    local bodyH=math.max(0,footerY-bodyTop-2)
    local answerRows=4/cols
    local gap=4
    local categoryH=wide and 0 or 13
    local answerH=math.max(14,math.floor((bodyH-categoryH)*.43/answerRows))
    local questionH=math.max(0,bodyH-categoryH-answerRows*answerH-(answerRows-1)*gap-gap)
    local visualW=visual and not collapsed and math.min(wide and 140 or 96,math.floor(width*.23)) or 0
    local inset=visualW>0 and visualW+gap or 0
    local cardW=math.floor((width-2*pad-inset-(cols-1)*gap)/cols)
    local rects={}
    local function rect(name,x,y,rw,rh)
        rects[name]={x=x,y=y,w=math.max(0,rw),h=math.max(0,rh)}
    end
    -- Keep both controls at the right of the top strip, away from movement input.
    local toggleW=wide and 56 or 42
    local clockW=wide and 48 or 32
    local actions=2*toggleW+clockW+9
    local contentW=width-2*pad-actions
    local chipW=math.floor(contentW*(wide and .28 or .42))
    local eyebrowW=math.floor(contentW*(wide and .26 or .58))
    rect("eyebrow",pad,1,eyebrowW,headerH-2)
    rect("chip",pad+contentW-chipW,2,chipW,headerH-4)
    rect("timer",width-pad-actions,0,clockW,headerH)
    rect("expand",width-pad-2*toggleW-3,2,toggleW,headerH-4)
    rect("toggle",width-pad-toggleW,2,toggleW,headerH-4)
    rect("track",pad,headerH+1,width-2*pad,2)
    if wide then
        rect("category",pad+eyebrowW+3,1,contentW-chipW-eyebrowW-6,headerH-2)
    else
        rect("category",pad,bodyTop,width-2*pad,categoryH)
    end
    rect("flag",pad,bodyTop+categoryH,visualW,math.max(0,bodyH-categoryH))
    rect("question",pad+inset,bodyTop+categoryH,width-2*pad-inset,questionH)
    for i=1,4 do
        local row=math.floor((i-1)/cols)
        local col=(i-1)%cols
        rect("answer"..i,pad+inset+col*(cardW+gap),bodyTop+categoryH+questionH+gap+row*(answerH+gap),cardW,answerH)
    end
    -- Non-question phases use the same small header and a flexible text area.
    local summaryQ=math.floor(math.max(0,bodyH-categoryH)*.43)
    rect("summaryQuestion",pad+inset,bodyTop+categoryH,width-2*pad-inset,summaryQ)
    rect("info",pad+inset,bodyTop+categoryH+summaryQ+2,width-2*pad-inset,math.max(0,bodyH-categoryH-summaryQ-2))
    local progressW=math.min(96,math.floor(width*.18))
    rect("progress",pad,footerY,progressW,statusH)
    rect("status",pad+progressW+5,footerY,width-2*pad-progressW-5,statusH)
    return {width=width,height=height,wide=wide,collapsed=collapsed,expanded=live and mode=="expanded",rects=rects}
end
return L
