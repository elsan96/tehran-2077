-- کلاینت nc_orgs: نقطه‌های بیس (E) و پنل باس (WebUI). هیچ تصمیمی اینجا گرفته نمی‌شود.
local Cfg = NcOrgsClient
local page, pageReady = nil, false
local opened = false
local pois = {}          -- [orgId] = handle
local wanted = {}        -- آخرین لیست بیس‌ها از سرور
local pending = nil      -- داده‌ی پنل قبل از آماده شدن صفحه

local function call(resource, name, ...)
    local promise, reason = Open77.exports.call(resource, name, ...)
    if not promise then return nil, reason end
    return promise:await()
end

---------------------------------------------------------------------------
-- نقطه‌های بیس
---------------------------------------------------------------------------

local function removePoi(orgId)
    local handle = pois[orgId]
    if handle then call("open77_worldui", "remove", handle) end
    pois[orgId] = nil
end

local function createPoi(base)
    local p = Cfg.Poi
    local eventName = "nc_orgs:prompt:" .. base.org
    local result, reason = call("open77_worldui", "create", {
        id = "nc_orgs_base_" .. base.org,
        position = { x = base.x, y = base.y, z = base.z },
        radius = p.radius,
        style = p.style,
        maxDistance = p.maxDistance,
        label = p.label[base.kind] or p.label.business,
        description = p.description,
        key = p.key,
        color = p.color[base.kind] or p.color.business,
        promptDistance = p.promptDistance,
        event = eventName,
    })
    if not result or not result.ok then
        print("[nc_orgs] base POI not created: " .. tostring(reason or (result and result.error)))
        return
    end
    pois[base.org] = result.handle
end

-- هر پرامپت یک event جدا دارد؛ handler یک بار برای هر سازمان ثبت می‌شود
local handlers = {}
local function ensureHandler(orgId)
    if handlers[orgId] then return end
    handlers[orgId] = true
    AddEventHandler("nc_orgs:prompt:" .. orgId, function()
        TriggerServerEvent("nc_orgs:openBase", orgId)
    end)
end

local function syncBases(list)
    CreateThread(function()
        local keep = {}
        for _, base in ipairs(list) do keep[base.org] = base end
        for orgId in pairs(pois) do
            if not keep[orgId] then removePoi(orgId) end
        end
        for orgId, base in pairs(keep) do
            local old = wanted[orgId]
            local moved = old and (old.x ~= base.x or old.y ~= base.y or old.z ~= base.z)
            if moved then removePoi(orgId) end
            if not pois[orgId] then
                ensureHandler(orgId)
                createPoi(base)
            end
        end
        wanted = keep
    end)
end

RegisterNetEvent("nc_orgs:bases", function(list)
    if type(list) == "table" then syncBases(list) end
end)

---------------------------------------------------------------------------
-- آیکون بیس بیزینس‌ها روی نقشه (برای همه)
---------------------------------------------------------------------------

local pins = {}        -- [orgId] = { blip, x, y, z, label }
local pinList = {}     -- آخرین لیست از سرور: [orgId] = { org, kind, label, x, y, z }

local function createPin(entry)
    local m = Cfg.MapPin
    local options = {
        position = { x = entry.x, y = entry.y, z = entry.z },
        sprite = m.sprite[entry.kind] or "default",
        title = entry.label,
        description = m.description[entry.kind] or "",
        active = true,
        visibleThroughWalls = false,
    }
    local range = m.range[entry.kind]
    if range and range > 0 then options.range = range end
    local blip, reason
    for _ = 1, m.retry.count do
        blip, reason = Open77.blips.create(options)
        if blip then return blip end
        if reason ~= "blips_backend_unavailable" then break end
        Wait(m.retry.delayMs)
    end
    print("[nc_orgs] map pin not created: " .. tostring(reason))
    return nil
end

local function removePin(orgId)
    local pin = pins[orgId]
    if pin and pin.blip then Open77.blips.remove(pin.blip) end
    pins[orgId] = nil
end

-- همگام‌سازی: حذف قدیمی/جابه‌جاشده، ساخت جدید یا پاک‌شده
local function syncPins()
    for orgId, pin in pairs(pins) do
        local e = pinList[orgId]
        if not e or e.x ~= pin.x or e.y ~= pin.y or e.z ~= pin.z or e.label ~= pin.label then removePin(orgId) end
    end
    for orgId, e in pairs(pinList) do
        local pin = pins[orgId]
        if not pin or Open77.blips.get(pin.blip) == nil then
            local blip = createPin(e)
            if blip then pins[orgId] = { blip = blip, x = e.x, y = e.y, z = e.z, label = e.label } end
        end
    end
end

RegisterNetEvent("nc_orgs:mapPins", function(list)
    if type(list) ~= "table" or not Cfg.MapPin.enabled then return end
    local keep = {}
    for _, e in ipairs(list) do
        if type(e) == "table" and type(e.org) == "string" and Cfg.MapPin.kinds[e.kind] then keep[e.org] = e end
    end
    pinList = keep
    CreateThread(syncPins)
end)

---------------------------------------------------------------------------
-- پنل
---------------------------------------------------------------------------

local function send(name, payload)
    if page and pageReady then page:send(name, payload or {}) end
end

local function closePanel(notifyServer)
    if not opened then return end
    opened = false
    if page then page:setFocus(false, false) end
    send("panel:close")
    if notifyServer then TriggerServerEvent("nc_orgs:panelClosed") end
end

local function showPanel(data)
    if not page then return end
    if not pageReady then pending = data return end
    if not opened then
        local ok = page:setFocus(true, true)
        if not ok then
            print("[nc_orgs] panel focus unavailable")
            return
        end
        opened = true
    end
    send("panel:data", data)
end

RegisterNetEvent("nc_orgs:panel", function(data)
    if type(data) == "table" then showPanel(data) end
end)

RegisterNetEvent("nc_orgs:panelClose", function()
    closePanel(false)
end)

AddEventHandler("open77:pauseKey", function()
    closePanel(true)
end)

AddEventHandler("onClientResourceStart", function(name)
    if name ~= GetCurrentResourceName() then return end
    local p = Cfg.Page
    local why
    page, why = Open77.webui.create({ entry = "web/panel.html", layer = p.layer, zIndex = p.zIndex,
        width = p.width, height = p.height, fps = p.fps, transparent = true, visible = true })
    if not page then
        print("[nc_orgs] panel page unavailable: " .. tostring(why))
    else
        page:on("panel:ready", function()
            pageReady = true
            if pending then
                local data = pending
                pending = nil
                showPanel(data)
            end
        end)
        page:on("panel:close", function() closePanel(true) end)
        -- خطای JS صفحه در لاگ کلاینت
        page:on("panel:error", function(payload)
            local msg = type(payload) == "table" and tostring(payload.message or "") or ""
            print("[nc_orgs] panel error: " .. msg:sub(1, 500))
        end)
        -- هر کار پنل فقط یک درخواست است؛ سرور تصمیم می‌گیرد
        page:on("panel:action", function(payload)
            if type(payload) == "table" and opened then TriggerServerEvent("nc_orgs:action", payload) end
        end)
    end
    TriggerServerEvent("nc_orgs:clientReady")
    -- بلیپ‌هایی که با لود شدن دنیا پاک می‌شوند دوباره ساخته شوند
    if Cfg.MapPin.enabled then
        CreateThread(function()
            while true do
                Wait(Cfg.MapPin.checkEveryMs)
                syncPins()
            end
        end)
    end
end)

AddEventHandler("onClientResourceStop", function(name)
    if name ~= GetCurrentResourceName() then return end
    opened, page, pageReady = false, nil, false
end)
