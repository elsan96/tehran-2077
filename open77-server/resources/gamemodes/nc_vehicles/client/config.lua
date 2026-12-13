-- تنظیمات کلاینت nc_vehicles (فقط نمایش). متن پرامپت انگلیسی است چون NativeUI فارسی را برعکس می‌کشد.
NcVehClient = {
    Poi = {
        radius = 1.5,
        promptDistance = 3.0,
        maxDistance = 80.0,
        style = "interaction",
        key = "E",
        color = { dealer = "#FCEE0A", garage = "#22D8E2", orggarage = "#A78BFA", park = "#A78BFA" },
        label = { dealer = "Car dealer", garage = "Public garage", orggarage = "Org garage", park = "Park vehicle" },
        description = { dealer = "Buy a vehicle", garage = "Your vehicles", orggarage = "Organisation vehicles", park = "Store the org vehicle here" },
        -- نقطه‌ی پارک روی جای خروج ماشین سازمان؛ بزرگ‌تر تا از پشت فرمان هم برسد
        radiusByKind = { park = 3.0 },
        promptDistanceByKind = { park = 6.0 },
    },
    -- بلیپ روی نقشه‌ی خود بازی برای هر نقطه (Open77.blips). enabled = false خاموشش می‌کند.
    -- عنوان و توضیح همان label و description بالاست. range: متر، 0 یعنی همیشه.
    Blip = {
        enabled = true,
        sprite = { dealer = "vehicle", garage = "vehicle", orggarage = "vehicle" },
        range = { dealer = 0, garage = 0, orggarage = 0 },
    },
    Page = { layer = "menu", zIndex = 41, width = 1920, height = 1080, fps = 30 },
}
