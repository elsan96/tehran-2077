-- کلاینت nc_vehicles: نقطه‌های کاردیلر و گاراژ (E) و پنل WebUI. هیچ تصمیمی اینجا گرفته نمی‌شود.
local Cfg = NcVehClient
local page, pageReady, opened, pending = nil, false, false, nil
local pois, known, handlers, blips = {}, {}, {}, {}

local function call(resource, name, ...)
    local promise, reason = Open77.exports.call(resource, name, ...)
    if not promise then return nil, reason end
    return promise:await()
end

---------------------------------------------------------------------------
-- نقطه‌ها
---------------------------------------------------------------------------

-- بلیپ نقشه برای یک نقطه (اگر سرویس بلیپ هنوز بالا نبود، چند بار دوباره امتحان می‌کند)
local function createBlip(p)
    local b = Cfg.Blip
    if not b or not b.enabled or not b.sprite[p.kind] then return end
    local options = {
        position = { x = p.x, y = p.y, z = p.z },
        sprite = b.sprite[p.kind],
        title = Cfg.Poi.label[p.kind],
        description = Cfg.Poi.description[p.kind] or "",
        active = true,
        visibleThroughWalls = false,
    }
    local range = b.range and b.range[p.kind]
    if range and range > 0 then options.range = range end
    local blip, reason
    for _ = 1, 10 do
        blip, reason = Open77.blips.create(options)
        if blip then blips[p.id] = blip return end
        if reason ~= "blips_backend_unavailable" then break end
        Wait(1000)
    end
    print("[nc_vehicles] blip not created: " .. tostring(reason))
end

local function removePoi(id)
    if pois[id] then call("open77_worldui", "remove", pois[id]) end
    pois[id] = nil
    if blips[id] then Open77.blips.remove(blips[id]) end
    blips[id] = nil
end

local function createPoi(p)
    local c = Cfg.Poi
    local eventName = "nc_vehicles:prompt:" .. p.id
    if not handlers[p.id] then
        handlers[p.id] = true
        -- نقطه‌ی پارک: E مستقیم پارک می‌کند (بدون پنل)؛ بقیه پنل را باز می‌کنند
        if p.kind == "park" then
            AddEventHandler(eventName, function() TriggerServerEvent("nc_vehicles:park", p.point) end)
        else
            AddEventHandler(eventName, function() TriggerServerEvent("nc_vehicles:open", p.id) end)
        end
    end
    local result, reason = call("open77_worldui", "create", {
        id = "nc_veh_" .. p.id,
        position = { x = p.x, y = p.y, z = p.z },
        radius = (c.radiusByKind and c.radiusByKind[p.kind]) or c.radius,
        style = c.style, maxDistance = c.maxDistance,
        label = c.label[p.kind], description = c.description[p.kind],
        key = c.key, color = c.color[p.kind],
        promptDistance = (c.promptDistanceByKind and c.promptDistanceByKind[p.kind]) or c.promptDistance,
        event = eventName,
    })
    if not result or not result.ok then
        print("[nc_vehicles] POI not created: " .. tostring(reason or (result and result.error)))
        return
    end
    pois[p.id] = result.handle
    createBlip(p)
end

RegisterNetEvent("nc_vehicles:points", function(list)
    if type(list) ~= "table" then return end
    CreateThread(function()
        local keep = {}
        for _, p in ipairs(list) do keep[p.id] = p end
        for id in pairs(pois) do
            local old, new = known[id], keep[id]
            if not new or old.x ~= new.x or old.y ~= new.y or old.z ~= new.z then removePoi(id) end
        end
        for id, p in pairs(keep) do
            if not pois[id] then createPoi(p) end
        end
        known = keep
    end)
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
    send("veh:close")
    if notifyServer then TriggerServerEvent("nc_vehicles:panelClosed") end
end

local function showPanel(data)
    if not page then return end
    if not pageReady then pending = data return end
    if not opened then
        if not page:setFocus(true, true) then return print("[nc_vehicles] panel focus unavailable") end
        opened = true
    end
    send("veh:data", data)
end

RegisterNetEvent("nc_vehicles:panel", function(data)
    if type(data) == "table" then showPanel(data) end
end)
RegisterNetEvent("nc_vehicles:panelClose", function() closePanel(false) end)
AddEventHandler("open77:pauseKey", function() closePanel(true) end)

AddEventHandler("onClientResourceStart", function(name)
    if name ~= GetCurrentResourceName() then return end
    local p = Cfg.Page
    local why
    page, why = Open77.webui.create({ entry = "web/panel.html", layer = p.layer, zIndex = p.zIndex,
        width = p.width, height = p.height, fps = p.fps, transparent = true, visible = true })
    if not page then
        print("[nc_vehicles] panel page unavailable: " .. tostring(why))
    else
        page:on("veh:ready", function()
            pageReady = true
            if pending then
                local data = pending
                pending = nil
                showPanel(data)
            end
        end)
        page:on("veh:close", function() closePanel(true) end)
        page:on("veh:action", function(payload)
            if type(payload) == "table" and opened then TriggerServerEvent("nc_vehicles:action", payload) end
        end)
        page:on("veh:error", function(payload)
            local msg = type(payload) == "table" and tostring(payload.message or "") or ""
            print("[nc_vehicles] panel error: " .. msg:sub(1, 500))
        end)
    end
    TriggerServerEvent("nc_vehicles:clientReady")
end)

AddEventHandler("onClientResourceStop", function(name)
    if name ~= GetCurrentResourceName() then return end
    opened, page, pageReady = false, nil, false
end)
