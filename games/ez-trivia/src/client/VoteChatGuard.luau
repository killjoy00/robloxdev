-- Hide only Roblox's native text-chat UI while the ballot is actually open.
-- Preserve each player's preexisting availability settings; never enable a
-- component that Roblox or the player already disabled.
local StarterGui=game:GetService("StarterGui")
local Chat=game:GetService("TextChatService")
local G={}
local blocked=false
local savedCore=nil
local saved={}
local generation=0
local classes={"ChatWindowConfiguration","ChatInputBarConfiguration","ChannelTabsConfiguration"}
local function apply()
    local ok,enabled=pcall(function() return StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat) end)
    if ok and savedCore==nil then savedCore=enabled end
    if savedCore~=nil then pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,false) end) end
    for _,name in ipairs(classes) do
        local config=Chat:FindFirstChildOfClass(name)
        if config then
            local got,value=pcall(function() return config.Enabled end)
            if got then
                if saved[config]==nil then saved[config]=value end
                pcall(function() config.Enabled=false end)
            end
        end
    end
end
function G.set(value)
    value=value==true
    if value==blocked then return end
    blocked=value;generation+=1
    if value then
        local token=generation
        apply()
        task.spawn(function()
            -- Native chat can initialize shortly after a player joins.
            for _=1,6 do
                task.wait(.25)
                if not blocked or generation~=token then return end
                apply()
            end
        end)
    else
        for config,enabled in pairs(saved) do pcall(function() config.Enabled=enabled end) end
        table.clear(saved)
        if savedCore~=nil then
            local enabled=savedCore
            pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,enabled) end)
            savedCore=nil
        end
    end
end
return G
