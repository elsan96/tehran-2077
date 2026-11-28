local function t(key, ...)
    local strings = HelloLocales[HelloConfig.Locale] or HelloLocales.en
    return (strings[key] or HelloLocales.en[key] or key):format(...)
end

AddEventHandler("onResourceStart", function(name)
    if name == GetCurrentResourceName() then print(t("started")) end
end)

-- شناسه‌ی بازیکن در eventهای میزبان رشته است؛ به عدد تبدیل و بررسی می‌شود
AddEventHandler("onPlayerReady", function(playerId)
    local id = tonumber(playerId)
    if not id or id < 1 then return end
    SetTimeout(HelloConfig.DelayMs, function()
        local name = Open77.players.name(id)
        if not name then return end   -- بازیکن رفته است
        Open77.chat.send(id, {
            author = HelloConfig.Author,
            text = t("welcome", name, HelloConfig.ServerName),
            color = HelloConfig.Color,
        })
    end)
end)
