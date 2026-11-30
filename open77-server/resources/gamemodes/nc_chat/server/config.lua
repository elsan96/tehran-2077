-- تنظیمات سمت سرور nc_chat
ChatConfig = {
    Locale = "fa",
    MaxMessageBytes = 256,                 -- طول هر پیام (بایت UTF-8)
    RateLimit = { count = 5, seconds = 5 }, -- حداکثر پیام در این بازه برای هر بازیکن
    ReadyCooldownSeconds = 1,               -- فاصله‌ی درخواست‌های chat:ready
    -- لیست پیشنهادی دستورها: دستورهای restricted با ACL «command.<نام>» بررسی می‌شوند؛
    -- این‌ها restricted نیستند ولی خود ریسورس فقط به ادمین (AdminRight) اجازه می‌دهد (rp_admin)
    AdminRight = "command.rpadmin",
    AdminOnlyCommands = { "rpadmin", "setgrade", "setmoney", "setbank", "warn", "freeze", "spectate", "tickets" },
    HiddenCommands = {},                    -- دستورهایی که هرگز در لیست نیایند
    PlayerColor = { 238, 244, 248 },
    SystemColor = { 0, 229, 255 },
    ErrorColor = { 255, 76, 92 },
}
