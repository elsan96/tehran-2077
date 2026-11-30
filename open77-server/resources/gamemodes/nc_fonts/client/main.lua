-- nc_fonts: یک بار بعد از شروع ریسورس فونت‌ها را بار می‌کند.
if type(Open77.ui) ~= "table" or type(Open77.ui.loadFont) ~= "function" then
    print("[nc_fonts] NativeUI is not available on this client")
    return
end

for _, path in ipairs(Config.Files) do
    local ok, why = Open77.ui.loadFont(path, Config.Family, Config.Fallback)
    if ok then
        print("[nc_fonts] loaded " .. path .. " as fallback")
    else
        print("[nc_fonts] font " .. path .. " not loaded: " .. tostring(why))
    end
end
