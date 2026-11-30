-- nc_altguard: بعد از ALT+Tab موس را از منوی ALT (open77_contextmenu) پس می‌گیرد تا دوربین دوباره با موس بچرخد.
-- اختیاری: با Config.DisableAltMenu = true منوی ALT کلاً خاموش می‌شود.
resource "nc_altguard"
version "0.1.0"
auto_start true

dependency "open77_contextmenu"

-- فقط کلاینت. تنها دسترسی لازم:
--   input.actions -> Open77.input.cursor / isDown / mappings (فقط خواندن)
permissions { "input.actions" }

client_script "client/config.lua"
client_script "client/locales/*.lua"
client_script "client/main.lua"
