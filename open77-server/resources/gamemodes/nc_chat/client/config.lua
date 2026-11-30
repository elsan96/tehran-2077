-- تنظیمات سمت کلاینت nc_chat
Config = {
    Locale = "fa",
    Page = { layer = "hud", zIndex = 30, width = 1920, height = 1080, fps = 60 },
    HistoryMax = 100,         -- پیام‌هایی که نگه داشته می‌شوند (برای بازسازی صفحه)
    FeedSeconds = 12,         -- وقتی چت بسته است، هر پیام چند ثانیه دیده شود
    FeedMax = 6,              -- وقتی چت بسته است، حداکثر چند پیام دیده شود
    MaxInputChars = 256,
    MaxCopyBytes = 65536,     -- حداکثر متن کپی
    OpenKeyIgnoreMs = 150,    -- کاراکتر کلید T که بلافاصله بعد از باز شدن تایپ می‌شود نادیده گرفته شود
    SuggestionCooldownSeconds = 0.75,
    SuggestionBatchMs = 150,          -- چند پیشنهاد پشت سر هم: یک بار ساختن لیست بعد از این مکث
    TranslationCacheMax = 2000,       -- حداکثر متن ترجمه‌شده‌ی نگه‌داشته در حافظه
    UntranslatedLogMax = 300, -- حداکثر متن ترجمه‌نشده‌ی متفاوت که در لاگ کلاینت ثبت می‌شود
    SystemAuthor = "TEHRAN 2077",
    SystemColor = { 0, 229, 255 },
    ErrorColor = { 255, 76, 92 },
}
