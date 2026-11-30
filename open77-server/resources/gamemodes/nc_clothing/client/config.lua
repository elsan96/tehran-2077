-- تنظیمات کلاینت nc_clothing (فقط نمایش). متن پرامپت انگلیسی است چون NativeUI فارسی را برعکس می‌کشد.
-- بلیپ نقشه از nc_blips می‌آید (نوع clothing)، اینجا تکرار نمی‌شود.
NcClothClient = {
    Poi = {
        radius = 1.5,
        promptDistance = 3.0,
        maxDistance = 80.0,
        style = "interaction",
        key = "E",
        color = "#F472B6",
        label = "Clothing store",
        description = "Try, buy and wear clothes",
    },
    -- اگر open77_worldui هنوز بالا نبود، چند بار و با چه فاصله‌ای دوباره امتحان شود
    Retry = { count = 15, delayMs = 2000 },
    Page = { layer = "menu", zIndex = 42, width = 1920, height = 1080, fps = 30 },
    -- فهرست لباس‌ها: اندازه‌ی هر صفحه از کاتالوگ و هر بسته (حد 1024 مقدار در هر event و بودجه‌ی اسکریپت)
    Catalog = { pageSize = 200, batch = 40 },
    -- رکوردهایی که لباس قابل پوشیدن نیستند (قالب‌ها و تست‌ها) از فهرست حذف می‌شوند
    Hidden = { "^Items%.EmptySlot", "^Items%.TEST", "[Tt]est_?%d*$", "^TEST%." },

    -- اتاق پرو: بدن خود بازیکن پنهان، یک مانکن محلی از او (با سر و لباس) همان‌جا، دوربین دور مانکن.
    Fitting = {
        -- مانکن رو به yaw فروشگاه (shared/shops.lua) + این عدد می‌ایستد و دوربین روبه‌رویش شروع می‌کند.
        -- اگر دوربین پشت مانکن بود 180 بگذارید.
        frontOffset = 0.0,
        -- نقطه‌های تمرکز: height = ارتفاع نقطه‌ی نگاه از کف پا، dist = فاصله، fov = زاویه‌ی دید
        focus = {
            full = { height = 1.00, dist = 3.0, fov = 45 },
            face = { height = 1.62, dist = 0.9, fov = 35 },
            body = { height = 1.25, dist = 1.6, fov = 40 },
            legs = { height = 0.50, dist = 1.7, fov = 40 },
        },
        defaultFocus = "full",
        zoom = { min = 0.5, max = 1.8, step = 0.12 },  -- ضریب فاصله
        side = 0.32,          -- شخصیت کمی چپ تصویر تا پنل (راست) رویش نیفتد؛ ضریب فاصله
        lift = 0.08,          -- دوربین کمی بالاتر از نقطه‌ی نگاه (متر)
        smooth = 0.18,        -- نرمی حرکت (0..1، بیشتر = سریع‌تر)
        tickMs = 16,
        blendInMs = 600,
        blendOutMs = 400,
        mannequinTimeoutMs = 30000,  -- حداکثر صبر برای آماده شدن مانکن (حد پلتفرم 30 ثانیه)
        tries = 20,           -- تلاش برای گرفتن دوربین وقتی جابه‌جایی دید در جریان است
    },
}
