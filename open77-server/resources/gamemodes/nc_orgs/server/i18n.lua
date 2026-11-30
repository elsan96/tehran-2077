-- ترجمه و پیام‌رسانی ساده‌ی nc_orgs
NcOrgsLocales = NcOrgsLocales or {}

function NcOrgsT(key, ...)
    local C = NcOrgsConfig
    local active = NcOrgsLocales[C.Locale] or {}
    local fallback = NcOrgsLocales[C.FallbackLocale] or {}
    local text = active[key] or fallback[key] or key
    if select("#", ...) > 0 then
        local ok, formatted = pcall(string.format, text, ...)
        if ok then return formatted end
    end
    return text
end

-- پول با قالب nc_core (اگر نبود، عدد خام + €$)
function NcOrgsMoney(amount)
    local ok, text = pcall(function() return exports.nc_core:money(amount) end)
    if ok and type(text) == "string" then return text end
    return "€$" .. tostring(math.floor(tonumber(amount) or 0))
end

-- پیام به بازیکن؛ source == 0 یعنی کنسول
function NcOrgsTell(playerId, text)
    if type(playerId) ~= "number" or playerId < 1 then
        print("[nc_orgs] " .. text)
        return
    end
    Open77.chat.send(playerId, {
        author = NcOrgsConfig.ChatAuthor,
        text = text,
        color = NcOrgsConfig.ChatColor,
    })
end
