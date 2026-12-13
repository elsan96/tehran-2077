-- nc_register (کلاینت): صفحه‌ی WebUI فرم ثبت‌نام. فرمان باز شدن از rp_identity می‌آید
-- (nc_register:open) و پاسخ‌ها با nc_register:submit به همان برمی‌گردد. اینجا هیچ تصمیمی گرفته نمی‌شود.
local RESOURCE = "nc_register"
local Cfg = NcRegisterConfig
local L = (NcRegisterLocales or {})[Cfg.Locale] or (NcRegisterLocales or {}).en or {}

local page, pageReady = nil, false
local opened = false
local wantOpen = false   -- فرمان باز شدن قبل از آماده شدن صفحه رسید
local sending = false

local function log(text) print(("[%s] %s"):format(RESOURCE, text)) end

local function send(name, payload)
    if page and pageReady then page:send(name, payload or {}) end
end

-- نوع بدن کاراکتر (male/female) -> m/f، یا nil اگر خوانده نشد
local function sexFromBody()
    local ok, body = pcall(Open77.appearance.captureBody)
    if not ok or type(body) ~= "table" then return nil end
    return Cfg.SexByBody[tostring(body.family or "")]
end

local function show()
    if not page then return log("form page unavailable") end
    if not pageReady then wantOpen = true return end
    if opened then return end
    if not page:setFocus(true, true) then return log("form focus unavailable") end
    opened, sending = true, false
    send("rg:open", {
        ui = L,
        sex = sexFromBody() or "",
        sexChoices = Cfg.SexChoices,
        lifePaths = Cfg.LifePaths,
        name = Cfg.Name,
        age = Cfg.Age,
    })
end

local function hide(outcome)
    wantOpen = false
    if not opened then return end
    opened, sending = false, false
    if page then page:setFocus(false, false) end
    send("rg:close")
    if outcome then TriggerEvent("nc_register:closed", outcome) end
end

-- از rp_identity: فرم را باز کن (اولین بار، یادآوری، /carte، تلاش دوباره)
AddEventHandler("nc_register:open", function()
    SetTimeout(Cfg.OpenDelayMs, show)
end)

-- از rp_identity: سرور فرم را رد کرد؛ فیلدهای ردشده قرمز می‌شوند و فرم باز می‌ماند
AddEventHandler("nc_register:refused", function(fields)
    sending = false
    if opened then send("rg:refused", { fields = fields }) end
end)

-- از rp_identity: ثبت انجام شد
AddEventHandler("nc_register:done", function()
    hide(nil)
end)

-- Escape: فرم بسته می‌شود (rp_identity یک دقیقه بعد یادآوری می‌کند)
AddEventHandler("open77:pauseKey", function()
    if opened then hide("cancelled") end
end)

AddEventHandler("onClientResourceStart", function(name)
    if name ~= GetCurrentResourceName() then return end
    local p = Cfg.Page
    local why
    page, why = Open77.webui.create({ entry = "web/form.html", layer = p.layer, zIndex = p.zIndex,
        width = p.width, height = p.height, fps = p.fps, transparent = true, visible = true })
    if not page then return log("form page unavailable: " .. tostring(why)) end
    page:on("rg:ready", function()
        pageReady = true
        if wantOpen then
            wantOpen = false
            show()
        end
    end)
    page:on("rg:submit", function(v)
        if not opened or sending or type(v) ~= "table" then return end
        sending = true
        TriggerEvent("nc_register:submit", {
            firstName = tostring(v.firstName or ""),
            lastName = tostring(v.lastName or ""),
            birth = tostring(v.birth or ""),
            sex = tostring(v.sex or ""),
            origin = tostring(v.origin or ""),
        })
    end)
    page:on("rg:later", function() hide("cancelled") end)
    page:on("rg:error", function(payload)
        local msg = type(payload) == "table" and tostring(payload.message or "") or ""
        log("form error: " .. msg:sub(1, 500))
    end)
end)

AddEventHandler("onClientResourceStop", function(name)
    if name ~= GetCurrentResourceName() then return end
    if opened and page then page:setFocus(false, false) end
    page, pageReady, opened = nil, false, false
end)
