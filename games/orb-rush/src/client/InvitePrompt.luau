-- Native Roblox friend invites. LaunchData tags which button sent the invite so
-- the server can log where invited friends came from (see JoinSource).
local SocialService=game:GetService("SocialService")
local Players=game:GetService("Players")
local M={}
local busy=false
function M.prompt(button,source,message,idleText)
    if busy then return end
    busy=true
    task.spawn(function()
        local player=Players.LocalPlayer
        local ok,allowed=pcall(function() return SocialService:CanSendGameInviteAsync(player) end)
        local shown=false
        if ok and allowed then
            local options=Instance.new("ExperienceInviteOptions")
            options.PromptMessage=message
            options.LaunchData=source
            shown=pcall(function() SocialService:PromptGameInvite(player,options) end)
        end
        if not shown and button then
            button.Text="Unavailable"
            task.wait(2)
            if button.Parent then button.Text=idleText end
        end
        busy=false
    end)
end
return M
