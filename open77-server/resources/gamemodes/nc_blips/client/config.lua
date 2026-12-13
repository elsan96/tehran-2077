-- تنظیمات nc_blips. مختصات را داخل بازی با /coords بگیرید. مکانی که x و y آن صفر باشد نادیده گرفته می‌شود.
NcBlipsConfig = {
    -- زبان عنوان و توضیح بلیپ‌ها: "en" یا "fa".
    -- نقشه‌ی خود بازی ممکن است فارسی را درست (راست‌به‌چپ) نکشد؛ اول با "fa" تست کنید.
    Locale = "en",

    -- اگر سرویس بلیپ هنوز بالا نیامده بود، چند بار و با چه فاصله‌ای دوباره امتحان شود
    Retry = { count = 10, delayMs = 1000 },

    -- بلیپ‌هایی که با لود شدن دنیا پاک می‌شوند دوباره ساخته شوند:
    -- اولین ساخت چند میلی‌ثانیه بعد از استارت، بعد هر چند میلی‌ثانیه یک بار چک
    Check = { firstMs = 5000, everyMs = 10000 },

    -- نوع مکان -> آیکون بازی (اسم مستعار یا اسم کامل variant، راهنمای blips پلتفرم)
    -- range: فاصله‌ی دید به متر، 0 یعنی همیشه دیده شود
    Types = {
        convenience = { sprite = "food",        range = 0 },
        clothing    = { sprite = "vendor",      range = 0 },  -- "clothes" روی نقشه‌ی کامل کشیده نمی‌شود (تست مالک 2026-11-30)
        barber      = { sprite = "vendor",      range = 0 },  -- "clothes" روی نقشه‌ی کامل کشیده نمی‌شود (تست مالک 2026-11-30)
        gundealer   = { sprite = "guns",        range = 0 },
        clinic      = { sprite = "meds",        range = 0 },
        ripperdoc   = { sprite = "ripperdoc",   range = 0 },
        bar         = { sprite = "bar",         range = 0 },
        nightclub   = { sprite = "bar",         range = 0 },
        restaurant  = { sprite = "food",        range = 0 },
        cardealer   = { sprite = "vehicle",     range = 0 },
        garage      = { sprite = "vehicle",     range = 0 },
        office      = { sprite = "default",     range = 0 },
        fast_travel = { sprite = "fast_travel", range = 0 },
        vendor      = { sprite = "vendor",      range = 0 },
        tech        = { sprite = "tech",        range = 0 },
        apartment   = { sprite = "apartment",   range = 0 },
        music       = { sprite = "bar",         range = 0 },  -- بازی آیکون موسیقی ندارد؛ نزدیک‌ترین: بار
    },

    -- مکان‌ها. label اسم خاص مکان است (در هر زبان همان). عنوان نوع و توضیح از locales می‌آید.
    -- همان بیزینس‌های businesses.json؛ مختصاتشان هنوز placeholder است.
    Places = {
        { id = "convenience_1", type = "convenience", label = "Neon Mart",         x = 0.0, y = 0.0, z = 0.0 },
        { id = "convenience_2", type = "convenience", label = "Night Stop",        x = 0.0, y = 0.0, z = 0.0 },
        { id = "clothing_1",    type = "clothing",    label = "Chrome Threads",    x = -1885.77, y = 95.8, z = 7.52 },
        { id = "barber_1",      type = "barber",      label = "Sharp Cuts",        x = 0.0, y = 0.0, z = 0.0 },
        { id = "gundealer_1",   type = "gundealer",   label = "Iron Back Arms",    x = 0.0, y = 0.0, z = 0.0 },
        { id = "clinic_1",      type = "clinic",      label = "Downtown Clinic",   x = 0.0, y = 0.0, z = 0.0 },
        { id = "ripperdoc_1",   type = "ripperdoc",   label = "Back Alley Chrome", x = 0.0, y = 0.0, z = 0.0 },
        { id = "bar_1",         type = "bar",         label = "The Rusty Chip",    x = 0.0, y = 0.0, z = 0.0 },
        { id = "nightclub_1",   type = "nightclub",   label = "Afterglow",         x = 0.0, y = 0.0, z = 0.0 },
        { id = "restaurant_1",  type = "restaurant",  label = "Noodle Bar 77",     x = 0.0, y = 0.0, z = 0.0 },
        { id = "cardealer_1",   type = "cardealer",   label = "Overdrive Motors",  x = 0.0, y = 0.0, z = 0.0 },
        { id = "garage_1",      type = "garage",      label = "Central Garage",    x = 0.0, y = 0.0, z = 0.0 },
        { id = "office_ncpd_1", type = "office",      label = "NCPD Precinct",     x = 0.0, y = 0.0, z = 0.0 },
        -- مکان‌های شاخص (فقط آیکون، بیزینس نیستند؛ مختصات از مالک 2026-12-13)
        { id = "embers",        type = "bar",         label = "Embers",            x = -1795.816, y = -526.988, z = 74.241 },
        { id = "afterlife",     type = "bar",         label = "Afterlife",         x = -1455.068, y = 1010.975, z = 17.824 },
        { id = "guitar_room",   type = "music",       label = "Guitar room",       x = -1843.676, y = -575.336, z = 7.754 },
        -- نمونه برای فست‌تراول یا هر مکان دیگر:
        -- { id = "ft_kabuki", type = "fast_travel", label = "Kabuki Market", x = 0.0, y = 0.0, z = 0.0 },
    },
}
