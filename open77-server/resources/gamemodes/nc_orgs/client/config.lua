-- تنظیمات کلاینت nc_orgs (فقط نمایش)
NcOrgsClient = {
    -- نقطه‌ی بیس (open77_worldui). متن پرامپت با NativeUI کشیده می‌شود که فارسی را برعکس نشان می‌دهد،
    -- پس انگلیسی می‌ماند؛ پنل خودش فارسی (WebUI) است.
    Poi = {
        radius = 1.2,
        promptDistance = 3.0,
        maxDistance = 60.0,
        style = "interaction",
        key = "E",
        color = { business = "#A78BFA", gang = "#FF3B5C" },
        label = { business = "Business base", gang = "Gang base" },
        description = "Boss menu and stash",
    },
    -- آیکون روی نقشه‌ی خود بازی برای بیس سازمان‌ها، برای همه‌ی بازیکن‌ها (Open77.blips).
    -- kinds: کدام نوع سازمان آیکون می‌گیرد (گنگ پیش‌فرض خاموش است تا بیسش مخفی بماند).
    -- sprite: آیکون پیش‌فرض بازی (اسم مستعار یا variant، راهنمای blips پلتفرم)؛ range: متر، 0 یعنی همیشه.
    -- عنوان = اسم سازمان؛ نقشه ممکن است فارسی را برعکس بکشد، پس اسم بیزینس بهتر است لاتین باشد.
    MapPin = {
        enabled = true,
        kinds = { business = true, gang = false },
        sprite = { business = "default", gang = "default" },
        range = { business = 0, gang = 0 },
        description = { business = "Business", gang = "Gang" },
        retry = { count = 10, delayMs = 1000 },
        checkEveryMs = 10000,   -- بلیپی که با لود شدن دنیا پاک شده دوباره ساخته شود
    },
    Page = { layer = "menu", zIndex = 40, width = 1920, height = 1080, fps = 30 },
}
