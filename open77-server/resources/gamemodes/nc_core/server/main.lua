-- چرخه‌ی عمر و exportها
AddEventHandler("onResourceStart", function(name)
    if name ~= GetCurrentResourceName() then return end
    print(NcT("started", NcConfig.Locale))
end)

AddEventHandler("onPlayerDisconnected", function(playerId)
    local id = tonumber(playerId)
    if id then NcRateLimitForget(id) end
end)

-- exports.nc_core:t(key, ...) -> متن ترجمه‌شده
exports("t", function(key, ...)
    if type(key) ~= "string" then return nil, "invalid_key" end
    return NcT(key, ...)
end)

-- exports.nc_core:money(amount) -> "€$1,500"
exports("money", function(amount)
    return NcMoney(amount)
end)

-- exports.nc_core:ratelimit(playerId, action, maxCount, windowSeconds) -> bool
-- فضای نام هر ریسورس جداست (GetInvokingResource)، پس ریسورس‌ها روی هم اثر ندارند.
exports("ratelimit", function(playerId, action, maxCount, windowSeconds)
    local caller = GetInvokingResource()
    if not caller then return false, "no_caller" end
    if type(playerId) ~= "number" or playerId < 1 or playerId % 1 ~= 0 then return false, "invalid_player" end
    if type(action) ~= "string" or action == "" or #action > 64 then return false, "invalid_action" end
    local bounds = NcConfig.RateLimitBounds
    if type(maxCount) ~= "number" or maxCount < 1 or maxCount > bounds.maxCount then return false, "invalid_max" end
    if type(windowSeconds) ~= "number" or windowSeconds <= 0 or windowSeconds > bounds.maxWindow then return false, "invalid_window" end
    return NcRateLimit(caller, playerId, action, maxCount, windowSeconds)
end)

-- exports.nc_core:log(kind, playerId|nil, amount|nil, data|nil)
-- نام ریسورس از GetInvokingResource می‌آید، نه از آرگومان.
exports("log", function(kind, playerId, amount, data)
    local caller = GetInvokingResource()
    if not caller then return false, "no_caller" end
    return NcLog(caller, kind, playerId, amount, data)
end)
