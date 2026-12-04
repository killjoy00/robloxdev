-- Original mascot: Quizzy, an expressive robot host standing outside answer decks.
local Tween=game:GetService("TweenService")
local H={}
local C=Color3.fromRGB
local gold=C(255,218,112)
local navy=C(24,37,66)
local white=C(239,247,255)
local function block(m,n,s,pos,col,shape)
    local p=Instance.new("Part");p.Name=n;p.Size=s;p.CFrame=CFrame.new(pos);p.Color=col
    p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Material=Enum.Material.SmoothPlastic
    if shape then p.Shape=shape end;p.Parent=m;return p
end
function H.new(parent)
    local m=Instance.new("Model");m.Name="Quizzy the Host";m.Parent=parent
    local at=Vector3.new(0,0,-33.5)
    block(m,"Host platform",Vector3.new(7,.5,4),at+Vector3.new(0,.25,0),navy)
    local body=block(m,"Jacket",Vector3.new(2.65,2.55,1.55),at+Vector3.new(0,2.35,0),C(102,62,159))
    m.PrimaryPart=body
    block(m,"Head",Vector3.new(2.5,1.9,1.6),at+Vector3.new(0,4.4,0),gold)
    local face=block(m,"Face",Vector3.new(2.1,1.35,.12),at+Vector3.new(0,4.4,.86),navy)
    local eye={}
    for i,x in ipairs({-.56,.56}) do eye[i]=block(m,"Eye "..i,Vector3.new(.34,.42,.08),at+Vector3.new(x,4.64,.96),white) end
    local mouth=block(m,"Smile",Vector3.new(.76,.18,.1),at+Vector3.new(0,4.07,.96),C(111,239,203))
    for _,x in ipairs({-.7,.7}) do block(m,"Boot",Vector3.new(.9,1.0,1.1),at+Vector3.new(x,.8,0),navy) end
    local armL=block(m,"Left arm",Vector3.new(.57,1.8,.62),at+Vector3.new(-1.7,2.45,0),gold)
    local armR=block(m,"Right arm",Vector3.new(.57,1.8,.62),at+Vector3.new(1.7,2.45,0),gold)
    block(m,"Bow tie",Vector3.new(.9,.42,.2),at+Vector3.new(0,3.16,.88),gold)
    block(m,"Antenna",Vector3.new(.13,.6,.13),at+Vector3.new(0,5.57,0),navy)
    local antenna=block(m,"Antenna star",Vector3.new(.55,.55,.55),at+Vector3.new(0,5.98,0),C(112,241,210),Enum.PartType.Ball)
    antenna.Material=Enum.Material.Neon
    local mic=block(m,"Microphone",Vector3.new(.24,.70,.24),at+Vector3.new(1.7,3.34,0),navy)
    local micHead=block(m,"Mic grille",Vector3.new(.39,.39,.39),at+Vector3.new(1.7,3.76,0),white,Enum.PartType.Ball)
    local sign=Instance.new("BillboardGui");sign.Name="Host caption";sign.Adornee=face;sign.Size=UDim2.fromOffset(174,55);sign.StudsOffset=Vector3.new(0,2.2,0);sign.MaxDistance=72;sign.LightInfluence=0;sign.Parent=face
    local text=Instance.new("TextLabel");text.BackgroundColor3=navy;text.BackgroundTransparency=.1;text.TextColor3=white;text.Font=Enum.Font.GothamBold;text.TextScaled=true;text.TextWrapped=true;text.Size=UDim2.fromScale(1,1);text.Text="QUIZZY • YOUR HOST";text.Parent=sign
    local edge=Instance.new("UICorner");edge.CornerRadius=UDim.new(0,9);edge.Parent=text
    return setmetatable({model=m,eyes=eye,mouth=mouth,arms={armL,armR},bases={armL.CFrame,armR.CFrame},label=text,antenna=antenna,mic=mic,micHead=micHead,micOffset=armR.CFrame:ToObjectSpace(mic.CFrame),micHeadOffset=armR.CFrame:ToObjectSpace(micHead.CFrame),tweens={},serial=0},{__index=H})
end
function H:act(phase,q,index,distribution,skipped,private,mode,winner,result,swing)
    self.serial+=1
    local serial=self.serial
    for _,t in ipairs(self.tweens) do t:Cancel() end;table.clear(self.tweens)
    local caption="QUIZZY • LET'S PLAY!"
    local raised=false
    if phase=="intro" then
        caption=(mode=="rapid" and "RAPID FIRE: " or mode=="survival" and "KEEP YOUR LIVES: " or mode=="team" and index==1 and "TEAM SHOWDOWN: " or index==10 and "THE TRIPLE-POINT FINALE: " or index==9 and "DOUBLE POINTS: " or index>10 and "SUDDEN DEATH: " or ({"NEW ROUND: ","THINK FAST: ","SHOW YOUR SKILLS: "})[(index-1)%3+1])..string.upper(q.category);raised=true
    elseif phase=="question" then caption=mode=="rapid" and "QUICK! NINE SECONDS!" or mode=="survival" and "PROTECT YOUR LAST LIFE!" or index==10 and "MAKE IT COUNT!" or ({"TRUST YOUR INSTINCTS!","FIND YOUR ANSWER!","THE CLOCK IS TICKING!"})[(index-1)%3+1]
    elseif phase=="reveal" then
        local right=distribution and distribution[q.correct] or 0
        local total=0;for _,n in ipairs(distribution or {}) do total+=n end
        caption=right==0 and "TOUGH ONE! RESET AND TRY THE NEXT." or right==total and (skipped or 0)==0 and "EVERYONE GOT IT! BRILLIANT!" or right==1 and "ONE SHARP CONTESTANT!" or ("NICE! "..right.." GOT IT!")
        if swing then caption=(swing==1 and "RED" or "BLUE").." TAKES THE LEAD!";raised=true else raised=right>0 end
    elseif phase=="results" then caption=mode=="team" and (winner==1 and "RED TEAM TAKES IT!" or winner==2 and "BLUE TEAM TAKES IT!" or result=="draw" and "A TEAM DRAW!" or "WHAT A SHOW!") or "A ROUND OF APPLAUSE!";raised=true
    elseif phase=="lobby" then caption=private and "WELCOME TO YOUR PRIVATE SHOW!" or "VOTE FOR OUR NEXT SHOW!" end
    self.label.Text=caption
    self.mouth.Size=Vector3.new(.76,raised and .32 or .15,.1)
    self.antenna.Color=phase=="reveal" and (raised and C(86,244,159) or C(255,178,102)) or phase=="results" and gold or C(112,241,210)
    for _,eye in ipairs(self.eyes) do eye.Color=raised and C(151,255,222) or white end
    for i,arm in ipairs(self.arms) do
        local rotation=raised and (i==1 and -1.5 or 1.5) or (i==1 and -.24 or .24)
        local target=self.bases[i]*CFrame.Angles(0,0,rotation)
        local ti=TweenInfo.new(.42,Enum.EasingStyle.Back,Enum.EasingDirection.Out)
        local tween=Tween:Create(arm,ti,{CFrame=target});tween:Play();table.insert(self.tweens,tween)
        if i==2 then
            for _,item in ipairs({{self.mic,self.micOffset},{self.micHead,self.micHeadOffset}}) do
                local t=Tween:Create(item[1],ti,{CFrame=target*item[2]});t:Play();table.insert(self.tweens,t)
            end
        end
    end
    task.delay(.6,function()
        if self.serial~=serial or not self.model.Parent then return end
        for _,eye in ipairs(self.eyes) do eye.Size=Vector3.new(.34,.065,.08) end
        task.wait(.13)
        if self.model.Parent then for _,eye in ipairs(self.eyes) do eye.Size=Vector3.new(.34,.42,.08) end end
    end)
end
return H
