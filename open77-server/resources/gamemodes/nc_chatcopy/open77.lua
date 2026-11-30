-- nc_chatcopy: دستور /copychat آخرین پیام‌های چت را در کلیپ‌بورد کپی می‌کند.
-- فقط سمت کلاینت و فقط روی سیستم خود بازیکن؛ به چت پلتفرم (open77_chat) دست نمی‌زند.
resource "nc_chatcopy"
version "0.1.0"
auto_start true

permissions {
    "network.events",  -- دریافت chat:addMessage (همان پیامی که چت نشان می‌دهد)
    "clipboard.write", -- Open77.clipboard.setText
}

client_script "client/config.lua"
client_script "client/locales.lua"
client_script "client/main.lua"
