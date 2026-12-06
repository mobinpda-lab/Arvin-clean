# ARVIN — Defect Register
**تنها دفتر رسمی عیب‌ها و کارهای باقی‌مانده | Snapshot: 2026-12-06**

## P0 — موانع انتشار و ایمنی داده
| ID | مورد | شواهد/وضعیت | شرط بسته‌شدن |
|---|---|---|---|
| P0-01 | Build دقیق SHA | Push run [47651672733](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/47651672733): Guard، Trace، Async، Debug/Release APK و Shardهای 0,1,2,3,5 موفق؛ Shard4 و Analyze در حال اجرا. PR run [47651678142](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/47651678142): Debug APK به علت Maven HTTP429 شکست؛ Release و پنج Shard موفق؛ Analyze و Shard4 در حال اجرا. | Analyze و ۶ Shard و Debug/Release روی یک SHA نهایی موفق شوند. 429 زیرساختی است اما Gate باید دوباره سبز شود. |
| P0-02 | Device Smoke ناقص | Run [47651678179](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/47651678179): Home، SQL migration، SQL persistence، Quick Capture موفق؛ People و Backup/Restore در حال اجرا؛ Calendar و Reminder Window در صف. | هر ۸ سناریو و Artifactها روی SHA واحد موفق و بازبینی شوند. |
| P0-03 | COMMAND 20-E | Run [47651678165](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/47651678165): storage-persistence موفق؛ complete-evidence در حال اجرا. | گیت شواهد کامل و هم‌SHA با Build/Smoke. |
| P0-04 | SQLite Backup/Restore مستقل A→B | [Issue #3619](https://github.com/mobinpda-lab/Arvin-clean/issues/3619). Commit `d3608e1` فقط انتظار تست Rollback را به وضعیت ادغام‌شده پیش از خطا اصلاح کرده؛ Shard4 هنوز نهایی نشده. | فایل مستقل A→B، parity کامل Entity/NULL/metadata/catalog/relation، reopen، Restore تکراری بدون Duplicate، FK/Integrity و Rollback دقیق به وضعیت قبل از خطا. |
| P0-05 | Backup رمزگذاری‌شده و علت Timeout | [Issue #3671](https://github.com/mobinpda-lab/Arvin-clean/issues/3671). Trace JSONL در زیرساخت Build موجود و Trace job موفق شده؛ علت Timeout رمزگذاری هنوز با Trace عملیاتی اثبات نشده است. | رمز اشتباه بدون Write، موفقیت دقیقاً یک Write، بازیابی خطا و آزادشدن Busy state. رمز و داده کاربر در Log ممنوع. |
| P0-06 | Migration و M2M | Main در اسناد REV10 با Schema v7 ثبت شده؛ PRهای #3384/#3463 زنجیره تاریخی v19/v20 هستند. Migration ترتیبی و Repository integration کامل پذیرفته نشده‌اند. | بررسی Schema واقعی، Migration ترتیبی فایل‌محور، حفظ ID/Legacy/Relation، Rollback/Retry و parity. |
| P0-07 | گراف روابط در Restore | ممیزی منبع قبلی خطر عدم تطبیق Center↔Project و Project↔Category هنگام Restore را ثبت کرده؛ باید بعد از اصلاحات اخیر دوباره روی کد فعلی بررسی شود. | مالک یکتای Edgeها، ترتیب امن Restore و اثبات parity/rollback. |
| P0-08 | حذف مسیرهای موازی | GitHub در دو صفحه ۱۴۴ PR باز نشان داد؛ فقط #3495 مجاز است، ۱۴۳ PR دیگر قرنطینه‌اند. | ممیزی Unique Commit؛ بازیابی موارد مفید در #3495؛ بستن PRهای غیررسمی؛ حذف شاخه فقط بعد از حفظ تاریخچه. |
| P0-09 | پذیرش نهایی و تأیید مالک | [Issue #2102](https://github.com/mobinpda-lab/Arvin-clean/issues/2102) باز است؛ #1901 منبع تاریخی Regression است. | Golden Flow، Device واقعی، Backup/Restore، Calendar و UI پذیرفته شوند؛ سپس تأیید صریح مبین. |

## P1 — تکمیل محصول و UX
- **P1-01 Home:** پنج فیلتر Time/Center/Project/Category/Tag، OR داخل بُعد و AND بین ابعاد، اولویت کار عقب‌افتاده و شواهد RTL/device.
- **P1-02 People:** UI کامل مدیریت Person، exclusion/tombstone، لینک Task/Follow-up و Backup/Restore؛ Persistence تنها کافی نیست.
- **P1-03 Checklist/Recurrence:** چک‌لیست روزانه و تکرارشونده، فعال/غیرفعال، Occurrence، تکمیل و تاریخچه.
- **P1-04 Calendar:** ویرایش همان رویداد، مجوزها، بازیابی لینک خراب، جلوگیری از رویداد تکراری، Restart و Restore.
- **P1-05 Typography/RTL:** Vazirmatn و وزن‌های 300/400/500/600/700، اعداد و متن ترکیبی، نمایشگر کوچک/بزرگ و تست دیداری روی دستگاه.
- **P1-06 Report Center:** فیلترها، تاریخچه Follow-up، خروجی فارسی/Jalali، Scroll و Export.
- **P1-07 Task Form:** آیکون تقویم و ساعت کنار هم؛ همان Universal Arvin Time Picker؛ آزمون Keyboard/Scroll/Validation.

## P2 — حاکمیت و سخت‌سازی Release
- Canonical branch در حال حاضر ۱۴ فایل Workflow دارد؛ Main دارای ۲۳ فایل است. ادعای قدیمی «۹ Workflow» در توضیحات PR #3495 قدیمی است.
- برای یک SHA هم Push و هم PR Build اجرا می‌شوند؛ باید شواهد در یک مسیر واحد تجمیع شوند، بدون حذف محافظت PR.
- ممیزی کامل Branch inventory و ارتباط Branch→PR تکمیل نشده؛ عدد تاریخی ۱٬۴۳۹ شاخه آمار زنده امروز نیست.
- SHA-256، Provenance، APK unsigned داخلی در برابر Release امضاشده، نصب/ارتقا/بازیابی و تحویل باید ثبت شوند.
- Snapshotهای قدیمی باید به این Control Plane ارجاع دهند و مرجع موازی نباشند.

## نمونه‌های مسیرهای غیرمجاز و قرنطینه
- #3609 تا #3639: زنجیره‌های stacked برای Explicit NULL، Backup/Restore، Home و Unknown Envelope.
- #3556 تا #3575 و #3564: مسیرهای چندگانه UI/Design/Person/Font و Tracker.
- #3548: PR مستقل با Base شاخه Canonical.
- #3470، #3463، #3384، #3366، #3364، #3356: زنجیره‌های Migration/Editor/Font غیرمبتنی بر مسیر Canonical.
- #3601 و #3052: PRهای مستقیم به Main؛ مجوز ادغام ندارند.
- #1901: منبع Regression تاریخی؛ مسیر توسعه دوم نیست.
- PRهای قدیمی Calendar/Reminder/Font/Taxonomy/Release نیز فقط بعد از ممیزی Unique Commit تعیین تکلیف می‌شوند.

[فهرست زنده PRهای باز در GitHub](https://github.com/mobinpda-lab/Arvin-clean/pulls?q=is%3Aopen) مرجع فهرست لحظه‌ای است. شمار ۱۴۴، Snapshot تاریخ 2026-12-06 است، نه تضمین تعداد فعلی.

## قانون بستن
هیچ PR بسته یا Branch حذف نشود مگر Unique Commit، تست، تصمیم، مستند و Artifact آن بررسی و موارد مفید به `recovery-02/main-based-integration` منتقل شده باشد. بستن PR به معنی مجوز حذف Branch نیست. هیچ توسعه جدیدی روی مسیر قرنطینه انجام نشود.
