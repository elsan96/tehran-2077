-- nc_hello: ریسورس آزمایشی مرحله‌ی ۰. به هر بازیکنی که وارد می‌شود خوشامد می‌گوید.
resource "nc_hello"
version "0.1.0"
auto_start true

-- هیچ permission لازم ندارد (chat.send و onPlayerReady بدون permission هستند)
server_script "server/config.lua"
server_script "server/locales.lua"
server_script "server/main.lua"
