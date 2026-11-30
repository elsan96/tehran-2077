-- nc_diag: ریسورس عیب‌یابی موقت. بعد از بستن creator وضعیت دوربین و ورودی را در لاگ کلاینت می‌نویسد.
-- فقط برای پیدا کردن مشکل «دوربین با موس نمی‌چرخد»؛ بعد از رفع مشکل از resources.load حذف شود.
resource "nc_diag"
version "0.1.0"
auto_start true

permissions {
    "input.actions",  -- Open77.input.blocks / isCaptured (فقط خواندن)
    "camera.script",  -- Open77.camera.cameras (فقط خواندن؛ دوربینی نمی‌سازد)
}

client_script "client/config.lua"
client_script "client/main.lua"
