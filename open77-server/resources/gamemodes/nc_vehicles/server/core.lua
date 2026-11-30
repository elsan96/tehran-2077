-- هسته‌ی nc_vehicles: وضعیت در حافظه، ابزارها، پول، بیرون آوردن و پارک
NcVehLocales = NcVehLocales or {}
NcVeh = {
    vehicles = {},   -- [plate] = { plate, record, label, ownerKind, ownerId, minRank, state }
    out = {},        -- [plate] = vehicleId (ماشین‌های بیرون در همین بوت)
    byId = {},       -- [vehicleId] = plate
    removing = {},   -- [vehicleId] = true (حذف توسط خودمان، impound نشود)
    points = {},     -- [id] = { id, kind, ref, pos = {x,y,z}, spawn = {x,y,z,yaw}|nil }
    subjects = {},   -- [playerId] = subject
    ready = false,
    bootTag = "0",
    seq = 0,
}
local V = NcVeh
local C = NcVehConfig
local S = NcVehStore

function NcVehT(key, ...)
    local active = NcVehLocales[C.Locale] or {}
    local fallback = NcVehLocales[C.FallbackLocale] or {}
    local text = active[key] or fallback[key] or key
    if select("#", ...) > 0 then
        local ok, formatted = pcall(string.format, text, ...)
        if ok then return formatted end
    end
    return text
end
local T = NcVehT

function NcVehMoney(amount)
    local ok, text = pcall(function() return exports.nc_core:money(amount) end)
    if ok and type(text) == "string" then return text end
    return "€$" .. tostring(math.floor(tonumber(amount) or 0))
end

function NcVehTell(playerId, text)
    if type(playerId) ~= "number" or playerId < 1 then return print("[nc_vehicles] " .. text) end
    Open77.chat.send(playerId, { author = C.ChatAuthor, text = text, color = C.ChatColor })
end

function V.now() return math.floor(tonumber(Open77.time.unix()) or 0) end

function V.log(kind, playerId, amount, data)
    pcall(function() exports.nc_core:log(kind, playerId, amount, data) end)
end

function V.allowed(playerId, action)
    local rule = C.RateLimits[action]
    if not rule then return true end
    local ok, result = pcall(function() return exports.nc_core:ratelimit(playerId, action, rule.max, rule.window) end)
    if not ok then return true end
    return result == true
end

function V.toPlayerId(value)
    local n = tonumber(value)
    if not n or n < 1 or n % 1 ~= 0 or n > 2147483647 then return nil end
    return math.floor(n)
end

function V.subjectOf(playerId)
    if V.subjects[playerId] then return V.subjects[playerId] end
    local p = C.Subject or {}
    local api = Open77.exports
    local key
    if type(p.resource) == "string" and type(api) == "table" and type(api.callSync) == "function" then
        local ok, k = pcall(api.callSync, p.resource, p.export or "subjectOf", playerId)
        if ok and type(k) == "string" and k ~= "" and #k <= 64 then key = k end
    end
    if not key then
        local k = Open77.players.identifier(playerId)
        if type(k) == "string" and k ~= "" and #k <= 64 and not k:match("^session") then key = k end
    end
    V.subjects[playerId] = key
    return key
end

-- سازمان بازیکن از nc_orgs: { id, label, rank, isOwner, society } | nil
function V.orgOf(playerId, kind)
    local ok, info = pcall(function() return exports.nc_orgs:getOrg(playerId, kind) end)
    if ok and type(info) == "table" then return info end
    return nil
end

function V.economy(name, spec)
    local pending, why = Open77.exports.call("rp_economy", name, spec)
    if not pending then return nil, why end
    local ok, receipt, reason = pcall(pending.await, pending)
    if not ok then return nil, tostring(receipt) end
    return receipt, reason
end

function V.nextOpId(kind, subject)
    V.seq = V.seq + 1
    local tail = tostring(subject or "x"):gsub("[^%w_.:@-]", ""):sub(1, 40)
    return ("nc_veh.%s.%s.%d.%s"):format(kind, V.bootTag, V.seq, tail)
end

function V.moneyError(reason)
    if reason == "insufficient_funds" then return T("money_insufficient") end
    return T("money_failed", tostring(reason))
end

-- فاصله‌ی بازیکن تا یک نقطه
function V.nearPoint(playerId, point, reach)
    if not point then return false end
    local metres = Open77.players.distance(playerId, point.pos)
    return metres ~= nil and metres <= reach
end

function V.randomPlate()
    local p = C.Plate
    local out = {}
    for i = 1, p.length do
        local n = math.random(1, #p.alphabet)
        out[i] = p.alphabet:sub(n, n)
    end
    return p.prefix .. "-" .. table.concat(out)
end

---------------------------------------------------------------------------
-- قفل: ماشین برای همه قفل، برای کسانی که حق دارند باز
---------------------------------------------------------------------------

-- چه کسی می‌تواند سوار شود؟ شخصی: صاحب؛ سازمان: عضو با رتبه‌ی کافی
function V.canUse(playerId, veh)
    if veh.ownerKind == "player" then
        return V.subjectOf(playerId) == veh.ownerId
    end
    local ok, allowed = pcall(function() return exports.nc_orgs:hasRank(playerId, veh.ownerId, veh.minRank or 0) end)
    return ok and allowed == true
end

function V.applyLocks(plate)
    local id = V.out[plate]
    local veh = V.vehicles[plate]
    if not id or not veh then return end
    Open77.vehicles.setLockedForAll(id, true)
    for _, pid in ipairs(Open77.players.all()) do
        if V.canUse(pid, veh) then Open77.vehicles.setLockedForPlayer(id, pid, false) end
    end
end

---------------------------------------------------------------------------
-- بیرون آوردن و پارک
---------------------------------------------------------------------------

function V.spawnAt(playerId, veh, point)
    local spot = point.spawn
    if not spot then return false, T("spawn_no_point") end
    -- جای خروج خالی باشد
    for _, entry in ipairs(Open77.vehicles.all() or {}) do
        local car = Open77.vehicles.get(entry.id)
        if car and car.position then
            local dx, dy, dz = car.position.x - spot.x, car.position.y - spot.y, car.position.z - spot.z
            if dx * dx + dy * dy + dz * dz < C.Reach.spawnClear * C.Reach.spawnClear then
                return false, T("spawn_blocked")
            end
        end
    end
    local propsJson = S.props(veh.plate)
    local id, why = Open77.vehicles.create({
        record = veh.record,
        position = { x = spot.x, y = spot.y, z = spot.z },
        yaw = spot.yaw or 0.0,
        persistent = true,
    })
    if not id then return false, T("spawn_failed", tostring(why)) end
    if type(propsJson) == "string" and propsJson ~= "" then
        local ok, props = pcall(json.decode, propsJson)
        if ok and type(props) == "table" then
            local applied, reason = Open77.vehicles.setProperties(id, props, { ignoreUnsupported = true })
            if not applied then print(("[nc_vehicles] %s props not applied: %s"):format(veh.plate, tostring(reason))) end
        end
    end
    local saved, err = S.setState(veh.plate, "out", V.now())
    if not saved then
        V.removing[id] = true
        Open77.vehicles.remove(id)
        return false, T("store_error", err)
    end
    veh.state = "out"
    V.out[veh.plate] = id
    V.byId[id] = veh.plate
    V.applyLocks(veh.plate)
    V.log("veh_out", playerId, nil, { plate = veh.plate, point = point.id })
    print(("[nc_vehicles] %s out as vehicle %d (player %d)"):format(veh.plate, id, playerId))
    return true, T("taken_out", veh.label, veh.plate)
end

-- ماشین‌های بیرونِ قابل پارک نزدیک نقطه (خالی)
function V.storableNear(playerId, point, filter)
    for plate, id in pairs(V.out) do
        local veh = V.vehicles[plate]
        if veh and filter(veh) then
            local car = Open77.vehicles.get(id)
            if car and car.position then
                local metres = Open77.players.distance(car.position, point.pos)
                if metres and metres <= C.Reach.store then return veh, id, car end
            end
        end
    end
    return nil
end

function V.store(playerId, veh, id, car)
    if car.occupants and next(car.occupants) ~= nil then return false, T("store_occupied") end
    local props = Open77.vehicles.getProperties(id)
    local encoded = type(props) == "table" and json.encode(props) or nil
    local saved, err = S.storeWithProps(veh.plate, encoded or "", V.now())
    if not saved then return false, T("store_error", err) end
    V.removing[id] = true
    Open77.vehicles.remove(id)
    V.out[veh.plate], V.byId[id] = nil, nil
    veh.state = "stored"
    V.log("veh_store", playerId, nil, { plate = veh.plate })
    return true, T("stored", veh.label, veh.plate)
end
