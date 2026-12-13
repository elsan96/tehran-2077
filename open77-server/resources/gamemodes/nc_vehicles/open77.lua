-- nc_vehicles: مالکیت ماشین، کاردیلر، گاراژ عمومی و گاراژ سازمان با طراحی (D1، D2). impound در D3.
resource "nc_vehicles"
version "0.3.0"
auto_start true

-- کمترین دسترسی لازم:
--   database.access   -> جدول‌های nc_vehicles و nc_vehicle_points
--   network.events    -> پنل و نقطه‌ها (سرور <-> کلاینت)
--   local.events      -> open77:pauseKey (بستن پنل با Escape)
--   world.vehicles    -> ساخت، حذف، خواندن/اعمال ظاهر و قفل ماشین
--   world.vehicles.appearance -> طراحی ماشین سازمان (رنگ، لیوری، نئون، تینت، پلاک)
--   players.life.read -> Open77.players.get برای جهت ادمین هنگام ثبت جای خروج
--   ui.vanilla.map    -> بلیپ کاردیلر و گاراژها روی نقشه‌ی خود بازی (کلاینت)
permissions { "database.access", "network.events", "local.events", "world.vehicles", "world.vehicles.appearance", "players.life.read", "ui.vanilla.map" }

dependency "open77_worldui >=0.1.0"

-- rp_economy، nc_orgs و nc_core با Open77.exports.call/pcall صدا زده می‌شوند.
server_script "server/config.lua"
server_script "server/locales/*.lua"
server_script "server/store.lua"
server_script "server/core.lua"
server_script "server/panel.lua"
server_script "server/main.lua"

client_script "client/config.lua"
client_script "client/main.lua"

web_files { "web/panel.html", "web/panel.css", "web/panel.js", "web/fonts/Vazirmatn-Regular.ttf", "web/fonts/Vazirmatn-Bold.ttf" }
