-- nc_chat: چت خود سرور به‌جای open77_chat؛ صفحه‌ی WebUI (موتور مرورگر) برای فارسی کامل و راست‌به‌چپ،
-- کرسر موس، انتخاب متن و Ctrl+C. قرارداد eventها همان open77_chat است تا Open77.chat.* و بقیه‌ی ریسورس‌ها کار کنند.
resource "nc_chat"
version "0.1.0"
auto_start true

permissions {
    "network.events",  -- chat:submit / chat:addMessage و بقیه‌ی eventهای شبکه
    "local.events",    -- open77:pauseKey (بستن با Escape)
    "clipboard.write", -- Ctrl+C: نوشتن متن انتخاب‌شده در کلیپ‌بورد
    "acl.read",        -- سرور: کدام دستورها برای این بازیکن مجاز است (فقط خواندن)
}

server_script "server/config.lua"
server_script "server/locales.lua"
server_script "server/main.lua"

client_script "client/config.lua"
client_script "client/locales.lua"
client_script "client/translations.lua"
client_script "client/params.lua"
client_script "client/main.lua"

web_files { "web/chat.html", "web/chat.css", "web/chat.js", "web/fonts/Vazirmatn-Regular.ttf", "web/fonts/Vazirmatn-Bold.ttf" }
