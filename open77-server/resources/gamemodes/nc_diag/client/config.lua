-- تنظیمات nc_diag
Config = {
    StartDelayMs = 1000,   -- چند میلی‌ثانیه بعد از بسته شدن creator نمونه‌گیری شروع شود
    SampleEveryMs = 1000,  -- فاصله‌ی هر نمونه
    Samples = 15,          -- تعداد نمونه‌ها (صاحب سرور در این مدت موس را تکان می‌دهد)
    Command = "ncdiag",    -- دستور دستی: /ncdiag
}
