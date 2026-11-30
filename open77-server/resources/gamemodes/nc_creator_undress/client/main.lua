-- Undress the character while the creator is open; restore when it closes.
-- Only the local worn set changes; no item is deleted from the inventory.

local RESOURCE = GetCurrentResourceName()
local creatorOpen = false
local saved = nil        -- the worn set before the creator opened

local function emptySlots()
    local slots = {}
    for _, name in ipairs(UndressConfig.Slots) do slots[name] = false end
    if UndressConfig.ClearUnderwear then
        for _, name in ipairs(UndressConfig.UnderwearSlots) do slots[name] = false end
    end
    return slots
end

local function undress()
    if not creatorOpen then return end
    local ok, reason = Open77.equipment.apply(emptySlots(), { replace = false })
    if not ok then print(("[%s] undress refused: %s"):format(RESOURCE, tostring(reason))) end
end

-- after each body switch the clothes come back on the new body
local function undressSoon()
    for _, delay in ipairs(UndressConfig.ReclearDelaysMs) do
        SetTimeout(delay, undress)
    end
end

local function restore()
    if not saved or not UndressConfig.RestoreClothes then saved = nil return end
    local outfit = saved
    saved = nil
    SetTimeout(UndressConfig.RestoreDelayMs, function()
        if creatorOpen then return end   -- it opened again in the meantime
        local ok, reason = Open77.equipment.apply(outfit, { replace = false })
        if not ok then print(("[%s] restore refused: %s"):format(RESOURCE, tostring(reason))) end
    end)
end

AddEventHandler("open77_creator:visibility", function(open)
    open = open == true
    if open == creatorOpen then return end
    creatorOpen = open
    if open then
        local current = Open77.equipment.registry()
        if current and not saved then saved = current end
        undress()
        undressSoon()
    else
        restore()
    end
end)

AddEventHandler("open77:body:changed", function(event)
    if not creatorOpen then return end
    event = tostring(event or "")
    if event == "switched" or event == "redressed" then undressSoon() end
end)
