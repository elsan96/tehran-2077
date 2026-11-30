-- nc_opendoors: همه‌ی درهای پیداشده را می‌گیرد و همیشه باز نگه می‌دارد (فقط سرور).
resource "nc_opendoors"
version "0.1.0"
auto_start true

-- کمترین دسترسی لازم:
--   world.doors -> صدا زدن exportهای open77_doors (register، configure، remove)
permissions { "world.doors" }

dependency "open77_doors >=1.2.0"

server_script "server/config.lua"
server_script "server/locales/*.lua"
server_script "server/main.lua"
