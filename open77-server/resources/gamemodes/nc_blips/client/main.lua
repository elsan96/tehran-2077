-- کلاینت nc_blips: برای هر مکان config یک بلیپ با آیکون خود بازی می‌سازد. با توقف ریسورس، پلتفرم بلیپ‌ها را پاک می‌کند.
local Cfg = NcBlipsConfig
local RESOURCE = GetCurrentResourceName()
local blips = {}
local warned = {}

local function log(fmt, ...)
    print(("[%s] "):format(RESOURCE) .. fmt:format(...))
end

local function texts()
    return NcBlipsLocales[Cfg.Locale] or NcBlipsLocales.en or {}
end

local function valid(place)
    return type(place.x) == "number" and type(place.y) == "number" and type(place.z) == "number"
        and (place.x ~= 0 or place.y ~= 0)
end

-- اگر سرویس بلیپ هنوز آماده نبود، چند بار دوباره امتحان می‌کند
local function create(options)
    local blip, reason
    for _ = 1, Cfg.Retry.count do
        blip, reason = Open77.blips.create(options)
        if blip then return blip end
        if reason ~= "blips_backend_unavailable" then break end
        Wait(Cfg.Retry.delayMs)
    end
    return nil, reason
end

local function alive(id)
    local snapshot = Open77.blips.get(id)
    return snapshot ~= nil
end

-- بلیپی که نیست (یا با لود شدن دنیا پاک شده) دوباره ساخته می‌شود
local function build()
    local L = texts()
    local made, skipped = 0, 0
    for _, place in ipairs(Cfg.Places) do
        local kind = Cfg.Types[place.type]
        if not kind then
            if not warned[place.id] then
                warned[place.id] = true
                log("unknown type '%s' for %s", tostring(place.type), tostring(place.id))
            end
        elseif not valid(place) then
            skipped = skipped + 1
        elseif not blips[place.id] or not alive(blips[place.id]) then
            local options = {
                position = { x = place.x, y = place.y, z = place.z },
                sprite = kind.sprite,
                title = place.label,
                description = L[place.type] or "",
                active = true,
                visibleThroughWalls = false,
            }
            if kind.range and kind.range > 0 then options.range = kind.range end
            local blip, reason = create(options)
            if blip then
                blips[place.id] = blip
                made = made + 1
            elseif not warned[place.id] then
                warned[place.id] = true
                log("blip for %s refused: %s", tostring(place.id), tostring(reason))
            end
        end
    end
    if made > 0 then log("%d blips created, %d places without coords skipped", made, skipped) end
end

-- اولین ساخت بعد از ورود به دنیا؛ بعد هر چند ثانیه چک
AddEventHandler("onClientResourceStart", function(name)
    if name ~= RESOURCE then return end
    CreateThread(function()
        Wait(Cfg.Check.firstMs)
        while true do
            build()
            Wait(Cfg.Check.everyMs)
        end
    end)
end)
