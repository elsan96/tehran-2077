-- nc_map2d: نقشه‌ی op77_map3d را دوبعدی (نمای از بالا) می‌کند. فایل‌های op77_map3d دست نمی‌خورند.
resource "nc_map2d"
version "0.1.0"
auto_start true

-- هیچ permission لازم ندارد (فقط exports.op77_map3d:setConfig و GetResourceState)
client_script "client/config.lua"
client_script "client/main.lua"
