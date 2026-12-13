# nc_vehicles

مالکیت ماشین، کاردیلر، گاراژ عمومی و گاراژ سازمان (بیزینس و گنگ) با پنل فارسی.

- **نیاز دارد:** `open77_worldui`، `rp_economy`، `nc_orgs`، `nc_core`.
- **ادمین (ACL `command.vehadmin`):** `/vehadmin dealer set|spawn`، `/vehadmin garage add|spawn|remove <id>`، `/vehadmin orggarage set|spawn|remove <orgId>`، `/vehadmin list`.

## پارک با E روی جای خروج (0.3.0)
روی جای خروج هر گاراژ سازمان (همان نقطه‌ای که `/vehadmin orggarage spawn <orgId>` ثبت می‌کند) یک نقطه‌ی **Park vehicle** هست که فقط اعضای همان سازمان می‌بینند. ماشین سازمان را آنجا بیاورید و E بزنید: سرنشین‌ها پیاده می‌شوند و ماشین با ظاهرش به گاراژ برمی‌گردد.

- سرور همه‌چیز را دوباره چک می‌کند: عضویت، رتبه‌ی لازم ماشین، فاصله‌ی بازیکن و ماشین تا جای خروج (`Reach.park`، پیش‌فرض ۶ متر) و rate limit (`RateLimits.park`).
- اول ماشینی که بازیکن تویش نشسته، وگرنه نزدیک‌ترین ماشین سازمان روی همان نقطه.
- زمان‌های پیاده شدن در `server/config.lua` → `Park`.
