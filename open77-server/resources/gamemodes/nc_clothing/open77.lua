-- nc_clothing: لباس‌فروشی و کمد شخصی. پیش‌نمایش موقت (ذخیره نمی‌شود)، خرید با rp_economy،
-- لباس خریده‌شده در کمد هر نفر می‌ماند و دوباره رایگان پوشیده می‌شود.
resource "nc_clothing"
version "0.3.0"
auto_start true

-- کمترین دسترسی لازم:
--   database.access       -> جدول nc_clothing_owned (سرور)
--   network.events        -> پنل (سرور <-> کلاینت) و Open77.clothing.set (پوشاندن ذخیره‌شونده)
--   local.events          -> open77:pauseKey (بستن پنل با Escape)
--   player.equipment.read -> فهرست لباس‌های بازی برای بدن بازیکن (کلاینت، فقط خواندن)
--   camera.script         -> اتاق پرو: دوربین دور مانکن (چرخش، زوم، صورت/بدن/پا)
--   player.freeze         -> بدن در اتاق پرو ثابت می‌ماند (فقط کلاینت خودش)
--   puppets.present       -> مانکن محلی (فقط روی صفحه‌ی خود بازیکن)
--   player.appearance.read, player.cyberware.read -> کپی بدن بازیکن برای مانکن (captureBody، فقط خواندن)
--   players.local.visibility -> بدن خود بازیکن در اتاق پرو فقط روی صفحه‌ی خودش پنهان
permissions { "database.access", "network.events", "local.events", "player.equipment.read",
    "camera.script", "player.freeze", "puppets.present", "player.appearance.read",
    "player.cyberware.read", "players.local.visibility" }

-- پیش‌نمایش با setTemporaryOutfit، نقطه‌ی فروشگاه با open77_worldui
dependency "open77_appearance >=0.2.0"
dependency "open77_worldui >=0.1.0"

-- rp_economy و nc_core با Open77.exports.call/pcall صدا زده می‌شوند.
shared_script "shared/shops.lua"

server_script "server/config.lua"
server_script "server/locales/*.lua"
server_script "server/store.lua"
server_script "server/main.lua"

client_script "client/config.lua"
client_script "client/main.lua"

web_files { "web/panel.html", "web/panel.css", "web/panel.js", "web/fonts/Vazirmatn-Regular.ttf", "web/fonts/Vazirmatn-Bold.ttf" }
