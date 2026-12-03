-- Original, deterministic diagram questions. All options and answers are
-- calculated from the same data as their artwork; no remote image assets.
local V={groups={},visuals={}}
local W,H=96,64
local paper=0xF5F7FB
local ink=0x263650
local blue=0x2983BF
local empty=0xDCE4EF
local gridline=0xBAC9DA
local function canvas()
    local pixels=table.create(W*H,paper)
    local function fill(x,y,w,h,color)
        assert(x>=0 and y>=0 and x+w<=W and y+h<=H)
        for yy=y,y+h-1 do for xx=x,x+w-1 do pixels[yy*W+xx+1]=color end end
    end
    return pixels,fill
end
local function encode(pixels)
    local rects,active={},{}
    for y=0,H-1 do
        local nextRow={};local x=0
        while x<W do
            local color=pixels[y*W+x+1];local last=x+1
            while last<W and pixels[y*W+last+1]==color do last+=1 end
            local key=x..":"..(last-x)..":"..color
            local r=active[key]
            if r then r[4]+=1;active[key]=nil
            else r={x,y,last-x,1,math.floor(color/65536)%256,math.floor(color/256)%256,color%256} end
            nextRow[key]=r;x=last
        end
        for _,r in pairs(active) do table.insert(rects,r) end
        active=nextRow
    end
    for _,r in pairs(active) do table.insert(rects,r) end
    return {w=W,h=H,rects=rects}
end
local function generator(seed)
    return function(a,b)
        seed=(seed*48271)%2147483647
        return a+seed%(b-a+1)
    end
end
local function shuffle(items,rand)
    for i=#items,2,-1 do local j=rand(1,i);items[i],items[j]=items[j],items[i] end
end
local function uniqueOptions(correct,others)
    local out={tostring(correct)};local seen={[tostring(correct)]=true}
    for _,v in ipairs(others) do
        local value=tostring(v)
        if not seen[value] then table.insert(out,value);seen[value]=true end
        if #out==4 then break end
    end
    assert(#out==4,"insufficient distinct answers")
    return out
end
local function numeric(correct)
    local candidates={}
    for _,delta in ipairs({1,-1,2,-2,3,-3,4,5}) do
        if correct+delta>=0 then table.insert(candidates,correct+delta) end
    end
    return uniqueOptions(correct,candidates)
end
local function gcd(a,b)
    while b~=0 do a,b=b,a%b end
    return a
end
local function fraction(a,b,separator)
    local d=gcd(a,b)
    return tostring(a/d)..separator..tostring(b/d)
end
local function fractionOptions(a,b,total,separator,ratio)
    local correct=fraction(a,b,separator);local others={}
    for i=1,total-1 do
        local den=ratio and total-i or total
        table.insert(others,fraction(i,den,separator))
    end
    return uniqueOptions(correct,others)
end
local function add(group,tier,index,prompt,answers,explanation,pixels)
    local id=group.prefix.."-"..tier.."-"..index
    table.insert(group.questions,{id,tier,prompt,answers,1,explanation,id})
    V.visuals[id]=encode(pixels)
end
local mathGroup={name="Visual Math",prefix="visual-math",questions={}}
local chartGroup={name="Chart Reading",prefix="chart-reading",questions={}}
local glyph={
    ["0"]={"111","101","101","101","111"},["1"]={"010","110","010","010","111"},
    ["2"]={"111","001","111","100","111"},["3"]={"111","001","111","001","111"},
    ["4"]={"101","101","111","001","001"},["5"]={"111","100","111","001","111"},
    ["6"]={"111","100","111","101","111"},["7"]={"111","001","010","010","010"},
    ["8"]={"111","101","111","101","111"},["9"]={"111","101","111","001","111"},
    A={"010","101","111","101","101"},B={"110","101","110","101","110"},
    C={"011","100","100","100","011"},D={"110","101","101","101","110"},
}
local function drawText(fill,word,x,y,scale,color)
    for i=1,#word do
        local shape=glyph[word:sub(i,i)]
        for row,line in ipairs(shape) do
            for col=1,3 do if line:sub(col,col)=="1" then fill(x+(i-1)*4*scale+(col-1)*scale,y+(row-1)*scale,scale,scale,color) end end
        end
    end
end
local letters={"A","B","C","D"}
for tierIndex,tier in ipairs({"easy","medium","hard"}) do
    for index=1,20 do
        local rand=generator(117+index*1619+tierIndex*7229)
        local cols=rand(3,6);local rows=rand(2,5);local total=cols*rows
        local k=rand(1,total-1)
        local cells={}
        for i=1,total do cells[i]=i end
        shuffle(cells,rand)
        local shaded={}
        for i=1,k do shaded[cells[i]]=true end
        local pixels,fill=canvas()
        local cell=math.min(math.floor(82/cols),math.floor(52/rows))
        local ox=math.floor((W-cols*cell)/2);local oy=math.floor((H-rows*cell)/2)
        for n=1,total do
            local x=ox+(n-1)%cols*cell;local y=oy+math.floor((n-1)/cols)*cell
            fill(x,y,cell,cell,ink)
            fill(x+1,y+1,cell-2,cell-2,shaded[n] and blue or empty)
        end
        local mode=index%3
        local prompt,answers,explanation
        if tier=="easy" then
            local answer=mode==0 and k or mode==1 and total-k or total
            prompt=mode==0 and "How many squares are shaded blue?" or mode==1 and "How many squares are not shaded blue?" or "How many squares are in the whole grid?"
            answers=numeric(answer)
            explanation="The grid has "..total.." squares: "..k.." shaded and "..(total-k).." unshaded."
        elseif tier=="medium" then
            if mode==0 then
                prompt="What fraction of the grid is shaded blue, in lowest terms?"
                answers=fractionOptions(k,total,total,"/",false)
                explanation=k.." of "..total.." squares are shaded; reduced, this is "..answers[1].."."
            elseif mode==1 then
                prompt="How many more squares must be shaded to fill the entire grid?"
                answers=numeric(total-k);explanation=total.." minus "..k.." equals "..(total-k).."."
            else
                prompt="If every blue square is worth 2 points, how many points are shown?"
                answers=numeric(k*2);explanation=k.." shaded squares × 2 = "..(k*2).." points."
            end
        else
            if mode==0 then
                prompt="What is the ratio of blue squares to unshaded squares, in simplest form?"
                answers=fractionOptions(k,total-k,total,":",true)
                explanation=k.." blue to "..(total-k).." unshaded reduces to "..answers[1].."."
            elseif mode==1 then
                prompt="What fraction of the grid is unshaded, in lowest terms?"
                answers=fractionOptions(total-k,total,total,"/",false)
                explanation=(total-k).." of "..total.." squares are unshaded, or "..answers[1].."."
            else
                prompt="Blue squares are worth 3 points and other squares 1. What's the total?"
                answers=numeric(3*k+total-k);explanation="3 × "..k.." + "..(total-k).." = "..answers[1].."."
            end
        end
        add(mathGroup,tier,index,prompt,answers,explanation,pixels)

        local numbers={1,2,3,4,5,6,7,8,9,10}
        shuffle(numbers,rand)
        local values={numbers[1],numbers[2],numbers[3],numbers[4]}
        local chart,paint=canvas()
        local baseline=51
        for n=0,10 do
            local y=baseline-4*n
            paint(9,y,85,1,n%2==0 and gridline or empty)
            if n%2==0 then drawText(paint,tostring(n),1,y-2,1,ink) end
        end
        paint(8,10,1,42,ink);paint(8,baseline,86,1,ink)
        for n,value in ipairs(values) do
            local x=14+(n-1)*21
            paint(x,baseline-4*value,12,4*value,blue)
            drawText(paint,letters[n],x+3,54,2,ink)
        end
        local hi,lo=1,1
        for n=2,4 do if values[n]>values[hi] then hi=n end;if values[n]<values[lo] then lo=n end end
        local a=rand(1,4);local b=a%4+1
        local summary="A="..values[1]..", B="..values[2]..", C="..values[3]..", D="..values[4].."."
        if tier=="easy" then
            if mode==0 then prompt="Which bar is tallest?";answers=uniqueOptions(letters[hi],letters)
            elseif mode==1 then prompt="Which bar is shortest?";answers=uniqueOptions(letters[lo],letters)
            else prompt="What value does bar "..letters[a].." show?";answers=numeric(values[a]) end
        elseif tier=="medium" then
            if mode==0 then prompt="What is the combined value of bars "..letters[a].." and "..letters[b].."?";answers=numeric(values[a]+values[b])
            elseif mode==1 then prompt="What is the difference between the tallest and shortest bars?";answers=numeric(values[hi]-values[lo])
            else prompt="Which bar shows a value of "..values[a].."?";answers=uniqueOptions(letters[a],letters) end
        else
            if mode==0 then prompt="What is the absolute difference between A + B and C + D?";answers=numeric(math.abs(values[1]+values[2]-values[3]-values[4]))
            elseif mode==1 then prompt="What is the sum of all four bars?";answers=numeric(values[1]+values[2]+values[3]+values[4])
            else prompt="If the tallest bar were removed, what would the remaining total be?";answers=numeric(values[1]+values[2]+values[3]+values[4]-values[hi]) end
        end
        add(chartGroup,tier,index,prompt,answers,summary.." Answer: "..answers[1]..".",chart)
    end
end
V.groups={mathGroup,chartGroup}
return V
