-- تنظیمات nc_vehicles (مالکیت ماشین، کاردیلر، گاراژ). متن‌ها در locales.
NcVehConfig = {
    Locale = "fa",
    FallbackLocale = "en",
    ChatAuthor = "TEHRAN 2077",
    ChatColor = { 167, 139, 250 },

    Tables = { Vehicles = "nc_vehicles", Points = "nc_vehicle_points" },

    -- شناسه‌ی پایدار بازیکن (همان قانون nc_orgs و rp_jobs)
    Subject = { resource = "open77_transactions", export = "subjectOf" },

    -- پلاک: پیشوند + حروف/اعداد تصادفی (بدون حروف شبیه به هم)
    Plate = { prefix = "TH", length = 4, alphabet = "ABCDEFGHJKLMNPRSTUVWXYZ23456789", tries = 8 },

    -- پول خرید به این حساب (society در rp_economy) می‌رود
    DealerSociety = "cardealer",

    -- فاصله‌ها (متر)
    Reach = {
        open = 4.0,        -- باز کردن منو از نقطه
        action = 8.0,      -- هر کار داخل منو
        store = 15.0,      -- ماشین برای پارک باید تا این فاصله از نقطه‌ی گاراژ باشد
        spawnClear = 3.0,  -- اگر ماشینی تا این فاصله‌ی جای خروج بود، خروج رد می‌شود
        park = 6.0,        -- پارک با E: بازیکن و ماشین هر دو تا این فاصله از جای خروج گاراژ سازمان
    },

    -- پارک با E روی جای خروج گاراژ سازمان: سرنشین‌ها اول پیاده می‌شوند، بعد ماشین برمی‌گردد به گاراژ.
    -- ejectWaitMs: حداکثر انتظار برای خالی شدن؛ settleMs: مکث بعد از پیاده شدن
    -- (حذف ماشین وقتی کسی هنوز تویش است بدن را گیر می‌اندازد)؛ pollMs: فاصله‌ی چک.
    Park = { ejectWaitMs = 6000, settleMs = 1500, pollMs = 500 },

    RateLimits = {
        open = { max = 4, window = 5 },
        buy = { max = 2, window = 10 },
        garage = { max = 4, window = 10 },
        park = { max = 3, window = 10 },
        design = { max = 6, window = 10 },
        manage = { max = 6, window = 10 },
    },

    -- گاراژ سازمان: چه رتبه‌ای طراحی می‌کند، حداقل رتبه و اسم ماشین را عوض می‌کند
    -- business: 5 = مدیر (و اونر 6)؛ gang: 4 = عموخوانده (و پدرخوانده 5)
    DesignRank = { business = 5, gang = 4 },
    VehicleLabelMax = 32,

    -- طراحی: پلاک A-Z 0-9 فاصله و - ، ۱ تا ۱۰ کاراکتر (قانون پلتفرم)؛ تینت 0 تا 3
    Design = { plateMax = 10, tintMax = 3, neonIntensity = 900 },

    -- شناسه‌ی نقطه‌ها: حروف کوچک لاتین، عدد و زیرخط
    PointIdPattern = "^[a-z][a-z0-9_]*$",
    PointIdMaxLength = 24,

    -- کاتالوگ کاردیلر: فقط رکوردهای واقعی بازی (open77_data، پسوند _player). قیمت‌ها placeholder.
    Catalog = {
        { record = "Vehicle.v_standard2_makigai_maimai_player",        label = "Makigai MaiMai",       class = "Saloon",   price = 9000 },
        { record = "Vehicle.v_standard2_archer_hella_player",          label = "Archer Hella",         class = "Saloon",   price = 15000 },
        { record = "Vehicle.v_standard2_thorton_galena_player",        label = "Thorton Galena",       class = "Saloon",   price = 16000 },
        { record = "Vehicle.v_standard2_villefort_cortes_player",      label = "Villefort Cortes",     class = "Saloon",   price = 30000 },
        { record = "Vehicle.v_standard2_chevalier_thrax_player",       label = "Chevalier Thrax",      class = "Saloon",   price = 45000 },
        { record = "Vehicle.v_standard25_thorton_colby_pickup_player", label = "Thorton Colby Pickup", class = "Pickup",   price = 22000 },
        { record = "Vehicle.v_standard25_mahir_supron_player",         label = "Mahir Supron",         class = "Pickup",   price = 26000 },
        { record = "Vehicle.v_standard3_thorton_mackinaw_player",      label = "Thorton Mackinaw",     class = "SUV",      price = 28000 },
        { record = "Vehicle.v_standard3_chevalier_emperor_player",     label = "Chevalier Emperor",    class = "SUV",      price = 38000 },
        { record = "Vehicle.v_utility4_chevalier_legatus_player",      label = "Chevalier Legatus",    class = "Truck",    price = 52000 },
        { record = "Vehicle.v_sport2_mizutani_shion_player",           label = "Mizutani Shion",       class = "Sports",   price = 70000 },
        { record = "Vehicle.v_sport2_quadra_type66_player",            label = "Quadra Type-66",       class = "Sports",   price = 75000 },
        { record = "Vehicle.v_sport1_quadra_turbo_player",             label = "Quadra Turbo-R",       class = "Hypercar", price = 120000 },
        { record = "Vehicle.v_sportbike2_arch_player",                 label = "Arch Nazaré",          class = "Bike",     price = 12000 },
        { record = "Vehicle.v_sportbike3_brennan_apollo_player",       label = "Brennan Apollo",       class = "Bike",     price = 14000 },
    },
}
