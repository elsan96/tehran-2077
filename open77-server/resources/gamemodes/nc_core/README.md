# nc_core

هسته‌ی مشترک TEHRAN 2077. فقط سمت سرور است و چیزی به کلاینت نمی‌فرستد.

## نصب
1. پوشه را در `resources/gamemodes/nc_core` بگذارید.
2. `"nc_core"` را به `resources.load` در `server.jsonc` اضافه کنید و سرور را restart کنید.
3. در Warden برای ادمین‌ها حق `command.coords` و `command.addbiz` بدهید (Players → Rights).

## تنظیم
`server/config.lua`: زبان (`fa`/`en`)، نماد ارز، rate limitها، نوع‌های مجاز بیزینس.
متن‌ها در `server/locales/`.

## دستورها
| دستور | کار |
|---|---|
| `/coords` | موقعیت x, y, z و yaw شما را در چت و کنسول سرور چاپ می‌کند |
| `/addbiz <type> "<label>" [district]` | موقعیت فعلی را به `data/addbiz.jsonl` اضافه و خط JSON را در کنسول چاپ می‌کند |
| کنسول: `coords <playerId>` و `addbiz <playerId> <type> <label> [district]` | همان، برای یک بازیکن مشخص |

خط‌های `addbiz.jsonl` را در `data/businesses.json` کپی کنید (مرحله‌ی ۱، `nc_businesses` آن را می‌خواند).

## exportها (سمت سرور)
- `exports.nc_core:t(key, ...)` متن ترجمه‌شده
- `exports.nc_core:money(amount)` قالب `€$1,500`
- `exports.nc_core:ratelimit(playerId, action, max, windowSeconds)` true/false (هر ریسورس فضای جدا)
- `exports.nc_core:log(kind, playerId|nil, amount|nil, data|nil)` یک ردیف در `nc_logs`

## دیتابیس
جدول `nc_logs` موقع استارت با `CREATE TABLE IF NOT EXISTS` ساخته می‌شود (MariaDB). فایل `install.sql` همان را دارد.
