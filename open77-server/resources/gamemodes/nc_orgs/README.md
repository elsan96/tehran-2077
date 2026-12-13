# nc_orgs

بیزینس‌ها و گنگ‌ها: سازمان، اونر، اعضا با رتبه، حساب بانکی سازمان، duty و حقوق ثابت. فعلا فقط سمت سرور (بیس، انبار و گاراژ در بسته‌های B و D می‌آیند).

- **نیاز دارد:** `rp_economy` (پول، API اتمیک)، `rp_bank`. اختیاری: `rp_jobs` (شغل دولتی)، `rp_identity` (اسم RP)، `nc_core` (لاگ، rate limit، قالب پول).
- **دسترسی:** فقط `database.access`.

## قوانین
- هر نفر حداکثر **یک بیزینس و یک گنگ** هم‌زمان دارد.
- بیزینس شغل است و گنگ نیست. کسی که شغل دولتی (`rp_jobs`: NCPD و Trauma) دارد وارد بیزینس نمی‌شود؛ اگر بعدا شغل دولتی بگیرد از بیزینس خارج می‌شود (`DropBusinessOnGovJob`).
- بالاترین رتبه = اونر، فقط یک نفر. اونر فقط با `transfer` یا `orgadmin setowner` عوض می‌شود.
- **برداشت از حساب سازمان فقط با اونر.** واریز برای همه‌ی اعضا.
- حقوق ثابت هر `Payroll.intervalMinutes` دقیقه، فقط برای عضو on duty بیزینس، از حساب همان بیزینس به حساب بانکی کارمند. حساب خالی = حقوق نیست.
- پول با API اتمیک `rp_economy` (`pay`) جابه‌جا می‌شود: همه یا هیچ.
- حساب هر سازمان در rp_bank اسمش `org_<id>` است.

| رتبه | بیزینس | گنگ |
|---|---|---|
| 6 | اونر | - |
| 5 | مدیر | پدرخوانده (اونر) |
| 4 | لیدر | عموخوانده |
| 3 | کارمند باسابقه | برادرخوانده |
| 2 | کارمند | پسرخوانده |
| 1 | کارمند تازه‌کار | راننده |
| 0 | کارآموز | پادو |

حداقل رتبه‌ی هر کار (استخدام، اخراج، ترفیع، دیدن اعضا و موجودی) در `server/config.lua` → `Kinds.<kind>.minRank`.

## دستورها
| دستور | کار |
|---|---|
| `/biz` یا `/gang` | اطلاعات و راهنما |
| `/biz members` | لیست اعضا (آنلاین/آفلاین، سر کار) |
| `/biz hire <id>` | استخدام کسی که در ۵ متری است، با رتبه‌ی 0 |
| `/biz fire <id>` | اخراج (فقط رتبه‌ی پایین‌تر) |
| `/biz promote <id>` / `demote <id>` | یک رتبه بالا/پایین (نه تا رتبه‌ی خودتان) |
| `/biz duty` | سر کار رفتن/خارج شدن (فقط بیزینس) |
| `/biz balance` | موجودی حساب سازمان |
| `/biz deposit <مبلغ> [bank\|cash]` | واریز |
| `/biz withdraw <مبلغ> [bank\|cash]` | برداشت (فقط اونر) |
| `/biz transfer <id>` | واگذاری مالکیت (فقط اونر، ۵ متر) |
| `/biz leave` | خروج (اونر نمی‌تواند) |
| `orgadmin create <business\|gang> <id> <نام>` | ساخت سازمان (ادمین با ACL `command.orgadmin` یا کنسول) |
| `orgadmin setowner <id> <playerId>` | تعیین اونر |
| `orgadmin setmember <playerId> <id> [رتبه]` / `setmember <playerId> none <business\|gang>` | افزودن/حذف عضو |
| `orgadmin delete <id>` / `orgadmin list` | حذف (پول در حساب می‌ماند) / لیست |

## exports (سرور، داخل pcall)
```lua
exports.nc_orgs:getOrg(playerId, "business")   -- { id, kind, label, rank, rankLabel, isOwner, society } | nil
exports.nc_orgs:onDuty(playerId)               -- boolean
exports.nc_orgs:orgInfo(orgId)                 -- { id, kind, label, society, ownerRank } | nil
exports.nc_orgs:hasRank(playerId, orgId, min)  -- boolean
```
رویدادها (`TriggerEvent`): `nc_orgs:changed (playerId, kind, orgId|nil, rank|nil)`، `nc_orgs:duty (playerId, orgId, on)`.

## جدول‌ها
`nc_orgs` (سازمان‌ها، ستون‌های بیس برای بسته‌ی B) و `nc_org_members` (کلید: identifier + kind). `install.sql` همان چیزی است که ریسورس خودش می‌سازد.

## آیکون روی نقشه (0.3.0)
هر بیزینسی که بیسش با `orgadmin setbase <id>` ساخته شود، برای همه‌ی بازیکن‌ها یک آیکون روی نقشه‌ی خود بازی می‌گیرد (عنوان = اسم بیزینس). آیکون پیش‌فرض `default` است؛ در `client/config.lua` → `MapPin.sprite` عوض می‌شود. گنگ‌ها پیش‌فرض آیکون ندارند (`server/config.lua` → `MapPinKinds`). `clearbase` و `delete` آیکون را برمی‌دارند. دسترسی جدید: `ui.vanilla.map`.
