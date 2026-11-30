-- کلاینت nc_altguard
-- مشکل: ALT منوی open77_contextmenu را باز می‌کند و موس را از دوربین می‌گیرد. اگر بازیکن ALT+Tab بزند،
-- پلتفرم focus آن منو را «معلق» می‌کند و وقتی بازی دوباره جلو می‌آید خودش برش می‌گرداند؛ منو بسته
-- و نامرئی است ولی موس هنوز دست اوست، پس دوربین نمی‌چرخد.
-- راه‌حل: بعد از برگشتن به پنجره‌ی بازی (اگر ALT پایین نیست) export عمومی close منو را صدا می‌زنیم.
-- close فقط focus و کنترل‌های خود منو را آزاد می‌کند و به صفحه‌های دیگر کاری ندارد.
local Cfg = NcAltGuardConfig
local RESOURCE = GetCurrentResourceName()
local L = NcAltGuardLocales[Cfg.Locale] or NcAltGuardLocales.en

local function log(fmt, ...)
    print(("[%s] "):format(RESOURCE) .. fmt:format(...))
end

local function chat(text)
    TriggerEvent("chat:addMessage", { author = L.author, text = text })
end

local function menuRunning()
    return GetResourceState(Cfg.MenuResource) == "running"
end

-- کلید فعلی منو (اگر بازیکن آن را عوض کرده باشد)
local function menuKey()
    local ok, list = pcall(Open77.input.mappings)
    if ok and type(list) == "table" then
        for _, m in ipairs(list) do
            if m.resource == Cfg.MenuResource and m.id == Cfg.MenuMappingId and type(m.key) == "string" then
                return m.key
            end
        end
    end
    return Cfg.FallbackKey
end

-- export منو را صدا می‌زند و جوابش را برمی‌گرداند (باید داخل thread باشد)
local function callMenu(name, ...)
    if not menuRunning() then return nil, "not_running" end
    local promise, reason = Open77.exports.call(Cfg.MenuResource, name, ...)
    if not promise then return nil, reason end
    return promise:await()
end

-- موس را از منوی ALT پس می‌گیرد. وقتی ALT پایین است (بازیکن واقعاً منو را می‌خواهد) کاری نمی‌کند.
local function release(reason, force)
    if not force and Open77.input.isDown(menuKey()) then return false end
    local ok, err = callMenu("close")
    if not ok then
        log("close failed (%s): %s", reason, tostring(err))
        return false, err
    end
    log("released (%s)", reason)
    return true
end

-- خاموش کردن کامل منوی ALT (اگر در config خواسته شده)
local function applyDisable()
    if not Cfg.DisableAltMenu then return end
    CreateThread(function()
        local ok, err = callMenu("setTargetingEnabled", false)
        if ok then log("ALT menu disabled by config") else log("cannot disable ALT menu: %s", tostring(err)) end
    end)
end

-- برگشتن به پنجره‌ی بازی را تشخیص می‌دهد
local function watchWindow()
    CreateThread(function()
        local away = false
        while true do
            local cursor, why = Open77.input.cursor()
            if not cursor and why == "game_not_focused" then
                away = true
            elseif cursor and away then
                away = false
                for _, delay in ipairs(Cfg.ReleaseAfterReturnMs) do
                    CreateThread(function()
                        Wait(delay)
                        release("window_returned+" .. delay)
                    end)
                end
            end
            Wait(Cfg.PollMs)
        end
    end)
end

-- دستور دستی: /camfix
RegisterCommand(Cfg.Command, function()
    CreateThread(function()
        local ok, err = release("command", true)
        if ok then chat(L.fixed) else chat(L.menu_unavailable:format(tostring(err))) end
    end)
end, false)

AddEventHandler("onClientResourceStart", function(name)
    if name == RESOURCE then
        applyDisable()
        watchWindow()
        log("ready (disableAltMenu=%s)", tostring(Cfg.DisableAltMenu))
    elseif name == Cfg.MenuResource then
        applyDisable() -- منو جدا ری‌استارت شد: تنظیم قبلی پاک شده
    end
end)
