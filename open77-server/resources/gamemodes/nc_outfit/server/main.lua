-- nc_outfit (سرور): اولین بار که یک کاراکتر وارد شهر می‌شود، اسلات‌های خالی را با لباس پیش‌فرض
-- (config.lua) پر می‌کند. فقط سرور تصمیم می‌گیرد؛ کلاینت هیچ نقشی ندارد.
-- بعد از موفقیت، هویت بازیکن در Open77.kvp علامت می‌خورد تا دفعه‌های بعد دست نخورد.

local RESOURCE = GetCurrentResourceName()
local pending = {}   -- requestId -> playerId (snapshot requests we are waiting on)
local busy = {}      -- playerId -> true while one attempt is running
local applied = {}   -- set requestId -> { playerId, items } (waiting for the set to finish)

local function log(text) print(("[%s] %s"):format(RESOURCE, text)) end

-- "OuterChest", "outer_chest" and "AttachmentSlots.Torso"-style names compare the same way
local function norm(name)
    return tostring(name or ""):lower():gsub("[^%a]", "")
end

local function flagKey(playerId)
    local identifier = Open77.players.identifier(playerId)
    return identifier and (OutfitConfig.KvpPrefix .. identifier) or nil
end

local function alreadyGiven(playerId)
    local key = flagKey(playerId)
    return key == nil or Open77.kvp.get(key) ~= nil
end

local function markGiven(playerId)
    local key = flagKey(playerId)
    if key then Open77.kvp.set(key, "1") end
end

local function attempt(playerId)
    if not Open77.players.name(playerId) then return end
    local requestId, reason = Open77.clothing.requestSnapshot(playerId)
    if not requestId then
        log(("snapshot refused for player %d: %s"):format(playerId, tostring(reason)))
        return false
    end
    pending[requestId] = playerId
    return true
end

-- بعد از ورود: چند ثانیه صبر، بعد snapshot؛ اگر رد شد چند بار دوباره
local function schedule(playerId)
    if busy[playerId] or alreadyGiven(playerId) then return end
    busy[playerId] = true
    CreateThread(function()
        Wait(OutfitConfig.DelaySeconds * 1000)
        local tries = 1 + OutfitConfig.Retry.count
        for i = 1, tries do
            if not busy[playerId] then return end -- done (completed handler) or left
            if attempt(playerId) then return end
            if i < tries then Wait(OutfitConfig.Retry.delaySeconds * 1000) end
        end
        busy[playerId] = nil
    end)
end

AddEventHandler("onPlayerReady", function(rawId)
    local playerId = tonumber(rawId)
    if playerId and playerId >= 1 then schedule(playerId) end
end)

-- مثل اتاق پرو: لباس موقت با همان تکه‌ها و بعد برداشتن آن، تا بدن دوباره با لباس ساخته شود.
local function refresh(playerId, items)
    local R = OutfitConfig.Refresh
    if not R.enabled then return end
    local outfit = {}
    for slot, record in pairs(items) do
        local name = R.slots[slot]
        if name then outfit[name] = record end
    end
    if next(outfit) == nil then return end
    CreateThread(function()
        Wait(R.afterSeconds * 1000)
        if not Open77.players.name(playerId) then return end
        local ok, set, why = pcall(function() return exports.open77_appearance:setTemporaryOutfit(playerId, outfit) end)
        if not ok or not set then
            return log(("player %d: refresh refused: %s"):format(playerId, tostring(ok and why or set)))
        end
        Wait(R.holdSeconds * 1000)
        pcall(function() return exports.open77_appearance:clearTemporaryOutfit(playerId) end)
        log(("player %d: body refreshed with the default outfit"):format(playerId))
    end)
end

AddEventHandler("open77:clothing:completed", function(playerId, requestId, operation, accepted, reason, result)
    local done = applied[requestId]
    if done then
        applied[requestId] = nil
        if accepted then refresh(done.playerId, done.items) end
    end
    local owner = pending[requestId]
    if not owner then
        if operation ~= "snapshot" and operation ~= "all" and accepted == false then
            log(("set refused for player %s: %s"):format(tostring(playerId), tostring(reason)))
        end
        return
    end
    pending[requestId] = nil
    busy[owner] = nil
    -- open77_equipment's relay sends requestSnapshot with operation "all"
    -- (the API card example says "snapshot"); accept both.
    if (operation ~= "snapshot" and operation ~= "all") or not accepted or type(result) ~= "table" then
        log(("snapshot failed for player %d: op=%s accepted=%s result=%s reason=%s"):format(
            owner, tostring(operation), tostring(accepted), type(result), tostring(reason)))
        return
    end

    -- what is actually equipped now
    local worn = {}
    local rows = result.rows or result
    for _, row in pairs(rows) do
        if type(row) == "table" and row.equipped and row.slot then worn[norm(row.slot)] = true end
    end
    if worn[norm(OutfitConfig.OutfitSlot)] then
        markGiven(owner)
        return log(("player %d: full outfit already on, nothing added"):format(owner))
    end

    local missing, count = {}, 0
    for slot, record in pairs(OutfitConfig.Default) do
        if not worn[norm(slot)] then
            missing[slot] = record
            count = count + 1
        end
    end
    if count == 0 then
        markGiven(owner)
        return
    end

    local setId, why = Open77.clothing.set(owner, missing)
    if setId then
        markGiven(owner)
        applied[setId] = { playerId = owner, items = missing }
        log(("player %d: default outfit applied to %d empty slot(s)"):format(owner, count))
    else
        log(("player %d: set refused: %s"):format(owner, tostring(why)))
    end
end)

AddEventHandler("onPlayerDisconnected", function(playerId)
    local id = tonumber(playerId)
    if id then busy[id] = nil end
end)
