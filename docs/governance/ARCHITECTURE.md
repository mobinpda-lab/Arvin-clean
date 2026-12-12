# ARVIN — Official Architecture Reference
**ID:** ARVIN-ARCH-001 | **Owner:** Mobin | **Status:** جهت معماری مصوب؛ پذیرش پیاده‌سازی جداگانه است.

این تنها مرجع فعال معماری است؛ ADRها و طرح‌های قدیمی فقط سابقه و شاهد هستند.

## اصول پایه
- یک محصول یکپارچه، Persian-first، RTL-first، Local-First و قابل استفاده آفلاین.
- داده پایدار فقط در یک SQLite canonical با SQL/Drift؛ برای هر Entity و Relation دقیقاً یک مالک Persistence.
- هیچ دیتابیس موازی، Shadow Repository، موتور Task دوم، Storage اختصاصی Feature یا منبع حقیقت رقیب مجاز نیست.
- Sync چنددستگاهی P2P/LAN/Cloud/Dropbox/Remote فعلاً **SUSPENDED** است؛ اجرای آن نیازمند مجوز جدید مالک است.
- حفظ ID، تاریخچه، NULL صریح، فیلدهای ناشناخته و تمام ارتباطات در Save/Migration/Backup/Restore الزامی است.

## مدل دامنه و روابط
- موجودیت‌های Taxonomy فقط Project، Category و Tag هستند؛ «گروه» مترادف Category است، نه موجودیت چهارم.
- Center ↔ Project: چندبه‌چند.
- Project ↔ Category: چندبه‌چند.
- Task → Center، Project و Category هرکدام مستقل و اختیاری ۰..۱.
- Task ↔ Tag: صفر تا چند.
- Task می‌تواند مستقل و بدون Center/Project/Category باشد.
- حذف یک Edge نباید Endpoint یا Edgeهای نامرتبط را حذف کند؛ رابطه گمشده از روی نام/برچسب/متن Task حدس زده نشود.
- Center، Project، Category و Edgeهای Project↔Category هرکدام فقط یک مالک CRUD/Persistence داشته باشند.

## Task، Follow-up، Reminder و Calendar
- Due Date کار، Task Reminder، Recurrence/Occurrence و تاریخچه Follow-up مفاهیم جدا هستند.
- Reminder مستقل از Due Date است؛ از Follow-up تاریخی Reminder مصنوعی ساخته نشود.
- Follow-up تاریخچه عملیاتی Append-only است؛ ثبت جدید نباید سوابق قبلی را جایگزین کند.
- فیلدهای Legacy Follow-up تا تصمیم و Migration جداگانه حفظ شوند.
- reminderDate قدیمی Follow-up به‌تنهایی نباید کارت مستقل Calendar ایجاد کند.
- Calendar از Due Date و Reminder مستقل استفاده می‌کند؛ لینک تقویم خارجی باید ID پایدار داشته باشد و با Edit/Retry/Restore رویداد تکراری نسازد.
- آلارم Reminder مستقل از Sync تقویم خارجی است.

## Checklist، Recurrence، Note و Template
- Checklist و وضعیت فعال/غیرفعال آن باید از Editor تا SQL، Home/Detail، Report و Backup/Restore حفظ شود.
- Recurrence definition و Occurrence تولیدشده جدا هستند؛ تاریخچه اجرا در Restore نباید بازتولید یا حذف شود.
- چک‌لیست‌های آماده‌سازی روزانه/تکرارشونده (از جمله آماده‌سازی مدرسه در صبح) اولویت محصول‌اند، اما روی همان Task/Data Core می‌مانند.
- Simple Note و Checklist/To-do تجربه ورود متفاوت دارند، نه دیتابیس یا مدل رقیب.
- Task Template تعریف قابل استفاده مجدد است، نه Task اجرایی؛ تاریخچه اجرای قبلی در Task جدید کپی نمی‌شود.

## Persistence و Migration
- SQLite canonical تنها منبع داده پایدار است. رکوردهای قدیمی SharedPreferences بدهی سازگاری/مهاجرت‌اند، نه مجوز معماری موازی.
- Migration باید از Schema واقعی Main به‌صورت ترتیبی، نسخه‌دار، Idempotent، Transactional و با Fixture فایل‌محور باشد. Migration تاریخی ساختگی یا No-op برای پرکردن شماره نسخه ممنوع.
- حفظ ID، NULL در برابر Missing، فیلد ناشناخته، Catalog، Edge، Recurrence، Follow-up و Calendar-link اثبات شود.
- Rollback باید دقیقاً State مقصد پیش از خطا را برگرداند.
- روی دیتابیس واقعی کاربر آزمایش تخریبی انجام نشود.

## Backup / Restore
- Backup از SQLite مستقل A و Restore به فایل مستقل B.
- اثبات کامل Entity/Metadata/NULL/Catalog/Relation parity، بازگشایی فایل، Restore تکراری بدون Duplicate، FK/Integrity و Rollback پس از Write واقعی.
- روابط Center↔Project و Project↔Category، Person exclusions/tombstones، Task/Reminder/Follow-up/Checklist/Occurrence و IDها حفظ شوند.
- Backup رمزگذاری‌شده: رمز اشتباه = بدون Write؛ موفقیت = دقیقاً یک Write؛ بازیابی خطا و آزادشدن Busy state. رمز و اطلاعات کاربر هرگز Log نشود.

## UI و طراحی
- فارسی‌محور، RTL، آرام، مینیمال و مناسب استفاده روزمره.
- فونت رسمی کل UI: **Vazirmatn**؛ VazirHarf فونت پیش‌فرض یا Fallback نیست و فونت سیستم نباید بی‌صدا جایگزین شود.
- نقش وزن‌ها: Light 300 متن فرعی؛ Regular 400 متن اصلی؛ Medium 500 منو/دکمه؛ SemiBold 600 تأکید؛ Bold 700 تیتر.
- رنگ Primary Blue رسمی: **#4169A1**؛ رنگ‌های قدیمی مانند #4A4CAB در تعارض با این تصمیم مرجع نیستند.
- Home پنج بُعد فیلتر دارد: Time، Center، Project، Category، Tag. داخل هر بُعد OR و بین ابعاد AND؛ کارهای عقب‌افتاده در اولویت زمانی.
- Home و Report Center دو سطح مجزا هستند.
- آیکون تقویم و ساعت در فرم‌های ایجاد/ویرایش Task کنار هم بمانند.
- فقط از Universal Arvin Time Picker موجود استفاده شود؛ Picker یا موتور تاریخ/زمان دوم ساخته نشود.
- RTL، ترکیب فارسی/لاتین، اعداد فارسی/لاتین، نمایشگر کوچک/بزرگ و دسترس‌پذیری باید روی دستگاه پذیرفته شوند.

هر تغییر باید مالک داده، Cardinality، سازگاری، Migration/Rollback و ردیف‌های پذیرش مرتبط را مشخص کند. ساخت Store/DB/Scheduler/Calendar Engine یا مسیر توسعه دوم ممنوع است مگر با تصمیم صریح و جدید مبین.
