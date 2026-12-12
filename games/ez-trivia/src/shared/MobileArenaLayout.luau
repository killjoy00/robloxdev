-- Measured mobile HUD. Coordinates inside the scroll body are independent of
-- the fixed timer/footer; long answers are never squeezed into a fixed card.
local M={}
function M.compute(w,h,phase,mode,visual,measure)
    w=math.floor(w);h=math.floor(h)
    local side=w>=520 and w/h>=1.18 and mode~="collapsed"
    local width=side and math.min(440,math.floor(w*.46)) or math.min(w-12,560)
    width=math.max(216,width)
    local collapsed=mode=="collapsed" and (phase=="question" or phase=="intro" or phase=="reveal")
    local expanded=mode=="expanded"
    local header=32
    local footer=22
    local dense=side and h<360 and not expanded and phase=="question"
    local gap=dense and 3 or 5
    local pad=7
    local rects={}
    local function rect(key,x,y,rw,rh) rects[key]={x=x,y=y,w=math.max(0,rw),h=math.max(0,rh)} end
    local buttonW=43;local timerW=31
    local titleW=width-2*pad-2*buttonW-timerW-9
    rect("eyebrow",pad,1,math.floor(titleW*.56),25)
    rect("chip",pad+math.floor(titleW*.56)+2,2,math.max(0,math.ceil(titleW*.44)-3),23)
    rect("timer",width-pad-2*buttonW-timerW-7,0,timerW,27)
    rect("expand",width-pad-2*buttonW-3,2,buttonW,25)
    rect("toggle",width-pad-buttonW,2,buttonW,25)
    rect("track",pad,28,width-2*pad,3)
    local bodyW=width-2*pad-7 -- reserve scrollbar space even when short
    local canvas=0
    local questionSize=expanded and 17 or 15
    local answerSize=expanded and 16 or 14
    local questionPhase=phase=="question"
    local artW=visual and math.min(84,math.floor(bodyW*.25)) or 0
    local artH=artW>0 and math.floor(artW*2/3) or 0
    local artInset=artW>0 and artW+gap or 0
    -- Preserve all four choices on short landscape screens before category metadata.
    -- READ + restores the full category and larger, scrollable text.
    rect("category",pad,2,bodyW,dense and 0 or 18)
    canvas=dense and 1 or 23
    local qWidth=bodyW-artInset
    local qH=math.max(30,measure(questionPhase and "question" or "summaryQuestion",qWidth-4,questionSize)+(dense and 4 or 8),artH)
    rect("flag",pad,canvas,artW,artH)
    rect("question",pad+artInset,canvas,qWidth,qH)
    rect("summaryQuestion",pad+artInset,canvas,qWidth,qH)
    canvas+=qH+gap
    if questionPhase then
        local cols=bodyW>=240 and 2 or 1
        local cardW=math.floor((bodyW-gap*(cols-1))/cols)
        for i=1,4,cols do
            local rh=38
            for j=i,math.min(4,i+cols-1) do rh=math.max(rh,measure("answer"..j,cardW-38,answerSize)+12) end
            for j=i,math.min(4,i+cols-1) do rect("answer"..j,pad+(j-i)*(cardW+gap),canvas,cardW,rh) end
            canvas+=rh+gap
        end
        if dense then canvas-=gap end -- no trailing spacer needed below the last answer row
        rect("info",pad,canvas,bodyW,0)
    else
        local infoH=math.max(32,measure("info",bodyW-4,answerSize)+8)
        rect("info",pad,canvas,bodyW,infoH)
        canvas+=infoH+gap
        for i=1,4 do rect("answer"..i,pad,0,0,0) end
    end
    local cap=side and math.min(h-100,math.floor(h*.85)) or math.min(h-136,math.floor(h*(expanded and .58 or .43)))
    cap=math.max(header+footer+35,cap)
    local overflow=not collapsed and header+footer+canvas>cap
    local noticeH=overflow and 17 or 0
    local bodyH=collapsed and 0 or math.min(canvas,math.max(25,cap-header-footer-noticeH))
    local height=header+bodyH+noticeH+footer
    rect("scroll",0,header,width,bodyH)
    rect("scrollNotice",pad,header+bodyH,width-2*pad,noticeH)
    local progressW=math.min(75,math.floor(width*.21))
    rect("progress",pad,height-footer,progressW,footer-3)
    rect("status",pad+progressW+4,height-footer,width-2*pad-progressW-4,footer-3)
    local region
    if side then region={left=8,top=8,right=w-width-18,bottom=h-98}
    else region={left=8,top=height+10,right=w-8,bottom=h-98} end
    -- Tiny devices may have a short safe area. Still leave a nonzero camera region.
    region.bottom=math.max(region.top+28,region.bottom)
    region.right=math.max(region.left+28,region.right)
    return {width=width,height=height,side=side,collapsed=collapsed,expanded=expanded,rects=rects,canvas=canvas,overflow=overflow,questionSize=questionSize,answerSize=answerSize,region=region}
end
return M
