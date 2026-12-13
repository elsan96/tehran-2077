-- nc_vehicles: راه‌اندازی، دستور ادمین، رویدادهای ماشین و بازیکن
local V = NcVeh
local C = NcVehConfig
local S = NcVehStore
local T = NcVehT

---------------------------------------------------------------------------
-- نقطه‌ها روی کلاینت (کاردیلر و گاراژ عمومی برای همه)
---------------------------------------------------------------------------

-- کاردیلر و گاراژ عمومی برای همه؛ گاراژ سازمان فقط برای اعضای همان سازمان
local function pointsFor(pid)
    local mine = {}
    for _, kind in ipairs({ "business", "gang" }) do
        local org = V.orgOf(pid, kind)
        if org then mine[org.id] = true end
    end
    local list = {}
    for id, p in pairs(V.points) do
        if p.kind == "dealer" or p.kind == "garage" or (p.kind == "orggarage" and mine[p.ref]) then
            list[#list + 1] = { id = id, kind = p.kind, x = p.pos.x, y = p.pos.y, z = p.pos.z }
        end
        -- نقطه‌ی پارک (E) روی جای خروج گاراژ سازمان، فقط برای اعضا
        if p.kind == "orggarage" and mine[p.ref] and p.spawn then
            list[#list + 1] = { id = "park_" .. id, kind = "park", point = id, x = p.spawn.x, y = p.spawn.y, z = p.spawn.z }
        end
    end
    return list
end

local function pushPoints(target)
    if target == -1 then
        for _, pid in ipairs(Open77.players.all()) do pushPoints(pid) end
        return
    end
    TriggerClientEvent("nc_vehicles:points", target, pointsFor(target))
end
V.pushPoints = pushPoints

RegisterNetEvent("nc_vehicles:clientReady", function()
    local pid = V.toPlayerId(source)
    if pid and V.ready then pushPoints(pid) end
end)

---------------------------------------------------------------------------
-- بوت
---------------------------------------------------------------------------

local function pointFromRow(row)
    local p = { id = row.id, kind = row.kind, ref = row.ref, pos = { x = row.x, y = row.y, z = row.z } }
    if type(row.spawn_x) == "number" then
        p.spawn = { x = row.spawn_x, y = row.spawn_y, z = row.spawn_z, yaw = row.spawn_yaw or 0.0 }
    end
    return p
end

local function boot()
    local ok, err = S.createSchema()
    if not ok then return Open77.log.error("[nc_vehicles] schema failed: " .. tostring(err)) end
    -- ماشین‌هایی که در بوت قبلی بیرون مانده بودند -> پارکینگ پلیس
    S.impoundAllOut(V.now())
    local rows, loadErr = S.loadVehicles()
    if not rows then return Open77.log.error("[nc_vehicles] loading vehicles failed: " .. tostring(loadErr)) end
    local count = 0
    for _, row in ipairs(rows) do
        if row.state == "pending" then
            -- خریدی که پرداختش تمام نشد (مثلا کرش وسط خرید)
            S.delete(row.plate)
        else
            V.vehicles[row.plate] = { plate = row.plate, record = row.record, label = row.label,
                ownerKind = row.owner_kind, ownerId = row.owner_id, minRank = math.tointeger(row.min_rank) or 0, state = row.state }
            count = count + 1
        end
    end
    local pts, ptsErr = S.loadPoints()
    if not pts then return Open77.log.error("[nc_vehicles] loading points failed: " .. tostring(ptsErr)) end
    local pcount = 0
    for _, row in ipairs(pts) do
        V.points[row.id] = pointFromRow(row)
        pcount = pcount + 1
    end
    V.ready = true
    print(T("started", count, pcount))
    pushPoints(-1)
end

AddEventHandler("onResourceStart", function(name)
    if name ~= GetCurrentResourceName() then return end
    V.bootTag = tostring(math.floor((tonumber(Open77.time.unix()) or 0) * 1000))
    math.randomseed(math.floor((tonumber(Open77.time.unix()) or 0) * 1000) % 2147483647)
    local registered, reason = Open77.database.ready(function() CreateThread(boot) end)
    if not registered then Open77.log.error("[nc_vehicles] database unavailable: " .. tostring(reason)) end
end)

-- با توقف ریسورس، ماشین‌های بیرون حذف و به پارکینگ پلیس می‌روند (همان رفتار ری‌استارت)
AddEventHandler("onResourceStop", function(name)
    if name ~= GetCurrentResourceName() then return end
    for _, id in pairs(V.out) do
        V.removing[id] = true
        pcall(Open77.vehicles.remove, id)
    end
end)

---------------------------------------------------------------------------
-- بازیکن
---------------------------------------------------------------------------

AddEventHandler("onPlayerReady", function(playerId)
    local pid = V.toPlayerId(playerId)
    if not pid or not V.ready then return end
    CreateThread(function()
        pushPoints(pid)
        -- قفل ماشین‌های بیرونی که این بازیکن حق سوار شدنشان را دارد
        for plate, id in pairs(V.out) do
            local veh = V.vehicles[plate]
            if veh and V.canUse(pid, veh) then Open77.vehicles.setLockedForPlayer(id, pid, false) end
        end
    end)
end)

AddEventHandler("onPlayerDisconnected", function(playerId)
    local pid = V.toPlayerId(playerId)
    if not pid then return end
    V.subjects[pid] = nil
    if V.sessions then V.sessions[pid] = nil end
end)

-- عضویت سازمان عوض شد: قفل ماشین‌های سازمان برای این نفر دوباره حساب شود
AddEventHandler("nc_orgs:changed", function(playerId)
    local pid = V.toPlayerId(playerId)
    if not pid then return end
    if V.ready then pushPoints(pid) end
    for plate, id in pairs(V.out) do
        local veh = V.vehicles[plate]
        if veh and veh.ownerKind == "org" then
            -- false = برای او باز؛ nil = مثل بقیه (قفل)
            Open77.vehicles.setLockedForPlayer(id, pid, V.canUse(pid, veh) and false or nil)
        end
    end
end)

---------------------------------------------------------------------------
-- ماشینی که بدون پارک حذف شد -> پارکینگ پلیس
---------------------------------------------------------------------------

AddEventHandler("onVehicleRemoved", function(rawId)
    local id = math.tointeger(tonumber(rawId))
    if not id then return end
    if V.removing[id] then
        V.removing[id] = nil
        return
    end
    local plate = V.byId[id]
    if not plate then return end
    V.byId[id], V.out[plate] = nil, nil
    local veh = V.vehicles[plate]
    if not veh then return end
    veh.state = "impound"
    CreateThread(function()
        S.setState(plate, "impound", V.now())
        print(("[nc_vehicles] %s removed without parking -> impound"):format(plate))
        if veh.ownerKind == "player" then
            for _, pid in ipairs(Open77.players.all()) do
                if V.subjectOf(pid) == veh.ownerId then NcVehTell(pid, T("impounded_notice", veh.label, plate)) end
            end
        end
    end)
end)

---------------------------------------------------------------------------
-- /vehadmin (ACL command.vehadmin)
---------------------------------------------------------------------------

local function adminPos(source)
    local p = Open77.players.get(source)
    if type(p) ~= "table" or type(p.position) ~= "table" then return nil end
    return { x = p.position.x, y = p.position.y, z = p.position.z }, tonumber(p.heading) or 0.0
end

local function validId(id)
    return type(id) == "string" and #id <= C.PointIdMaxLength and id:match(C.PointIdPattern) ~= nil
end

local function setPoint(source, id, kind, ref)
    ref = ref or ""
    local pos = adminPos(source)
    if not pos then return NcVehTell(source, T("position_unavailable")) end
    local ok, err = S.upsertPoint(id, kind, ref, pos.x, pos.y, pos.z)
    if not ok then return NcVehTell(source, T("store_error", err)) end
    local p = V.points[id] or { id = id }
    p.kind, p.ref, p.pos = kind, ref, pos
    V.points[id] = p
    pushPoints(-1)
    NcVehTell(source, T("admin_point_set", id, pos.x, pos.y, pos.z))
    V.log("veh_point", source, nil, { id = id, kind = kind })
end

local function setSpawn(source, id)
    local p = V.points[id]
    if not p then return NcVehTell(source, T("admin_point_unknown", id)) end
    local pos, heading = adminPos(source)
    if not pos then return NcVehTell(source, T("position_unavailable")) end
    local ok, err = S.setSpawn(id, pos.x, pos.y, pos.z, heading)
    if not ok then return NcVehTell(source, T("store_error", err)) end
    p.spawn = { x = pos.x, y = pos.y, z = pos.z, yaw = heading }
    pushPoints(-1)
    NcVehTell(source, T("admin_spawn_set", id, pos.x, pos.y, pos.z, heading))
end

RegisterCommand("vehadmin", function(source, args)
    CreateThread(function()
        if source == 0 then
            if string.lower(args[1] or "") ~= "list" then return print(T("run_from_game")) end
        end
        if not V.ready then return NcVehTell(source, T("not_ready")) end
        local a1, a2, a3 = string.lower(args[1] or ""), string.lower(args[2] or ""), args[3] and string.lower(args[3])
        if a1 == "dealer" and a2 == "set" then return setPoint(source, "dealer", "dealer") end
        if a1 == "dealer" and a2 == "spawn" then return setSpawn(source, "dealer") end
        if a1 == "garage" and (a2 == "add" or a2 == "spawn" or a2 == "remove") then
            if not validId(a3) or a3 == "dealer" then return NcVehTell(source, T("admin_bad_id", C.PointIdMaxLength)) end
            if a2 == "add" then return setPoint(source, a3, "garage") end
            if a2 == "spawn" then return setSpawn(source, a3) end
            if not V.points[a3] then return NcVehTell(source, T("admin_point_unknown", a3)) end
            local ok, err = S.deletePoint(a3)
            if not ok then return NcVehTell(source, T("store_error", err)) end
            V.points[a3] = nil
            pushPoints(-1)
            return NcVehTell(source, T("admin_point_removed", a3))
        end
        -- گاراژ سازمان: نقطه‌ی منو و جای خروج، با شناسه‌ی سازمان (nc_orgs)
        if a1 == "orggarage" and (a2 == "set" or a2 == "spawn" or a2 == "remove") then
            local ok, info = pcall(function() return exports.nc_orgs:orgInfo(a3) end)
            if not a3 or not ok or type(info) ~= "table" then return NcVehTell(source, T("admin_org_unknown", tostring(a3))) end
            local id = "org_" .. a3
            if a2 == "set" then return setPoint(source, id, "orggarage", a3) end
            if a2 == "spawn" then return setSpawn(source, id) end
            if not V.points[id] then return NcVehTell(source, T("admin_point_unknown", id)) end
            local removed, err = S.deletePoint(id)
            if not removed then return NcVehTell(source, T("store_error", err)) end
            V.points[id] = nil
            pushPoints(-1)
            return NcVehTell(source, T("admin_point_removed", id))
        end
        if a1 == "list" then
            local any = false
            for id, p in pairs(V.points) do
                any = true
                NcVehTell(source, T("admin_list_line", id, p.kind, p.spawn and T("admin_spawn_yes") or T("admin_spawn_no")))
            end
            if not any then NcVehTell(source, T("admin_list_empty")) end
            return
        end
        NcVehTell(source, T("admin_usage"))
    end)
end, true)

---------------------------------------------------------------------------
-- exports (برای گاراژ سازمان و impound در مرحله‌های بعد)
---------------------------------------------------------------------------

-- ماشین‌های یک مالک: { { plate, label, record, state, minRank }, ... }
exports("vehiclesOf", function(ownerKind, ownerId)
    local list = {}
    for plate, veh in pairs(V.vehicles) do
        if veh.ownerKind == ownerKind and veh.ownerId == ownerId and veh.state ~= "pending" then
            list[#list + 1] = { plate = plate, label = veh.label, record = veh.record, state = veh.state, minRank = veh.minRank }
        end
    end
    return list
end)
