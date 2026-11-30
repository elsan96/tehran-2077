-- کلاینت nc_clothing: نقطه‌ی فروشگاه (E)، اتاق پرو (دوربین، چرخش، زوم، تمرکز)، فهرست لباس‌ها و پنل WebUI.
-- هیچ تصمیمی اینجا گرفته نمی‌شود؛ خرید و پیش‌نمایش با سرور است.
local Cfg = NcClothClient
local F = Cfg.Fitting
local page, pageReady, opened, pending = nil, false, false, nil
local pois, names, lists = {}, {}, {}
local loadToken = 0
local shopsById = {}
for _, s in ipairs(NcClothShops or {}) do shopsById[s.id] = s end

local function call(resource, name, ...)
    local promise, reason = Open77.exports.call(resource, name, ...)
    if not promise then return nil, reason end
    return promise:await()
end

local function send(name, payload)
    if page and pageReady then page:send(name, payload or {}) end
end

local function hidden(record)
    for _, pattern in ipairs(Cfg.Hidden) do
        if record:match(pattern) then return true end
    end
    return false
end

-- اسم لباس به زبان خود بازی (از TweakDB)؛ اگر نبود، اسم رکورد
local function nameOf(record)
    if names[record] then return names[record] end
    local info = Open77.data.item(record)
    local name = type(info) == "table" and info.displayName or nil
    if type(name) ~= "string" or name == "" or name:match("^LocKey") then
        name = record:gsub("^Items%.", ""):gsub("_", " ")
    end
    names[record] = name
    return name
end

---------------------------------------------------------------------------
-- اتاق پرو: دوربین اسکریپتی دور مانکن بازیکن
---------------------------------------------------------------------------

local fit = {
    active = false, cam = nil, anchor = nil,
    yaw = 0.0, zoom = 1.0, focus = F.defaultFocus,
    cur = nil,   -- { yaw, dist, height, fov } فعلی (نرم‌شده)
}

local function feet()
    local a, b, c = Open77.character.position()
    if type(a) == "table" then return { x = a.x, y = a.y, z = a.z } end
    if type(a) == "number" then return { x = a, y = b, z = c } end
    return nil
end

local function target()
    local f = F.focus[fit.focus] or F.focus[F.defaultFocus]
    return { yaw = fit.yaw, dist = f.dist * fit.zoom, height = f.height, fov = f.fov }
end

-- مکان دوربین و نقطه‌ی نگاه از زاویه، فاصله و ارتفاع (جلو در REDengine: yaw 0 = +Y)
local function pose(v)
    local a = fit.anchor
    local r = math.rad(v.yaw)
    local dx, dy = -math.sin(r), math.cos(r)       -- از شخصیت به سمت دوربین
    local rx, ry = -dy, dx                         -- راست تصویر از دید دوربین
    local side = F.side * v.dist
    local look = { x = a.x + rx * side, y = a.y + ry * side, z = a.z + v.height }
    local pos = { x = look.x + dx * v.dist, y = look.y + dy * v.dist, z = look.z + F.lift }
    return pos, look
end

local function applyPose(v)
    local pos, look = pose(v)
    Open77.camera.setTransform(fit.cam, { position = pos, fov = v.fov })
    Open77.camera.lookAt(fit.cam, look)
end

---------------------------------------------------------------------------
-- مانکن: کپی محلی بدن بازیکن (با سر و لباس) که دوربین دورش می‌چرخد.
-- بدن خود بازیکن روی صفحه‌ی خودش پنهان می‌شود؛ سوم‌شخص لازم نیست.
---------------------------------------------------------------------------

local SLOTS = { "Head", "Face", "InnerChest", "OuterChest", "Legs", "Feet", "Outfit" }

-- لباس تن فعلی (بدون اسلحه)
local function wornNow()
    local worn = Open77.equipment.registry()
    local out = {}
    if type(worn) ~= "table" then return out end
    for slot, record in pairs(worn) do
        if slot ~= "WeaponRight" and type(record) == "string" then out[slot] = record end
    end
    return out
end

-- لباس مانکن = لباس پایه + پیش‌نمایش سرور (false = آن اسلات خالی)
local function equipmentFor(preview)
    local eq = {}
    for slot, record in pairs(fit.base or {}) do eq[slot] = record end
    for _, p in ipairs(preview or {}) do
        if type(p) == "table" and type(p.slot) == "string" then
            eq[p.slot] = type(p.record) == "string" and p.record or nil
        end
    end
    return eq
end

local function sameEquipment(a, b)
    for _, slot in ipairs(SLOTS) do
        if (a and a[slot]) ~= (b and b[slot]) then return false end
    end
    return true
end

local function removeMannequin(handle)
    if handle then Open77.puppets.removeLocal(handle) end
end

-- مانکن تازه می‌سازد و وقتی آماده شد، قبلی را برمی‌دارد (بدون چشمک زدن)
local function showMannequin(equipment)
    if not fit.active or not fit.body then return end
    fit.seq = (fit.seq or 0) + 1
    local seq = fit.seq
    fit.wanted = equipment
    local handle, why = Open77.puppets.createLocal({
        body = fit.body, equipment = equipment,
        position = fit.anchor, yaw = fit.facing,
    })
    if not handle then
        print("[nc_clothing] mannequin not created: " .. tostring(why))
        return
    end
    CreateThread(function()
        for _ = 1, math.ceil(F.mannequinTimeoutMs / 50) do
            local state, reason = Open77.puppets.getLocal(handle)
            if not state or state.status == "failed" then
                print("[nc_clothing] mannequin failed: " .. tostring(reason or (state and state.reason)))
                return removeMannequin(handle)
            end
            if state.ready then break end
            Wait(50)
        end
        -- بسته شد یا یک مانکن جدیدتر خواسته شد
        if not fit.active or seq ~= fit.seq then return removeMannequin(handle) end
        local old = fit.mannequin
        fit.mannequin, fit.shown = handle, equipment
        removeMannequin(old)
    end)
end

-- از showPanel: پیش‌نمایش یا لباس پوشیده‌شده‌ی جدید روی مانکن
local function updateMannequin(data)
    if not fit.active then return end
    if type(data.applied) == "table" then
        for slot, record in pairs(data.applied) do
            fit.base[slot] = type(record) == "string" and record or nil
        end
    end
    local eq = equipmentFor(data.preview)
    if not sameEquipment(eq, fit.wanted) then showMannequin(eq) end
end

local function stopFitting()
    if not fit.active and not fit.cam then return end
    fit.active = false
    fit.seq = (fit.seq or 0) + 1
    if fit.cam then
        Open77.camera.deactivate({ blendMs = F.blendOutMs })
        Open77.camera.destroy(fit.cam)
        fit.cam = nil
    end
    removeMannequin(fit.mannequin)
    fit.mannequin, fit.wanted, fit.shown = nil, nil, nil
    Open77.players.setLocalPuppetVisible(true)
    Open77.character.setFrozen(false)
end

local function startFitting(data)
    if fit.active then return end
    local shop = shopsById[data.shopId]
    local here = feet()
    if not here then return end
    fit.anchor = here
    fit.facing = ((shop and shop.yaw) or 0.0) + F.frontOffset
    fit.yaw = fit.facing
    fit.zoom, fit.focus = 1.0, F.defaultFocus
    fit.cur = target()
    fit.base = wornNow()
    fit.wanted = nil
    local body, bodyWhy = Open77.appearance.captureBody()
    fit.body = type(body) == "table" and body or nil
    if not fit.body then print("[nc_clothing] body capture failed, no mannequin: " .. tostring(bodyWhy)) end
    fit.active = true

    Open77.character.setFrozen(true)
    if fit.body then
        Open77.players.setLocalPuppetVisible(false)
        showMannequin(equipmentFor(data.preview))
    end

    local pos, look = pose(fit.cur)
    local cam, why = Open77.camera.create({ position = pos, lookAt = look, fov = fit.cur.fov })
    if not cam then
        print("[nc_clothing] fitting camera not created: " .. tostring(why))
        return stopFitting()
    end
    fit.cam = cam
    local ok, reason
    for _ = 1, F.tries do
        ok, reason = Open77.camera.activate(cam, { blendMs = F.blendInMs })
        if ok or reason ~= "camera_unavailable" then break end
        Wait(100)
    end
    if not ok then
        print("[nc_clothing] fitting camera refused: " .. tostring(reason))
        return stopFitting()
    end

    -- حرکت نرم به سمت هدف
    CreateThread(function()
        while fit.active and fit.cam == cam do
            local t, c = target(), fit.cur
            local k = F.smooth
            local dyaw = ((t.yaw - c.yaw + 540.0) % 360.0) - 180.0
            local moving = math.abs(dyaw) > 0.05 or math.abs(t.dist - c.dist) > 0.002
                or math.abs(t.height - c.height) > 0.002 or math.abs(t.fov - c.fov) > 0.05
            if moving then
                c.yaw = c.yaw + dyaw * k
                c.dist = c.dist + (t.dist - c.dist) * k
                c.height = c.height + (t.height - c.height) * k
                c.fov = c.fov + (t.fov - c.fov) * k
                applyPose(c)
            end
            Wait(F.tickMs)
        end
    end)
end

-- فرمان دوربین از صفحه: { yaw = درجه، zoom = +1/-1، focus = "face" ... }
local function cameraInput(p)
    if not fit.active then return end
    local yaw = tonumber(p.yaw)
    if yaw and yaw == yaw and math.abs(yaw) <= 360 then fit.yaw = (fit.yaw + yaw) % 360.0 end
    local zoom = tonumber(p.zoom)
    if zoom and zoom == zoom then
        local z = F.zoom
        fit.zoom = math.max(z.min, math.min(z.max, fit.zoom + (zoom > 0 and -z.step or z.step)))
    end
    if type(p.focus) == "string" and F.focus[p.focus] then
        fit.focus = p.focus
        fit.zoom = 1.0
    end
end

---------------------------------------------------------------------------
-- نقطه‌های فروشگاه
---------------------------------------------------------------------------

local function createPoi(shop)
    local c = Cfg.Poi
    local eventName = "nc_clothing:prompt:" .. shop.id
    AddEventHandler(eventName, function() TriggerServerEvent("nc_clothing:open", shop.id) end)
    local result, reason
    for _ = 1, Cfg.Retry.count do
        result, reason = call("open77_worldui", "create", {
            id = "nc_cloth_" .. shop.id,
            position = { x = shop.x, y = shop.y, z = shop.z },
            radius = c.radius, style = c.style, maxDistance = c.maxDistance,
            label = c.label, description = c.description,
            key = c.key, color = c.color, promptDistance = c.promptDistance,
            event = eventName,
        })
        if result and result.ok then
            pois[shop.id] = result.handle
            return
        end
        Wait(Cfg.Retry.delayMs)
    end
    print("[nc_clothing] POI not created: " .. tostring(reason or (result and result.error)))
end

---------------------------------------------------------------------------
-- فهرست لباس‌های یک اسلات برای بدن فعلی (کش می‌شود؛ مرتب‌سازی در صفحه)
---------------------------------------------------------------------------

local function loadSlot(slot)
    local family = Open77.equipment.family()
    local key = tostring(family) .. ":" .. slot
    if lists[key] then return lists[key] end
    local records, offset, size = {}, 0, Cfg.Catalog.pageSize
    while true do
        local rows, why = Open77.equipment.records({ slot = slot, family = family, limit = size, offset = offset })
        if not rows then
            print("[nc_clothing] catalogue unavailable: " .. tostring(why))
            return nil
        end
        for _, row in ipairs(rows) do
            if type(row) == "table" and type(row.record) == "string" and not row.nonvisual and not hidden(row.record) then
                records[#records + 1] = row.record
            end
        end
        offset = offset + #rows
        if #rows < size then break end
        Wait(0)
    end
    local items = {}
    for i, record in ipairs(records) do
        items[i] = { r = record, n = nameOf(record) }
        if i % Cfg.Catalog.batch == 0 then Wait(0) end
    end
    lists[key] = items
    return items
end

-- ارسال بسته‌بسته به صفحه
local function sendBatches(eventName, items, extra, token)
    local batch = Cfg.Catalog.batch
    local total = #items
    if total == 0 then
        local payload = { items = {}, first = true, done = true }
        for k, v in pairs(extra) do payload[k] = v end
        return send(eventName, payload)
    end
    for i = 1, total, batch do
        if token and token ~= loadToken then return end
        local chunk = {}
        for j = i, math.min(i + batch - 1, total) do chunk[#chunk + 1] = items[j] end
        local payload = { items = chunk, first = i == 1, done = i + batch > total }
        for k, v in pairs(extra) do payload[k] = v end
        send(eventName, payload)
        Wait(0)
    end
end

---------------------------------------------------------------------------
-- پنل
---------------------------------------------------------------------------

local function closePanel(notifyServer)
    if not opened then return end
    opened = false
    loadToken = loadToken + 1
    if page then page:setFocus(false, false) end
    send("cl:close")
    stopFitting()
    if notifyServer then TriggerServerEvent("nc_clothing:panelClosed") end
end

local function showPanel(data)
    if not page then return end
    if not pageReady then pending = data return end
    local first = not opened
    if first then
        if not page:setFocus(true, true) then return print("[nc_clothing] panel focus unavailable") end
        opened = true
    end
    -- اسم لباس‌ها را خود کلاینت اضافه می‌کند (سرور فقط رکورد می‌فرستد)
    local ownedList = {}
    for i, o in ipairs(data.owned or {}) do
        if type(o) == "table" and type(o.record) == "string" then
            ownedList[#ownedList + 1] = { r = o.record, s = o.slot, n = nameOf(o.record) }
        end
        if i % Cfg.Catalog.batch == 0 then Wait(0) end
    end
    data.owned = nil
    for _, p in ipairs(data.preview or {}) do
        if type(p) == "table" and type(p.record) == "string" then p.name = nameOf(p.record) end
    end
    send("cl:data", data)
    sendBatches("cl:owned", ownedList, {})
    if first then startFitting(data) else updateMannequin(data) end
end

RegisterNetEvent("nc_clothing:panel", function(data)
    if type(data) == "table" then CreateThread(function() showPanel(data) end) end
end)
RegisterNetEvent("nc_clothing:panelClose", function() closePanel(false) end)
AddEventHandler("open77:pauseKey", function() closePanel(true) end)

AddEventHandler("onClientResourceStart", function(name)
    if name ~= GetCurrentResourceName() then return end
    local p = Cfg.Page
    local why
    page, why = Open77.webui.create({ entry = "web/panel.html", layer = p.layer, zIndex = p.zIndex,
        width = p.width, height = p.height, fps = p.fps, transparent = true, visible = true })
    if not page then
        print("[nc_clothing] panel page unavailable: " .. tostring(why))
    else
        page:on("cl:ready", function()
            pageReady = true
            if pending then
                local data = pending
                pending = nil
                CreateThread(function() showPanel(data) end)
            end
        end)
        page:on("cl:close", function() closePanel(true) end)
        page:on("cl:category", function(payload)
            if not opened or type(payload) ~= "table" or type(payload.slot) ~= "string" then return end
            loadToken = loadToken + 1
            local token, slot = loadToken, payload.slot
            CreateThread(function()
                local items = loadSlot(slot)
                if token ~= loadToken or not opened then return end
                sendBatches("cl:items", items or {}, { slot = slot }, token)
            end)
        end)
        page:on("cl:cam", function(payload)
            if opened and type(payload) == "table" then cameraInput(payload) end
        end)
        page:on("cl:action", function(payload)
            if type(payload) == "table" and opened then TriggerServerEvent("nc_clothing:action", payload) end
        end)
        page:on("cl:error", function(payload)
            local msg = type(payload) == "table" and tostring(payload.message or "") or ""
            print("[nc_clothing] panel error: " .. msg:sub(1, 500))
        end)
    end
    for _, shop in ipairs(NcClothShops or {}) do
        if type(shop.id) == "string" and (shop.x ~= 0 or shop.y ~= 0) then
            CreateThread(function() createPoi(shop) end)
        end
    end
end)

AddEventHandler("onClientResourceStop", function(name)
    if name ~= GetCurrentResourceName() then return end
    pois, opened, page, pageReady = {}, false, nil, false
end)
