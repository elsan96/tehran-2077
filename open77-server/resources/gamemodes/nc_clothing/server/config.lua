-- تنظیمات nc_clothing (فقط سرور). متن‌ها در locales.
NcClothConfig = {
    Locale = "fa",
    FallbackLocale = "en",
    ChatAuthor = "TEHRAN 2077",
    ChatColor = { 167, 139, 250 },

    Tables = { Owned = "nc_clothing_owned" },

    -- شناسه‌ی پایدار بازیکن (همان قانون nc_vehicles و nc_orgs)
    Subject = { resource = "open77_transactions", export = "subjectOf" },

    -- پول خرید به این حساب (society در rp_economy) می‌رود
    Society = "clothing",

    -- کیف پولی که بازیکن می‌تواند انتخاب کند
    Payers = { "cash", "bank" },

    -- دسته‌ها به ترتیب نمایش. slot = اسم اسلات پیش‌نمایش (open77_appearance)،
    -- setKey = اسم همان اسلات در Open77.clothing.set. price = قیمت پیش‌فرض هر لباس این دسته (€$، placeholder).
    Categories = {
        { id = "head",   slot = "Head",       setKey = "head",        price = 150 },
        { id = "face",   slot = "Face",       setKey = "face",        price = 120 },
        { id = "inner",  slot = "InnerChest", setKey = "inner_chest", price = 180 },
        { id = "outer",  slot = "OuterChest", setKey = "outer_chest", price = 400 },
        { id = "legs",   slot = "Legs",       setKey = "legs",        price = 220 },
        { id = "feet",   slot = "Feet",       setKey = "feet",        price = 200 },
        { id = "outfit", slot = "Outfit",     setKey = "outfit",      price = 900 },
    },

    -- اسلات لباس یکسره: با پوشیدن آن بقیه‌ی اسلات‌ها درآورده می‌شوند و برعکس (ترکیب نشوند)
    OutfitSlot = "Outfit",

    -- قیمت خاص برای یک لباس (اختیاری). مثال: ["Items.Jacket_01_basic_01"] = 650,
    Prices = {
    },

    -- فاصله‌ها (متر)
    Reach = {
        open = 4.0,     -- باز کردن پنل از نقطه
        action = 8.0,   -- هر کار داخل پنل؛ دورتر = پنل بسته و پیش‌نمایش پاک
    },
    -- هر چند میلی‌ثانیه فاصله‌ی کسانی که پنلشان باز است چک شود
    WatchMs = 2000,

    -- خریدهای نیمه‌کاره (پرداخت معلوم نشد) چند ثانیه بعد از بوت با rp_economy:status تطبیق داده شوند
    ReconcileDelayMs = 30000,

    RateLimits = {
        open = { max = 4, window = 5 },
        try = { max = 15, window = 5 },
        checkout = { max = 2, window = 5 },
    },

    -- شناسه‌ی رکورد لباس: Items.<حروف، عدد، زیرخط، نقطه، خط تیره>، حداکثر طول
    RecordPattern = "^Items%.[%w_%.%-]+$",
    RecordMaxLength = 160,
}
