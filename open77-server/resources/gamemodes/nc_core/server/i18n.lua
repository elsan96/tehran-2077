-- ترجمه: کلید را از زبان فعلی و در نبودش از زبان جایگزین می‌خواند.
function NcT(key, ...)
    local active = NcLocales[NcConfig.Locale] or {}
    local fallback = NcLocales[NcConfig.FallbackLocale] or {}
    local text = active[key] or fallback[key] or key
    if select("#", ...) > 0 then
        local ok, formatted = pcall(string.format, text, ...)
        if ok then return formatted end
    end
    return text
end

-- قالب پول: 1500 -> "€$1,500"
function NcMoney(amount)
    local n = math.floor(tonumber(amount) or 0)
    local sign = n < 0 and "-" or ""
    local digits = tostring(math.abs(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
    if digits:sub(1, 1) == "," then digits = digits:sub(2) end
    return sign .. NcConfig.Currency.Symbol .. digits
end

-- پیام سیستمی به یک بازیکن (فقط id عددی >= 1)
function NcNotify(playerId, text)
    if type(playerId) ~= "number" or playerId < 1 then
        print(text)
        return
    end
    Open77.chat.send(playerId, {
        author = NcConfig.ChatAuthor,
        text = text,
        color = NcConfig.ChatColor,
    })
end
