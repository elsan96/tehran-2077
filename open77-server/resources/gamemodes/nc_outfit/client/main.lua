-- The client only tells the server when it's time to check (after the creator closes,
-- or once after spawn if the creator didn't open at all). The server decides.

local CHECK_AFTER_CREATOR_MS = 3000   -- after the creator closes, let the body switch settle
local FIRST_CHECK_MS = 45000          -- if the creator hasn't opened within this time
local creatorSeen = false
local creatorOpen = false

AddEventHandler("open77_creator:visibility", function(open)
    open = open == true
    creatorSeen = creatorSeen or open
    if open == creatorOpen then return end
    creatorOpen = open
    if not open then
        SetTimeout(CHECK_AFTER_CREATOR_MS, function()
            if not creatorOpen then TriggerServerEvent("nc_outfit:check") end
        end)
    end
end)

-- a player who already has a character (no creator): one check after entering
SetTimeout(FIRST_CHECK_MS, function()
    if not creatorSeen and not creatorOpen then TriggerServerEvent("nc_outfit:check") end
end)
