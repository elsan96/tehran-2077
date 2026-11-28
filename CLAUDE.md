# CLAUDE.md: پروژه‌ی سرور RP سایبرپانک (OPEN//77)

این فایل را Claude Code خودکار می‌خواند. مشخصات کامل در `SPEC.md` است. اول آن را بخوان.

## پلتفرم
- بازی: **Cyberpunk 2077** (نه GTA). پلتفرم: **OPEN//77** (Open Alpha). زبان: Lua 5.4.
- FiveM، ESX، QBCore، Qbox و ox_lib **وجود ندارند**. هیچ کدی با اسم‌های FiveM ننویس.

## قبل از نوشتن هر خط کد
1. Devkit MCP نصب باشد: `npx -y @open2077/mcp init` (داخل پوشه‌ی سرور) یا `claude mcp add --transport http open77-devkit https://mcp.open2077.net/mcp`.
2. هر native یا event را با `open77_search`، `open77_api` یا `open77_guide` تایید کن. اگر «NOT AVAILABLE» بود، ساختگی ننویس.
3. بعد از هر ریسورس `open77_validate` را اجرا کن.
4. repo `github.com/Open2077/open77-resources` (پوشه‌ی `rp/`) را بخوان و کار تکراری نکن.
5. فرمت مانیفست: `open77.lua` با `resource`، `version`، `auto_start`، `server_script`، `client_script`، `shared_script`، `web_ui_page`، `web_files`، `files`، `permissions`. فایل‌های `server/` هرگز به کلاینت نمی‌رسند.

## قوانین
- همه‌ی مقادیر در config، متن‌ها در locales. هیچ هاردکدی نه.
- همه‌ی اعتبارسنجی‌ها سمت سرور، rate limit روی eventهای حساس.
- کمترین permission در مانیفست.
- دیتابیس فقط با API پلتفرم و پارامتر (نه concatenation).
- ریسورس‌ها با پیشوند `nc_`، هر کدام با README کوتاه و کامنت فارسی کوتاه.
- `resources/system/` را تغییر نده. `resources.load` را لیست دقیق نگه دار.
- کلید امضا، `.open77/` و رمزها را commit نکن.
- پلتفرم Alpha است: build را در `BUILD.md` ثبت کن و بعد از هر آپدیت `open77_changes` را بخوان.

## مدها، مپ و محتوای سرورهای دیگر
- بخش ۱۴ در `SPEC.md` را بخوان. فقط اطلاعات **عمومی** درباره‌ی یک سرور مشابه (OutSync) آنجا هست: نوع محتوا، نه فایل.
- هیچ فایل یا asset ای از سرورهای دیگر (`outsync_*`، `lightrp_*`) را کپی، استخراج یا استفاده نکن. معادلش را خودمان بسازیم.
- لودرها (`archivexl`، `tweakxl`) را از نسخه‌ی خود پلتفرم بگیر. بسته‌های `open77_*` را اول در `open77-resources` و Workshop پیدا کن.
- مد عمومی جامعه را فقط بعد از خواندن مجوز نویسنده (Nexus) و با اجازه‌ی مالک اضافه کن.
- مرحله‌ی ۰ و ۱ بدون مد اضافه؛ مدها بعد و یکی‌یکی.

## روش کار
1. `SPEC.md` و `businesses.json` را بخوان، Devkit MCP را نصب کن، برنامه و ساختار را نشان بده و **منتظر تایید بمان**.
2. مرحله به مرحله جلو برو (جدول مراحل در `SPEC.md`). بعد از هر مرحله: فایل‌ها، دستور نصب، نتیجه‌ی `open77_validate`، دستورهای تست و چک‌لیست تست داخل بازی.
3. هر اطلاعات ناقص (مختصات، لایسنس، دامنه) را placeholder بگذار و جدا فهرست کن.
4. تو نمی‌توانی داخل بازی تست کنی. از مالک بخواه لاگ کنسول را بفرستد (یا اگر Warden وصل بود، `open77_console_tail`).

مرحله‌ی ۰ را شروع کن.
