-- nc_orgs: بیزینس‌ها و گنگ‌ها (سازمان، اعضا، رتبه، حساب، duty، حقوق، بیس، انبار، منو و پنل باس).
resource "nc_orgs"
version "0.3.0"
auto_start true

-- کمترین دسترسی لازم:
--   database.access -> جدول‌های nc_orgs، nc_org_members، nc_org_menu
--   network.events  -> پنل و نقطه‌های بیس (سرور <-> کلاینت)
--   local.events    -> open77:pauseKey (بستن پنل با Escape)
--   ui.vanilla.map  -> آیکون بیس بیزینس‌ها روی نقشه‌ی خود بازی (کلاینت)
permissions { "database.access", "network.events", "local.events", "ui.vanilla.map" }

-- نقطه‌ی بیس روی کلاینت (نیمه‌ی کلاینت دارد، پس وابستگی مجاز است)
dependency "open77_worldui >=0.1.0"

-- rp_economy، rp_bank، rp_inventory، rp_jobs، rp_identity و nc_core با pcall/Open77.exports.call صدا زده می‌شوند.
server_script "server/config.lua"
server_script "server/locales/*.lua"
server_script "server/i18n.lua"
server_script "server/store.lua"
server_script "server/core.lua"
server_script "server/panel.lua"
server_script "server/commands.lua"
server_script "server/main.lua"

client_script "client/config.lua"
client_script "client/main.lua"

web_files { "web/panel.html", "web/panel.css", "web/panel.js", "web/fonts/Vazirmatn-Regular.ttf", "web/fonts/Vazirmatn-Bold.ttf" }
