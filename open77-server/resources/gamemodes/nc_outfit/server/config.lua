-- nc_outfit settings (server only)
OutfitConfig = {
    -- لباس پیش‌فرض اولین ورود: یک تی‌شرت ساده (ترجیحاً سفید) و یک شلوار ساده، بدون کفش و کاپشن.
    -- برای مرد و زن یکی است (رکوردهای unisex، با open77_data چک شوند). نام اسلات‌ها مثل Open77.clothing.set.
    Default = {
        inner_chest = "Items.TShirt_01_basic_01",
        legs        = "Items.Pants_01_basic_01",
    },

    -- a full-body outfit in this slot counts as dressed: nothing is added
    OutfitSlot = "outfit",

    -- چند ثانیه بعد از ورود به شهر لباس پوشانده شود (تا بدن و equipment آماده باشند)
    DelaySeconds = 20,   -- بدن باید اول کامل آماده شود (player_reset)؛ لباس روی بدن نیمه‌آماده درست نمی‌نشیند
    -- اگر snapshot یا set رد شد، چند بار و با چه فاصله‌ای دوباره امتحان شود
    Retry = { count = 3, delaySeconds = 10 },

    -- بعد از پوشاندن، بدن یک بار «تازه» می‌شود (مثل اتاق پرو) تا لباس درست روی بدن بنشیند:
    -- یک لباس موقت با همین تکه‌ها گذاشته و بعد برداشته می‌شود. نام اسلات‌ها مثل setTemporaryOutfit.
    Refresh = {
        enabled = true,
        afterSeconds = 3,
        holdSeconds = 2,
        slots = { inner_chest = "InnerChest", legs = "Legs", outer_chest = "OuterChest", feet = "Feet" },
    },

    -- فقط بار اول هر هویت: بعد از موفقیت این کلید در Open77.kvp ثبت می‌شود
    KvpPrefix = "given:",
}
