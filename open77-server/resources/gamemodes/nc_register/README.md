# nc_register

فرم فارسی ثبت‌نام شهروندی (WebUI راست‌به‌چپ، تم نئونی سرور) به‌جای فرم انگلیسی `rp_identity`.

- **نصب:** `"nc_register"` را بعد از `rp_identity` در `resources.load` بگذار و ری‌استارت کن. `rp_identity` باید نسخه‌ی پچ‌شده‌ی این repo باشد (`EXTERNAL_FORM = true` در `client/main.lua`).
- **فیلدها:** نام (اجباری)، نام خانوادگی (اختیاری)، تاریخ تولد میلادی (روز/ماه/سال، سن ۱۸ تا ۹۰)، Life Path (Nomad، Street Kid، Corpo). جنسیت خودکار از نوع بدن کاراکتر (`Open77.appearance.captureBody().family`)؛ اگر خوانده نشد، فرم انتخاب نشان می‌دهد.
- **تنظیمات:** `client/config.lua` (زبان، لایه‌ی صفحه، تاخیر باز شدن، Life Pathها). متن‌ها: `client/locales/fa.lua` و `en.lua`.
- **امنیت:** این ریسورس فقط نمایش است. پاسخ‌ها با event محلی `nc_register:submit` به کلاینت `rp_identity` و از آنجا به سرور می‌روند؛ همه‌ی قانون‌ها (نام، تاریخ، سن، مقدارهای مجاز، ثبت تکراری) در `rp_identity/server/main.lua` است.
- **Eventهای محلی (کلاینت):** `nc_register:open` / `refused(fields)` / `done(id)` از rp_identity، و `nc_register:submit(form)` / `closed(outcome)` به rp_identity.
- **دستور:** `/carte` (از rp_identity) فرم را دوباره باز می‌کند. Escape یا «بعداً» فرم را می‌بندد و rp_identity هر ۶۰ ثانیه یادآوری می‌کند.
- **Permissions:** `local.events`، `player.appearance.read`.
