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
    Page = { layer = "menu", zIndex = 40, width = 1920, height = 1080, fps = 30 },
}
