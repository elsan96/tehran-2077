-- The client only says "check me"; the server reads the real worn set (snapshot)
-- and fills only the empty slots with the default outfit.

local RESOURCE = GetCurrentResourceName()
local pending = {}   -- requestId -> playerId (snapshot requests we are waiting on)
local hits = {}      -- playerId -> { start, count } for the rate limit

-- "OuterChest", "outer_chest" and "AttachmentSlots.Torso"-style names compare the same way
local function norm(name)
    return tostring(name or ""):lower():gsub("[^%a]", "")
end

local function allowed(playerId)
    local rule = OutfitConfig.RateLimit
    local now = Open77.time.monotonic()
    local h = hits[playerId]
    if not h or now - h.start >= rule.window then
        hits[playerId] = { start = now, count = 1 }
        return true
    end
    if h.count >= rule.max then return false end
    h.count = h.count + 1
    return true
end

RegisterNetEvent("nc_outfit:check", function()
    local playerId = tonumber(source)
    if not playerId or playerId < 1 or not allowed(playerId) then return end
    local requestId, reason = Open77.clothing.requestSnapshot(playerId)
    if not requestId then
        print(("[%s] snapshot refused for player %d: %s"):format(RESOURCE, playerId, tostring(reason)))
        return
    end
    pending[requestId] = playerId
end)

AddEventHandler("open77:clothing:completed", function(playerId, requestId, operation, accepted, reason, result)
    local owner = pending[requestId]
    if not owner then
        if operation ~= "snapshot" and accepted == false then
            print(("[%s] set refused for player %s: %s"):format(RESOURCE, tostring(playerId), tostring(reason)))
        end
        return
    end
    pending[requestId] = nil
    -- open77_equipment's relay sends requestSnapshot with operation "all"
    -- (the API card example says "snapshot"); accept both.
    if (operation ~= "snapshot" and operation ~= "all") or not accepted or type(result) ~= "table" then
        print(("[%s] snapshot failed for player %d: op=%s accepted=%s result=%s reason=%s"):format(
            RESOURCE, owner, tostring(operation), tostring(accepted), type(result), tostring(reason)))
        return
    end

    -- what is actually equipped now
    local worn = {}
    local rows = result.rows or result
    for _, row in pairs(rows) do
        if type(row) == "table" and row.equipped and row.slot then worn[norm(row.slot)] = true end
    end
    if worn[norm(OutfitConfig.OutfitSlot)] then return end  -- a full outfit is on

    local missing, count = {}, 0
    for slot, record in pairs(OutfitConfig.Default) do
        if not worn[norm(slot)] then
            missing[slot] = record
            count = count + 1
        end
    end
    if count == 0 then return end

    local setId, why = Open77.clothing.set(owner, missing)
    if setId then
        print(("[%s] player %d: default outfit applied to %d empty slot(s)"):format(RESOURCE, owner, count))
    else
        print(("[%s] player %d: set refused: %s"):format(RESOURCE, owner, tostring(why)))
    end
end)

AddEventHandler("onPlayerDisconnected", function(playerId)
    local id = tonumber(playerId)
    if id then hits[id] = nil end
end)
