-- nc_register: فرم فارسی ثبت‌نام شهروندی (WebUI راست‌به‌چپ). فقط نمایش؛
-- پاسخ‌ها را به rp_identity می‌دهد و همه‌ی اعتبارسنجی‌ها سمت سرور rp_identity است.
resource "nc_register"
version "0.1.0"
auto_start true

-- کمترین دسترسی لازم:
--   local.events           -> گفت‌وگو با کلاینت rp_identity (nc_register:open / submit / closed ...)
--   player.appearance.read -> خواندن نوع بدن (مرد/زن) از کاراکتر ساخته‌شده (captureBody، فقط خواندن)
permissions { "local.events", "player.appearance.read" }

dependency "rp_identity"

client_script "client/config.lua"
client_script "client/locales/*.lua"
client_script "client/main.lua"

web_files { "web/form.html", "web/form.css", "web/form.js", "web/fonts/Vazirmatn-Regular.ttf", "web/fonts/Vazirmatn-Bold.ttf" }
