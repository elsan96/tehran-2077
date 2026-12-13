-- تنظیمات nc_orgs (بیزینس و گنگ). همه‌ی اعداد اینجاست، متن‌ها در locales.
NcOrgsConfig = {
    Locale = "fa",
    FallbackLocale = "en",

    ChatAuthor = "TEHRAN 2077",
    ChatColor = { 0, 229, 255 },

    -- جدول‌ها (فقط حروف، عدد و زیرخط)
    Tables = { Orgs = "nc_orgs", Members = "nc_org_members", Menu = "nc_org_menu" },

    -- شناسه‌ی پایدار بازیکن: همان قانون rp_jobs (اول open77_transactions، بعد شناسه‌ی حساب)
    Subject = { resource = "open77_transactions", export = "subjectOf" },

    -- حساب بانکی هر سازمان در rp_economy/rp_bank: <prefix><orgId>
    SocietyPrefix = "org_",

    -- شناسه‌ی سازمان: حروف کوچک لاتین، عدد و زیرخط
    IdPattern = "^[a-z][a-z0-9_]*$",
    IdMaxLength = 24,
    LabelMaxLength = 40,      -- کاراکتر (UTF-8)

    -- حداکثر فاصله‌ی استخدام و انتقال مالکیت (متر)
    HireDistance = 5.0,

    -- اگر عضو بیزینس شغل دولتی (rp_jobs) بگیرد، از بیزینس خارج می‌شود
    DropBusinessOnGovJob = true,

    -- سقف هر واریز/برداشت
    MaxAmount = 1000000000,

    -- بیس: پنل باس و انبار فقط نزدیک بیس
    Base = {
        openReach = 4.0,       -- فاصله‌ی باز کردن پنل از نقطه‌ی بیس (متر)
        actionReach = 8.0,     -- هر کار داخل پنل دوباره با این فاصله چک می‌شود
    },

    -- کدام نوع سازمان بیسش روی نقشه‌ی همه آیکون می‌گیرد (گنگ نه، تا بیسش مخفی بماند)
    MapPinKinds = { business = true, gang = false },

    -- انبار هر سازمان در rp_inventory با شناسه‌ی <prefix>:<orgId>
    Stash = {
        prefix = "org",
        capacityKg = { business = 300, gang = 300 },
    },

    -- منوی بیزینس (کالا و قیمت برای فاکتور)
    Menu = {
        maxItems = 40,
        labelMaxLength = 32,
        maxPrice = 1000000,
    },

    -- rate limit (تعداد در پنجره‌ی ثانیه)
    RateLimits = {
        manage = { max = 6, window = 10 },   -- hire / fire / promote / demote / transfer
        money  = { max = 4, window = 10 },   -- deposit / withdraw / balance
        duty   = { max = 3, window = 10 },
        info   = { max = 6, window = 10 },
        panel  = { max = 4, window = 5 },    -- باز کردن پنل
        menu   = { max = 8, window = 10 },   -- تغییر منو
        stash  = { max = 3, window = 5 },
    },

    -- دو نوع سازمان. رتبه‌ها عدد هستند؛ بزرگ‌تر = بالاتر. بالاترین رتبه = اونر (فقط یک نفر).
    -- اسم رتبه‌ها در locales: rank_<kind>_<n>
    Kinds = {
        business = {
            command = "biz",
            ownerRank = 6,          -- 6 اونر، 5 مدیر، 4 لیدر، 3 کارمند باسابقه، 2 کارمند، 1 تازه‌کار، 0 کارآموز
            isJob = true,           -- شغل حساب می‌شود: duty و حقوق و منو دارد
            minRank = {
                hire = 4,           -- لیدر به بالا
                fire = 4,
                promote = 5,        -- مدیر به بالا
                members = 3,
                balance = 5,
                menu = 5,           -- ویرایش منو
                stash = 0,          -- همه‌ی اعضا
            },
            -- حقوق ثابت هر رتبه در هر دوره (placeholder، مالک تعیین کند)
            salary = { [6] = 0, [5] = 400, [4] = 350, [3] = 300, [2] = 250, [1] = 200, [0] = 150 },
        },
        gang = {
            command = "gang",
            ownerRank = 5,          -- 5 پدرخوانده، 4 عموخوانده، 3 برادرخوانده، 2 پسرخوانده، 1 راننده، 0 پادو
            isJob = false,
            minRank = {
                hire = 3,           -- برادرخوانده به بالا
                fire = 3,
                promote = 4,        -- عموخوانده به بالا
                members = 2,
                balance = 4,
                stash = 0,
            },
        },
    },

    -- حقوق خاص یک بیزینس: SalaryOverrides["ocean_club"] = { [0] = 180, ... }
    SalaryOverrides = {},

    -- حقوق: هر چند دقیقه، فقط برای عضو on duty بیزینس، از حساب بیزینس
    Payroll = {
        intervalMinutes = 10,
        wallet = "bank",            -- "bank" یا "cash"
    },
}
