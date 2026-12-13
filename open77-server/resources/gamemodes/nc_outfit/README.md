# nc_outfit

اولین باری که یک کاراکتر وارد شهر می‌شود، روی اسلات‌های **خالی** یک تی‌شرت ساده و یک شلوار ساده می‌پوشاند (برای مرد و زن، بدون کفش). لباسی که بازیکن خودش پوشیده عوض نمی‌شود. لباس زیر دست نمی‌خورد.

- **نصب:** `"nc_outfit"` در `resources.load` (بعد از `open77_appearance` و `open77_equipment`)، بعد ری‌استارت.
- **تنظیمات:** `server/config.lua`: `Default` (اسلات → رکورد)، `DelaySeconds`، `Retry`، `KvpPrefix`.
- **روش کار:** `onPlayerReady` → چند ثانیه صبر → `Open77.clothing.requestSnapshot` → اسلات‌های خالی با `Open77.clothing.set` پر می‌شوند → هویت بازیکن (`Open77.players.identifier`) در `Open77.kvp` علامت می‌خورد تا دفعه‌های بعد کاری نکند.
- **امنیت:** فقط سرور. کلاینت هیچ event ای نمی‌فرستد.
- **برای دادن دوباره به یک نفر:** کلید `given:<identifier>` را از kvp این ریسورس پاک کن.
- **تازه کردن بدن:** بعد از پوشاندن، مثل اتاق پرو یک لباس موقت (`setTemporaryOutfit`) گذاشته و برداشته می‌شود تا لباس درست روی بدن بنشیند (`Refresh` در config).
- **لاگ مورد انتظار:** `[nc_outfit] player N: default outfit applied to K empty slot(s)`
