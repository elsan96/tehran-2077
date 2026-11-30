-- تنظیمات nc_altguard
NcAltGuardConfig = {
    Locale = "fa",

    -- true = منوی ALT+کلیک خاموش (ALT دیگر موس را نمی‌گیرد). کارهایش با دستور هم انجام می‌شود (/give، /montrercarte، ...)
    DisableAltMenu = false,

    PollMs = 100,                          -- هر چند میلی‌ثانیه پنجره‌ی بازی چک شود
    ReleaseAfterReturnMs = { 250, 1000, 2500 }, -- بعد از برگشتن به بازی، این لحظه‌ها موس آزاد شود (پلتفرم focus را دیر برمی‌گرداند)
    MenuResource = "open77_contextmenu",
    MenuMappingId = "contextmenu.activate",
    FallbackKey = "ALT",

    Command = "camfix",                    -- دستور دستی برای وقتی دوربین گیر کرد: /camfix
}
