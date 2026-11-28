-- تنظیمات nc_core. هیچ مقداری داخل کد هاردکد نمی‌شود.
NcConfig = {
    -- زبان پیش‌فرض پیام‌ها: "fa" یا "en". اگر فونت چت فارسی را نشان نداد، "en" بگذارید.
    Locale = "fa",
    FallbackLocale = "en",

    Currency = {
        Symbol = "€$",
        Name = "eurodollar",
    },

    -- رنگ پیام‌های سیستم در چت (آرایه‌ی r, g, b)
    ChatColor = { 252, 238, 10 },   -- زرد #FCEE0A
    ChatAuthor = "TEHRAN 2077",

    -- موقعیت بازیکن اگر قدیمی‌تر از این باشد (میلی‌ثانیه) رد می‌شود.
    MaxPositionAgeMs = 3000,
    CoordDecimals = 2,

    -- rate limit دستورهای ادمین: حداکثر تعداد در پنجره‌ی زمانی (ثانیه)
    RateLimits = {
        coords = { max = 10, window = 10 },
        addbiz = { max = 3, window = 30 },
    },

    -- export ratelimit: سقف مجاز برای پارامترهای ورودی ریسورس‌های دیگر
    RateLimitBounds = { maxCount = 1000, maxWindow = 3600 },

    AddBiz = {
        File = "addbiz.jsonl",          -- داخل data/ همین ریسورس
        MaxLabelLength = 48,
        MaxDistrictLength = 32,
        DefaultDistrict = "",
        Types = {
            "convenience", "clothing", "barber", "gundealer", "clinic", "ripperdoc",
            "bar", "nightclub", "restaurant", "cardealer", "garage", "office",
        },
    },

    Logs = {
        Table = "nc_logs",
        MaxKindLength = 64,
        MaxDataBytes = 8192,
    },
}
