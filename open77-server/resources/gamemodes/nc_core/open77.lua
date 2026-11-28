-- nc_core: هسته‌ی مشترک سرور TEHRAN 2077 (فقط سمت سرور)
-- ابزار ادمین (/coords، /addbiz)، لاگ دیتابیس، rate limit و متن‌های چندزبانه.
resource "nc_core"
version "0.1.0"
auto_start true

-- کمترین دسترسی لازم:
--   database.access   -> جدول nc_logs
--   filesystem.write  -> افزودن خط به data/addbiz.jsonl
--   players.life.read -> Open77.players.get برای موقعیت و yaw
permissions { "database.access", "filesystem.write", "players.life.read" }

-- هیچ client_script یا shared_script ندارد؛ چیزی به کلاینت نمی‌رسد.
server_script "server/config.lua"
server_script "server/locales/*.lua"
server_script "server/i18n.lua"
server_script "server/ratelimit.lua"
server_script "server/logs.lua"
server_script "server/commands.lua"
server_script "server/main.lua"
-- exportها (t، money، ratelimit، log) در server/main.lua با exports() ثبت می‌شوند.
