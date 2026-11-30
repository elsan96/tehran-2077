-- تنظیمات nc_opendoors. همه‌ی اعداد اینجاست، متن‌ها در locales.
NcOpenDoorsConfig = {
    Enabled = true,
    Locale = "fa",
    FallbackLocale = "en",

    -- هر چند میلی‌ثانیه تغییرات open77_doors خوانده شود
    PollMs = 250,
    -- بیشترین تعداد صفحه‌ی changes در هر دور (هر صفحه حداکثر ۸ رویداد)
    MaxPagesPerPoll = 16,

    -- سقف درهایی که این ریسورس می‌گیرد (ظرفیت کل open77_doors برابر 4096 است)
    MaxDoors = 3000,

    -- آزاد کردن درهای دور از بازیکن تا رجیستری پر نشود
    ReleaseCheckSec = 30,
    ReleaseRadius = 150.0,
    ReleaseAfterSec = 300,

    -- اگر بازیکن دری را بست، دوباره باز شود
    ReopenWhenClosed = true,

    -- nil یعنی همه‌ی bucketها. مثال: { [0] = true } فقط دنیای اصلی
    Buckets = nil,

    -- درهایی که نباید دست بخورند (شناسه‌ی 0x + ۱۶ رقم هگز)
    ExcludeIds = {
        -- ["0x0000000000000000"] = true,
    },

    -- محدوده‌هایی که درهایشان دست نخورد (مثلا خانه و بیزینس در آینده)
    ExcludeZones = {
        -- { bucket = 0, x = 0.0, y = 0.0, z = 0.0, radius = 10.0 },
    },

    -- لاگ هر چند ثانیه یک‌بار (0 = خاموش)
    StatusLogSec = 300,
}
