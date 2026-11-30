-- nc_fonts: فونت فارسی (Vazirmatn) را به‌عنوان fallback برای همه‌ی صفحه‌های NativeUI بار می‌کند،
-- تا حروفی که فونت‌های پلتفرم ندارند (فارسی) از این فونت کشیده شوند. فقط سمت کلاینت.
resource "nc_fonts"
version "0.1.0"
auto_start true

-- Open77.ui.loadFont permission لازم ندارد؛ فقط فایل‌ها باید در files باشند.
client_script "client/config.lua"
client_script "client/main.lua"
files { "fonts/Vazirmatn-Regular.ttf", "fonts/Vazirmatn-Bold.ttf" }
