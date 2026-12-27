local RS=game:GetService("ReplicatedStorage")
local Career=require(RS.Shared.Career)
local Experience=require(RS.Shared.Experience)
local Screen=require(RS.Shared.ScreenComposition)
local Marketplace=game:GetService("MarketplaceService")
local Players=game:GetService("Players")
local client=game:GetService("RunService"):IsClient()
local Panel={}
local Preview=require(script.Parent.CosmeticPreview)
local UI=require(script.Parent.UI)
local white,muted,cyan,gold=UI.color.white,UI.color.muted,UI.color.cyan,UI.color.gold
local new,corner=UI.new,UI.round
local function text(parent,value,size,color,bold)
    return new("TextLabel",parent,{BackgroundTransparency=1,Text=value,TextColor3=color or white,TextSize=size or 14,Font=bold and UI.font.heading or UI.font.body,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
end
local function button(parent,value)
    local b=new("TextButton",parent,{BackgroundColor3=UI.color.button,TextColor3=white,Text=value,TextSize=13,TextWrapped=true,Font=UI.font.heading,BorderSizePixel=0})
    corner(b,UI.radius.control); UI.edge(b,UI.color.stroke,.82)
    return b
end
function Panel.create(parent,remote,presentation)
    local self={tab="Career",slot="trail",category="Outfits",filter="All",sort="Recommended",shopSection="Featured",signature=nil,snapshot=nil,prices={},priceLoading=false}
    local preview=Preview.create(parent)
    local title=text(parent,"Runner profile",16,cyan,true); title.Font=UI.font.display
    local subtitle=text(parent,"Career / Locker / Goals",10,muted,true)
    local buttons={}
    local tabs={"Career","Locker","Goals","Ranks"}
    for i,name in ipairs(tabs) do
        local b=button(parent,name)
        b.Position=UDim2.new((i-1)/#tabs,4,0,6); b.Size=UDim2.new(1/#tabs,-8,0,44)
        buttons[name]=b
        b.Activated:Connect(function()
            preview:hide(); self.tab=name; self.signature=nil; if self.onTab then self.onTab() end; self:render(true)
        end)
    end
    local scroll=new("ScrollingFrame",parent,{Name="Career content",Position=UDim2.fromOffset(8,56),Size=UDim2.new(1,-16,1,-80),BackgroundTransparency=1,ScrollBarThickness=5,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y})
    new("UIListLayout",scroll,{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
    local function responsive()
        local tall=parent.AbsoluteSize.Y>=270
        title.Visible=tall; subtitle.Visible=tall
        title.Position=UDim2.fromOffset(10,4); title.Size=UDim2.new(.60,-12,0,28)
        subtitle.Position=UDim2.new(.57,0,0,7); subtitle.Size=UDim2.new(.43,-10,0,22); subtitle.TextXAlignment=Enum.TextXAlignment.Right
        for i,name in ipairs(tabs) do buttons[name].Position=UDim2.new((i-1)/#tabs,4,0,tall and 36 or 6) end
        scroll.Position=UDim2.fromOffset(8,tall and 86 or 56); scroll.Size=UDim2.new(1,-16,1,tall and -110 or -80)
    end
    parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() responsive(); if self.tab=="Locker" then self.signature=nil; self:render(false) end end); responsive()
    local status=text(parent,"Loading career",11,muted,false)
    status.Position=UDim2.new(0,10,1,-22); status.Size=UDim2.new(1,-20,0,18)
    local order=0
    local function row(height)
        order+=1
        local f=new("Frame",scroll,{Name="Career row",Size=UDim2.new(1,-8,0,height),BackgroundColor3=UI.color.panel,BorderSizePixel=0,LayoutOrder=order})
        corner(f,UI.radius.row); UI.edge(f,UI.color.stroke,.82); return f
    end
    local function line(value,color,bold)
        local f=row(bold and 33 or 31)
        if bold then f.BackgroundColor3=UI.color.dark end
        local l=text(f,value,bold and 13 or 14,color,bold); l.Position=UDim2.fromOffset(10,0); l.Size=UDim2.new(1,-20,1,0)
    end
    local function bar(f,fraction,color,y)
        local base=new("Frame",f,{Position=UDim2.new(0,10,0,y),Size=UDim2.new(1,-20,0,7),BackgroundColor3=Color3.fromRGB(54,70,97),BorderSizePixel=0,ClipsDescendants=true})
        corner(base,4)
        local fill=new("Frame",base,{Size=UDim2.fromScale(math.clamp(fraction,0,1),1),BackgroundColor3=color,BorderSizePixel=0})
        corner(fill,4)
    end
    local function metrics(items)
        local f=row(62)
        for i,m in ipairs(items) do
            local x=(i-1)/#items
            local tile=new("Frame",f,{Name=m[1],Position=UDim2.new(x,4,0,4),Size=UDim2.new(1/#items,-8,1,-8),BackgroundColor3=UI.color.dark,BorderSizePixel=0})
            corner(tile,6)
            local caption=text(tile,m[1],10,muted,true); caption.Position=UDim2.fromOffset(7,4); caption.Size=UDim2.new(1,-14,0,15)
            local number=text(tile,tostring(m[2]),21,m[3] or white,true); number.Font=UI.font.display; number.Position=UDim2.fromOffset(7,20); number.Size=UDim2.new(1,-14,0,27)
        end
    end
    local categories={{"Outfits",{"outfit"}},{"Trails",{"trail"}},{"Effects",{"deposit","aura"}},{"Celebrations",{"celebration"}},{"Profile",{"title"}},{"Shop",{}}}
    local filters={"All","Owned","Earnable","Premium","Seasonal"}
    local sorts={"Recommended","Rarity","Name"}
    local sections={"Featured","Bundles","New","Seasonal","Earnable"}
    local rank={Common=1,Rare=2,Epic=3,Legendary=4,Seasonal=4}
    local rarityColors={Common=UI.color.silver,Rare=cyan,Epic=UI.color.purple,Legendary=gold,Seasonal=UI.color.success}
    local function nextValue(list,value)
        local i=table.find(list,value) or 0; return list[i%#list+1]
    end
    local function priceText(offer)
        local actual=offer and self.prices[offer.id]
        if actual and actual.available then return tostring(actual.price).." R$" end
        if actual and actual.offSale then return "Coming soon" end
        return offer and offer.passId>0 and "Unavailable" or "Coming soon"
    end
    local function refreshPrices()
        if not client or self.priceLoading or os.clock()<(self.nextPriceRefresh or 0) then return end
        self.priceLoading=true; self.nextPriceRefresh=os.clock()+60
        task.spawn(function()
            local remaining=#Career.Offers
            local changed=false
            for _,offer in ipairs(Career.Offers) do
                task.spawn(function()
                    if offer.passId>0 then
                        local ok,info=pcall(function() return Marketplace:GetProductInfoAsync(offer.passId,Enum.InfoType.GamePass) end)
                        local valid=ok and type(info)=="table"
                        local offSale=valid and info.IsForSale==false
                        local available=valid and info.IsForSale==true and type(info.PriceInRobux)=="number" and info.PriceInRobux>0
                        self.prices[offer.id]={available=available,offSale=offSale,price=available and info.PriceInRobux or nil}; changed=true
                    end
                    remaining-=1
                end)
            end
            while remaining>0 do task.wait() end
            self.priceLoading=false
            if changed and parent.Parent and self.tab=="Locker" then self.signature=nil; self:render(false) end
        end)
    end
    local function buy(offer)
        local p=self.snapshot and self.snapshot.profile; local data=offer and self.prices[offer.id]
        if not client or not p or not offer or offer.passId<=0 or not data or not data.available or Career.offerOwned(p,offer) then return end
        if self.promptBusy then return end
        self.promptBusy=true
        local ok=pcall(function() Marketplace:PromptGamePassPurchase(Players.LocalPlayer,offer.passId) end)
        if not ok then self.promptBusy=false end
        task.delay(8,function() self.promptBusy=false end)
    end
    if client then
        local purchaseConnection=Marketplace.PromptGamePassPurchaseFinished:Connect(function(p)
            if p==Players.LocalPlayer then self.promptBusy=false; self.nextPriceRefresh=0; refreshPrices() end
        end)
        parent.Destroying:Connect(function() purchaseConnection:Disconnect() end)
    end
    local function reason(item)
        if item.premium then return "Premium cosmetic" end
        if item.referral then return "Invite a new friend" end
        if item.season then return "Earn through season goal" end
        if item.collection then return "Complete collection" end
        return item.level==1 and "Free" or ("Unlock at level "..item.level)
    end
    local function inspect(slot,item)
        local p=self.snapshot.profile
        local owned=Career.canEquip(p,slot,item.id); local equipped=p[slot]==item.id
        local offer=Career.offerFor(slot,item.id)
        local detail=equipped and "EQUIPPED" or owned and "OWNED" or reason(item)
        if item.premium and not owned then detail=detail.."  •  "..priceText(offer) end
        local actionText,onAction
        if owned and not equipped then
            actionText="Equip"; onAction=function() if Career.canEquip(self.snapshot.profile,slot,item.id) then remote:FireServer("equip",{slot=slot,item=item.id}); preview:hide() end end
        elseif item.premium and offer and not owned then
            actionText=priceText(offer)
            if self.prices[offer.id] and self.prices[offer.id].available then onAction=function() buy(offer) end end
        end
        preview:show(slot,item,owned,equipped,detail,actionText,onAction)
    end
    -- Lightweight three-dimensional item icons; a single full 3D preview is
    -- created on demand. No network calls or purchased assets per card.
    local function thumbnail(f,slot,item,rarity)
        local color=item.rgb and Color3.fromRGB(table.unpack(item.rgb)) or rarityColors[rarity] or cyan
        local v=new("ViewportFrame",f,{Name="Cosmetic thumbnail",BackgroundColor3=UI.color.dark,BorderSizePixel=0,Ambient=Color3.fromRGB(170,185,220),LightColor=white,LightDirection=Vector3.new(-1,-1,-.8)})
        corner(v,8)
        local cam=new("Camera",v,{FieldOfView=38}); v.CurrentCamera=cam
        local world=new("WorldModel",v,{})
        local function part(sz,pos,tint,shape,rot)
            return new("Part",world,{Size=sz,CFrame=CFrame.new(pos)*(rot or CFrame.new()),Color=tint,Shape=shape or Enum.PartType.Block,Material=Enum.Material.Neon,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false})
        end
        local base=part(Vector3.new(.20,3.4,3.4),Vector3.new(0,.03,0),Color3.fromRGB(35,55,76),Enum.PartType.Cylinder,CFrame.Angles(0,0,math.pi/2)); base.Material=Enum.Material.Metal
        if slot=="outfit" then
            local body=part(Vector3.new(1.45,1.65,.8),Vector3.new(0,1.25,0),Color3.fromRGB(43,58,77)); body.Material=Enum.Material.Metal
            local helm=part(Vector3.new(1.04,1.04,1.04),Vector3.new(0,2.65,0),color,Enum.PartType.Ball); helm.Material=Enum.Material.Metal
            part(Vector3.new(.8,.26,.12),Vector3.new(0,2.68,-.52),color)
            part(Vector3.new(.7,.22,.10),Vector3.new(0,1.42,-.45),color)
            for _,side in ipairs({-1,1}) do local p=part(Vector3.new(.40,.54,.64),Vector3.new(side*.95,1.9,0),color); p.Material=Enum.Material.Metal end
        elseif slot=="title" then
            local p=part(Vector3.new(2.4,1.15,.28),Vector3.new(0,1.25,0),color); p.Material=Enum.Material.Metal
            for i=1,3 do part(Vector3.new(.17,.62,.15),Vector3.new((i-2)*.65,1.3,-.2),white,nil,CFrame.Angles(0,0,-.38)) end
        else
            local core=part(Vector3.new(.68,.68,.68),Vector3.new(0,1.22,0),color,Enum.PartType.Ball)
            for i=1,8 do
                local angle=i*math.pi/4; local x,z=math.cos(angle),math.sin(angle)
                local tint=(item.style=="prism" or item.style=="spectrum" or item.id=="galaxy") and Color3.fromHSV(i/8,.68,1) or item.rgb2 and i%2==0 and Color3.fromRGB(table.unpack(item.rgb2)) or color
                local pos=slot=="trail" and Vector3.new(-1.3+i*.32,.7+i*.12,math.sin(i*.7)*.6) or Vector3.new(x*1.18,slot=="celebration" and 1.1+i%3*.45 or (slot=="aura" and 1.5+math.sin(angle)*.36 or .42+i%3*.4),z*1.18)
                local r=.20+i*.014; part(Vector3.new(r,r,r),pos,tint,Enum.PartType.Ball)
            end
        end
        cam.CFrame=CFrame.lookAt(Vector3.new(4.8,3.65,-6.4),Vector3.new(0,1.30,0))
        return v
    end
    local function locker(p)
        refreshPrices()
        title.Text="Cosmetic Locker"
        local owned,total=0,0
        for _,slot in ipairs(Career.Slots) do for _,item in ipairs(Career.catalog(slot)) do total+=1; if Career.canEquip(p,slot,item.id) then owned+=1 end end end
        local short=parent.AbsoluteSize.Y>0 and parent.AbsoluteSize.Y<310
        local wide=parent.AbsoluteSize.X>=580
        -- Always show a real equipped sample and the next attainable reward,
        -- even on phones. Both surfaces open the same safe preview as the grid.
        local horizontal=parent.AbsoluteSize.X>=460
        local heroH=horizontal and (short and 76 or 100) or 124
        local hero=row(heroH); hero.Name="Locker highlights"; hero.BackgroundTransparency=1
        local oldEdge=hero:FindFirstChildWhichIsA("UIStroke"); if oldEdge then oldEdge.Enabled=false end
        local equippedSlot="outfit"
        for _,category in ipairs(categories) do
            if category[1]==self.category and category[2][1] then equippedSlot=category[2][1]; break end
        end
        local equipped=Career.item(equippedSlot,p[equippedSlot]) or Career.catalog(equippedSlot)[1]
        local upcoming=Screen.nextUnlock(p)
        local function highlight(index,heading,slot,item,detail,accent)
            local b=button(hero,""); b.Name=heading; b.Text=""; b.Position=UDim2.new((index-1)/2,3,0,0); b.Size=UDim2.new(.5,-6,1,0); b.BackgroundColor3=UI.color.dark
            UI.edge(b,accent,.30,2)
            local x=6; local y=6
            if item then
                local image=thumbnail(b,slot,item,Career.rarity(item))
                if horizontal then
                    local imageWidth=short and 64 or 88
                    image.Position=UDim2.fromOffset(5,5); image.Size=UDim2.fromOffset(imageWidth,heroH-10); x=imageWidth+12
                else
                    image.Position=UDim2.fromOffset(5,5); image.Size=UDim2.new(1,-10,0,60); y=69
                end
                b.Activated:Connect(function() inspect(slot,item) end)
            else b.Active=false; b.Selectable=false; b.AutoButtonColor=false end
            local headingText=text(b,heading,short and 10 or 11,accent,true); headingText.Position=UDim2.fromOffset(x,y); headingText.Size=UDim2.new(1,-x-5,0,15)
            local label=text(b,item and item.name or "All level rewards earned",horizontal and (short and 14 or 16) or 12,white,true)
            label.Position=UDim2.fromOffset(x,y+16); label.Size=UDim2.new(1,-x-5,0,22)
            local info=text(b,detail,short and 10 or 11,muted,false); info.Position=UDim2.fromOffset(x,y+38); info.Size=UDim2.new(1,-x-5,0,15)
        end
        highlight(1,"EQUIPPED",equippedSlot,equipped,owned.." / "..total.." owned",cyan)
        local reward=upcoming and Career.item(upcoming.slot,upcoming.id)
        highlight(2,"NEXT UNLOCK",upcoming and upcoming.slot or "outfit",reward,upcoming and ("Level "..upcoming.level.." • Preview") or "Play to earn seasonal rewards",gold)
        local compact=short and wide
        local cols=compact and 8 or wide and 6 or 3
        local tabRow=row(8+math.ceil(#categories/cols)*48)
        for i,category in ipairs(categories) do
            local name=category[1]; local b=button(tabRow,name)
            b.Position=UDim2.new((i-1)%cols/cols,3,0,4+math.floor((i-1)/cols)*48); b.Size=UDim2.new(1/cols,-6,0,44)
            b.BackgroundColor3=self.category==name and UI.color.selected or UI.color.button
            b.Activated:Connect(function() self.category=name; self.signature=nil; self:render(true) end)
        end
        local shopping=self.category=="Shop"
        local filterRow=compact and tabRow or row(50)
        local filter=button(filterRow,shopping and ("Shop: "..self.shopSection) or ("Show: "..self.filter)); filter.Position=compact and UDim2.new(.75,3,0,4) or UDim2.fromOffset(3,3); filter.Size=compact and UDim2.new(.125,-6,0,44) or UDim2.new(.58,-6,0,44)
        filter.Activated:Connect(function() if shopping then self.shopSection=nextValue(sections,self.shopSection) else self.filter=nextValue(filters,self.filter) end; self.signature=nil; self:render(true) end)
        local sort=button(filterRow,"Sort: "..self.sort); sort.Position=compact and UDim2.new(.875,3,0,4) or UDim2.new(.58,3,0,3); sort.Size=compact and UDim2.new(.125,-6,0,44) or UDim2.new(.42,-6,0,44)
        sort.Activated:Connect(function() self.sort=nextValue(sorts,self.sort); self.signature=nil; self:render(false) end)
        local list={}
        local function add(slot,item) table.insert(list,{slot=slot,item=item}) end
        if shopping and (self.shopSection=="Featured" or self.shopSection=="Bundles" or self.shopSection=="New") then
            local offers=self.shopSection=="Featured" and Career.featured(os.time()) or Career.Offers
            for _,offer in ipairs(offers) do
                if self.shopSection=="Featured" or (self.shopSection=="Bundles" and offer.bundle) or (self.shopSection=="New" and not offer.bundle) then
                    local pair=offer.items[1]; table.insert(list,{slot=pair[1],item=Career.item(pair[1],pair[2]),offer=offer})
                end
            end
        else
            local slots=Career.Slots
            if not shopping then for _,category in ipairs(categories) do if category[1]==self.category then slots=category[2]; break end end end
            for _,slot in ipairs(slots) do for _,item in ipairs(Career.catalog(slot)) do
                local ownedItem=Career.canEquip(p,slot,item.id)
                local filter=shopping and self.shopSection or self.filter
                if filter=="All" or (filter=="Owned" and ownedItem) or (filter=="Premium" and item.premium) or (filter=="Earnable" and not item.premium and not item.season) or (filter=="Seasonal" and item.season) then add(slot,item) end
            end end
        end
        if self.sort~="Recommended" then
            table.sort(list,function(a,b)
                if self.sort=="Rarity" then local ar,br=rank[Career.rarity(a.item)],rank[Career.rarity(b.item)]; if ar~=br then return ar>br end end
                return (a.offer and a.offer.name or a.item.name)<(b.offer and b.offer.name or b.item.name)
            end)
        end
        if not short then
            if shopping then line("DIRECT PURCHASES  •  NO RANDOM ITEMS",gold,true) else line(self.category:upper().."  •  "..#list.." ITEMS",cyan,true) end
        end
        if #list==0 then line("No matching items",muted,false) end
        local gridCols=wide and 3 or 2
        local cardHeight=short and 118 or wide and 166 or 142
        for start=1,#list,gridCols do
            local frame=row(cardHeight); frame.BackgroundTransparency=1; local frameEdge=frame:FindFirstChildWhichIsA("UIStroke"); if frameEdge then frameEdge.Enabled=false end
            for col=1,gridCols do
                local entry=list[start+col-1]
                if entry then
                    local slot,item,offer=entry.slot,entry.item,entry.offer
                    local ownedItem=if offer then Career.offerOwned(p,offer) else Career.canEquip(p,slot,item.id)
                    local equipped=not offer and p[slot]==item.id
                    local rarity=Career.rarity(item); local color=rarityColors[rarity] or cyan
                    local tile=new("TextButton",frame,{Name="Item "..(offer and offer.id or slot.."_"..item.id),Position=UDim2.new((col-1)/gridCols,3,0,0),Size=UDim2.new(1/gridCols,-6,1,0),BackgroundColor3=UI.color.panel,BorderSizePixel=0,Text="",AutoButtonColor=true,Selectable=true,Active=true})
                    corner(tile,9); UI.edge(tile,equipped and UI.color.success or color,equipped and .06 or .45,2)
                    local icon=thumbnail(tile,slot,item,rarity); icon.Position=UDim2.fromOffset(5,5); icon.Size=UDim2.new(1,-10,0,short and 51 or wide and 105 or 83)
                    local badge=text(tile,offer and offer.bundle and "BUNDLE" or string.upper(rarity),10,color,true); badge.Position=UDim2.fromOffset(9,8); badge.Size=UDim2.new(1,-18,0,18); badge.ZIndex=3
                    local y=short and 58 or wide and 112 or 90
                    local name=text(tile,offer and offer.name or item.name,wide and 16 or 13,white,true); name.Position=UDim2.fromOffset(8,y); name.Size=UDim2.new(1,-16,0,20)
                    local detail=equipped and "EQUIPPED" or ownedItem and "Owned" or offer and priceText(offer) or item.premium and priceText(Career.offerFor(slot,item.id)) or reason(item)
                    if offer and offer.bundle and not ownedItem then
                        local count=0; for _,pair in ipairs(offer.items) do if Career.canEquip(p,pair[1],pair[2]) then count+=1 end end
                        if count>0 then detail=count.."/"..#offer.items.." owned • "..priceText(offer) end
                    end
                    local desc=text(tile,detail,11,equipped and UI.color.success or (item.premium and gold or muted),false); desc.Position=UDim2.fromOffset(8,y+21); desc.Size=UDim2.new(1,-16,0,17)
                    tile.Activated:Connect(function()
                        if offer and offer.bundle then
                            local names={}; for _,pair in ipairs(offer.items) do table.insert(names,Career.item(pair[1],pair[2]).name) end
                            local fake=table.clone(item); fake.name=offer.name
                            local state=Career.offerOwned(self.snapshot.profile,offer)
                            local action=not state and self.prices[offer.id] and self.prices[offer.id].available and function() buy(offer) end or nil
                            local count=0; for _,pair in ipairs(offer.items) do if Career.canEquip(self.snapshot.profile,pair[1],pair[2]) then count+=1 end end
                            local details=table.concat(names," + ")
                            if count>0 and not state then details=details.." • "..count.."/"..#offer.items.." already owned; full bundle price applies" end
                            preview:show(slot,fake,state,false,details,state and "Owned" or priceText(offer),action)
                        else inspect(slot,item) end
                    end)
                end
            end
        end
    end
    function self:render(reset)
        if not self.snapshot then return end
        local s=self.snapshot; local p=s.profile; local progress=p.progress
        if not progress then return end
        local bits={self.tab,self.slot,self.category,self.filter,self.sort,self.shopSection,tostring(math.floor(parent.AbsoluteSize.X/100)),p.outfit or "original",tostring(s.autoJoin==true),p.best,p.soloBest,p.rounds,p.wins,p.orbs,p.deposits,p.points,p.largest,p.trail,p.title,p.celebration,p.aura,p.deposit or "pulse",progress.xp,tostring(presentation.enabled)}
        for _,offer in ipairs(Career.Offers) do table.insert(bits,tostring(p.premium and p.premium[offer.id]==true)) end
        local arcade=p.arcadeBests or {}
        table.insert(bits,arcade.parkour or 0); table.insert(bits,arcade.sprint or 0)
        if p.season then table.insert(bits,p.season.id); table.insert(bits,p.season.value); table.insert(bits,tostring(p.season.done)) end
        for _,theme in ipairs(Career.Seasons) do table.insert(bits,tostring(p.earned[theme.id]==true)) end
        for _,key in ipairs({"sound","music","motion","minimap","largeText","lowGraphics"}) do table.insert(bits,tostring(p.settings[key])) end
        if self.tab=="Ranks" and s.rankings then
            table.insert(bits,s.rankings.status or "")
            table.insert(bits,s.rankings.week or 0)
            for _,rows in ipairs({s.rankings.global or {},s.rankings.weekly or {}}) do
                for _,r in ipairs(rows) do table.insert(bits,r.id); table.insert(bits,r.name); table.insert(bits,r.score) end
            end
        end
        for _,rows in ipairs({p.daily or {},p.weekly or {}}) do for _,m in ipairs(rows) do table.insert(bits,m.value) end end
        local sig=table.concat(bits,"|")
        status.Text=s.saveStatus
        status.TextColor3=(s.saveStatus=="SAVE RETRY" or s.saveStatus=="UNSAVED" or s.saveStatus=="LOAD UNAVAILABLE") and gold or muted
        title.Text=self.tab=="Locker" and "Cosmetic Locker" or "Runner profile"
        subtitle.Text=self.tab:upper().." / LEVEL "..progress.level
        for name,b in pairs(buttons) do
            b.BackgroundColor3=name==self.tab and UI.color.selected or UI.color.button
            b.TextColor3=name==self.tab and UI.color.cyan or white
        end
        if sig==self.signature then return end
        self.signature=sig
        local old=scroll.CanvasPosition
        for _,child in ipairs(scroll:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
        order=0
        if self.tab=="Career" then
            local f=row(84)
            UI.finish(f,true); UI.edge(f,cyan,.48)
            local title=Career.item("title",p.title)
            local heading=text(f,"LEVEL "..progress.level.."  •  "..(title and title.name or "Rookie"),16,cyan,true)
            heading.Font=UI.font.display; heading.TextSize=19; heading.Position=UDim2.fromOffset(10,5); heading.Size=UDim2.new(1,-20,0,29)
            local xp=text(f,progress.into.." / "..progress.needed.." XP to next level",12,white,false)
            xp.Position=UDim2.fromOffset(10,36); xp.Size=UDim2.new(1,-20,0,20)
            bar(f,progress.into/progress.needed,cyan,66)
            local nextItem=Screen.nextUnlock(p)
            if nextItem then
                local nextCard=row(55)
                local nextHeading=text(nextCard,"NEXT UNLOCK",10,muted,true); nextHeading.Position=UDim2.fromOffset(10,4); nextHeading.Size=UDim2.new(1,-20,0,14)
                local unlock=text(nextCard,nextItem.name.."  •  Level "..nextItem.level,15,gold,true); unlock.Position=UDim2.fromOffset(10,21); unlock.Size=UDim2.new(1,-20,0,27)
            else line("All level-based cosmetics unlocked",gold,true) end
            local repeatRow=row(56)
            local repeatTitle=text(repeatRow,"Repeat matchmaking",14,white,true)
            repeatTitle.Position=UDim2.fromOffset(10,3); repeatTitle.Size=UDim2.new(1,-110,0,24)
            local repeatSub=text(repeatRow,"Rejoin every round • off plays one",11,muted,false)
            repeatSub.Position=UDim2.fromOffset(10,27); repeatSub.Size=UDim2.new(1,-110,0,20)
            local repeating=s.autoJoin==true
            local repeatButton=button(repeatRow,repeating and "ON" or "OFF")
            repeatButton.Position=UDim2.new(1,-94,0,6); repeatButton.Size=UDim2.fromOffset(84,44)
            repeatButton.BackgroundColor3=repeating and UI.color.selected or UI.color.button
            repeatButton.Activated:Connect(function() remote:FireServer("autoJoin",not repeating) end)
            line("PERSONAL RECORDS",cyan,true)
            metrics({{"PERSONAL BEST",p.best,gold},{"RANKED SOLO",p.soloBest}})
            metrics({{"MATCHES",p.rounds},{"WINS",p.wins,UI.color.success}})
            line("ARCADE PERSONAL BESTS",cyan,true)
            local function time(ms) return ms and string.format("%.2fs",ms/1000) or "—" end
            metrics({{"PARKOUR",time(arcade.parkour),cyan},{"ORB SPRINT",time(arcade.sprint),gold}})
            line("LIFETIME TOTALS",cyan,true)
            metrics({{"ORBS",p.orbs},{"DEPOSITS",p.deposits}})
            metrics({{"BANKED",p.points,gold},{"LARGEST HAUL",p.largest}})
            line("XP and unlocks are cosmetic only",muted,false)
            line("SETTINGS • saved to profile",cyan,true)
            for _,setting in ipairs({{"sound","All sound"},{"music","Arena music"},{"motion","Motion & camera"},{"minimap","Arena minimap"},{"largeText","Larger HUD text"},{"lowGraphics","Low graphics mode"}}) do
                local key,name=setting[1],setting[2]
                local f=row(52)
                local caption=text(f,name,13,white,true); caption.Position=UDim2.fromOffset(10,0); caption.Size=UDim2.new(1,-110,1,0)
                local value=p.settings[key]
                local control=button(f,value and "ON" or "OFF"); control.BackgroundColor3=value and UI.color.selected or UI.color.button; control.TextColor3=value and UI.color.cyan or muted; control.Position=UDim2.new(1,-94,0,4); control.Size=UDim2.fromOffset(84,44)
                control.Activated:Connect(function() remote:FireServer("settings",{key=key,value=not value}) end)
            end
        elseif self.tab=="Locker" then
            locker(p)
        elseif self.tab=="Ranks" then
            local ranks=s.rankings or {global={},weekly={},status="Loading rankings"}
            line("SOLO MATCH BESTS",cyan,true)
            line(ranks.status or "Loading rankings",muted,false)
            for _,section in ipairs({{name="ALL-TIME • TOP 10",rows=ranks.global or {}},{name="THIS WEEK • TOP 10",rows=ranks.weekly or {}}}) do
                line(section.name,gold,true)
                if #section.rows==0 then line("No available scores",muted,false) end
                for i,r in ipairs(section.rows) do
                    local f=row(32)
                    local rankRow=UI.scoreRow(f,"Rank entry"); rankRow.Position=UDim2.fromOffset(3,2); rankRow.Size=UDim2.new(1,-6,1,-4)
                    UI.resizeScoreRow(rankRow,28,true,p.settings.largeText)
                    UI.setScoreRow(rankRow,{id=r.id,name=r.name,rank=i,objective=r.score},nil,"solo",true)
                end
            end
            line("Only completed human solo scores",muted,false)
        else
            if p.season then
                local season=p.season; line("SEASON • "..season.name,cyan,true)
                local f=row(70)
                local heading=text(f,season.done and "Season trail unlocked!" or "Unlock seasonal trail",14,season.done and gold or white,true)
                heading.Position=UDim2.fromOffset(10,3); heading.Size=UDim2.new(1,-20,0,23)
                local desc=text(f,season.value.."/"..season.goal.." banked this season",12,muted,false)
                desc.Position=UDim2.fromOffset(10,27); desc.Size=UDim2.new(1,-20,0,20)
                bar(f,season.done and 1 or season.value/season.goal,season.done and gold or cyan,55)
            end
            for _,section in ipairs({{name="DAILY • resets 00:00 UTC",rows=p.daily or {}},{name="WEEKLY • resets Monday UTC",rows=p.weekly or {}}}) do
                line(section.name,cyan,true)
                for _,m in ipairs(section.rows) do
                    local f=row(70)
                    local heading=text(f,m.name..(m.done and "  ✓" or ""),14,m.done and gold or white,true)
                    heading.Position=UDim2.fromOffset(10,3); heading.Size=UDim2.new(1,-20,0,23)
                    local desc=text(f,m.value.."/"..m.goal.."  •  +"..m.xp.." XP"..(m.done and " earned" or ""),12,muted,false)
                    desc.Position=UDim2.fromOffset(10,27); desc.Size=UDim2.new(1,-20,0,20)
                    bar(f,m.value/m.goal,m.done and gold or cyan,55)
                end
            end
            line("COSMETIC COLLECTIONS",cyan,true)
            for _,set in ipairs(Career.collectionRows(p)) do
                local f=row(68)
                local heading=text(f,set.name.."  •  "..set.value.."/"..set.goal,14,set.done and gold or white,true); heading.Position=UDim2.fromOffset(10,3); heading.Size=UDim2.new(1,-20,0,22)
                local desc=text(f,"Reward title: "..set.reward,12,muted,false); desc.Position=UDim2.fromOffset(10,27); desc.Size=UDim2.new(1,-20,0,18)
                bar(f,set.value/set.goal,set.done and gold or cyan,54)
            end
            line("LIFETIME MILESTONES",cyan,true)
            for _,m in ipairs(Career.milestones(p)) do
                local f=row(70)
                local heading=text(f,m.name..(m.done and "  ✓" or ""),14,m.done and gold or white,true)
                heading.Position=UDim2.fromOffset(10,3); heading.Size=UDim2.new(1,-20,0,23)
                local desc=text(f,m.desc.."  •  "..m.value.."/"..m.goal,12,muted,false)
                desc.Position=UDim2.fromOffset(10,27); desc.Size=UDim2.new(1,-20,0,20)
                bar(f,m.value/m.goal,m.done and gold or cyan,55)
            end
        end
        scroll.CanvasPosition=reset and Vector2.zero or old
    end
    function self:update(snapshot)
        self.snapshot=snapshot
        preview:setMotion(snapshot.profile.settings.motion)
        self:render(false)
    end
    return self
end
return Panel
