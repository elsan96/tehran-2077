-- nc_blips: مکان‌های سرور را با آیکون‌های خود بازی (Open77.blips) روی نقشه و مینی‌مپ نشان می‌دهد.
resource "nc_blips"
version "0.1.0"
auto_start true

-- فقط کلاینت. تنها دسترسی لازم:
--   ui.vanilla.map -> ساختن بلیپ روی نقشه‌ی خود بازی
permissions { "ui.vanilla.map" }

client_script "client/config.lua"
client_script "client/locales/*.lua"
client_script "client/main.lua"
