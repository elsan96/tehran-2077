-- تنظیمات nc_register (فقط نمایش؛ قانون‌های واقعی در سرور rp_identity است)
NcRegisterConfig = {
    Locale = "fa",

    -- لایه‌ی صفحه‌ی WebUI
    Page = { layer = "menu", zIndex = 45, width = 1920, height = 1080, fps = 30 },

    -- چند میلی‌ثانیه بعد از ورود به شهر فرم باز شود (تا تصویر و بدن آماده شوند)
    OpenDelayMs = 1500,

    -- همان محدودیت‌های سرور rp_identity، برای پیام زودهنگام در فرم
    Name = { min = 2, max = 24 },
    Age = { min = 18, max = 90 },

    -- Life Path مثل نسخه‌ی آفلاین. شناسه‌ها باید در ORIGINS سرور rp_identity باشند.
    LifePaths = { "nomad", "streetkid", "corpo" },

    -- نوع بدن -> کد جنسیت rp_identity. اگر خوانده نشد، فرم یک انتخاب نشان می‌دهد.
    SexByBody = { male = "m", female = "f" },
    SexChoices = { "m", "f", "x" },
}
