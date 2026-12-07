-- Keep Roblox's native moderated chat. Only suspend its presentation while
-- an explicitly opened ballot/profile needs exclusive pointer access.
local StarterGui=game:GetService("StarterGui")
local TextChatService=game:GetService("TextChatService")
local C={}
function C.create()
    local self={active=false,saved={},serial=0}
    function self.set(active)
        if active==self.active then return end
        self.active=active; self.serial+=1
        local serial=self.serial
        if active then
            table.clear(self.saved)
            for _,name in ipairs({"ChatWindowConfiguration","ChatInputBarConfiguration"}) do
                local obj=TextChatService:FindFirstChild(name)
                if obj then
                    local ok,old=pcall(function() return obj.Enabled end)
                    if ok then
                        self.saved[obj]=old
                        pcall(function() obj.Enabled=false end)
                    end
                end
            end
            local ok,old=pcall(function() return StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat) end)
            self.core=ok and old or nil
            if ok and old then pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,false) end) end
            -- Core UI may finish initialization after this client has opened.
            task.defer(function()
                if not self.active or self.serial~=serial then return end
                for obj in pairs(self.saved) do pcall(function() obj.Enabled=false end) end
            end)
        else
            for obj,value in pairs(self.saved) do if obj.Parent then pcall(function() obj.Enabled=value end) end end
            if self.core~=nil then pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,self.core) end) end
            table.clear(self.saved); self.core=nil
        end
    end
    return self
end
return C
