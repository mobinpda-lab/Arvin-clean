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
- Follow-up تاریخچه عملیاتی Task است؛ **Task Timeline دقیقاً همان Follow-up History** است، نه قابلیت یا منبع داده دوم.
- هر FollowUp یک رویداد تاریخی متعلق به همان Task است؛ ثبت پیگیری Task جدید نمی‌سازد. افزودن، سابقه جدید را به همان Task اضافه می‌کند؛ ویرایش مجاز همان ID را حفظ می‌کند.
- تمام نماهای تاریخچه Task از فهرست canonical یکسان با ترتیب newest-first و tie-break قطعی بر اساس ID نزولی استفاده می‌کنند؛ «آخرین پیگیری» خلاصه همان رکورد اول است.
- Due Date، Task Reminder، Recurrence/Occurrence و FollowUp.nextFollowUp/reminderDate زمان‌بندی آینده‌اند و در Task Timeline به‌عنوان رویداد گذشته نمایش داده نمی‌شوند.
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


## Project-based subject management and timeline — target contract (DEC-021)

- The existing Project is the canonical container for the subject-management use case; do not add a competing Subject entity/store.
- Project remains independent of Task existence. Project detail/information and canonical Notebook links belong to the existing SQLite data core.
- Preserve DEC-005 cardinalities exactly: Center↔Project M2M; Project↔Category M2M; Task→Center/Project/Category each optional 0..1; Task↔Tag 0..many.
- Follow-up remains Task-owned and append-only. Project timeline aggregates its related Task/Follow-up history; no Project-specific Follow-up engine.
- Each newly recorded FollowUp captures `projectIdAtEvent` inside its existing `extension_json` metadata. This is attribution metadata on the canonical event, not a copied event or new store. Explicit null means no Project was assigned at event time; a missing key means legacy attribution is unknown.
- Project timeline includes only FollowUps whose event-time Project ID equals the Project being viewed. Reassignment never moves old entries. Legacy entries without a snapshot remain visible in their Task timeline and are excluded from Project timelines with an explanatory notice.
- Project, Center and global timelines are projections, not separate history stores. Report Center remains analytical/filter/export UI; it may share source-query primitives with timeline projections but is not a timeline backend.
- Timeline item types must distinguish actual historical events from future plans/reminders. Never label a future due date, reminder or next action as completed history.
- Task reassignment must not silently reattribute old Follow-ups to a new Project. Define event-time Project attribution or canonical assignment history before implementation.
- Independent Project event persistence remains pending owner approval after auditing for an existing canonical event mechanism. Any proposal must specify stable IDs, append/edit/delete semantics, timestamp/timezone behavior, Backup/Restore, migration and rollback.
- Timeline projections must deduplicate by stable canonical event identity, including when one Project is linked to multiple Centers.
- These are target contracts, not claims of implementation or acceptance.



## Task Timeline = Follow-up History (DEC-022)

- In Arvin, **Task Timeline and Task Follow-up History are one and the same product/domain concept**, not two features or two histories.
- The timeline displayed inside a Task is the chronological presentation of that Task's canonical Follow-up entries. The Follow-up History is that same timeline.
- Each follow-up is one historical entry/event owned by its original Task. Multiple entries may belong to one Task and are ordered chronologically.
- Recording a follow-up (for example, a call, action, result, waiting update or status update) does not create a new Task unless the user explicitly creates a separate Task.
- Do not add a separate TaskTimeline table/entity/store, duplicate event records, second Follow-up engine, or parallel history UI/data owner. Reuse the existing canonical Follow-up persistence owner and stable record IDs.
- Preserve all earlier entries when adding a new follow-up. Follow-up history remains append-only under the existing approved data-integrity contract; supported in-place edits retain the stable FollowUp ID.
- Use deterministic newest-first ordering in Task Detail and the dedicated Task history page. The latest-follow-up summary must be derived from the first item of that same ordered list.
- A Task with no canonical FollowUp records has an empty Task Timeline even if createdAt, updatedAt, dueDate, reminderDate, recurrence or legacy followUpDate is populated.
- Keep the project/center/global aggregation semantics under DEC-021; DEC-022 does not redefine those broader projections.
- Task Due Date, Task Reminder, Recurrence/Occurrence and future planned actions remain separate concepts. They must not be misrepresented as past follow-up events.
- This is the required target contract, not proof of current implementation. Audit model, repository, SQL/migrations, UI, reports and Backup/Restore and verify exact-SHA tests before claiming completion.


## استاندارد یکپارچه تاریخ و ساعت فارسی — DEC-025

- یک تجربه مشترک تقویم شمسی و ساعت فارسی ۲۴ ساعته در تمام فیلدهای مرتبط استفاده می‌شود؛ انتخاب‌گر موازی یا موتور تاریخ/زمان دوم ممنوع است.
- تقویم شامل میانبرهای دیروز، امروز، فردا، پس‌فردا، آخر هفته، هفته آینده و تاریخ دلخواه است. انتخاب ماه و سال در یک پنل مشترک و با حرکت آزاد در محدوده معتبر کتابخانه تقویم انجام می‌شود.
- ساعت عقربه‌ای دوحلقه‌ای است: حلقه بیرونی ۱ تا ۱۲، حلقه داخلی ۱۳ تا ۲۳ و مقدار ۰۰؛ دقیقه‌ها با گام پنج‌دقیقه‌ای و ورود دقیق عددی ۰۰ تا ۵۹.
- «بدون ساعت» یک حالت داده‌ای واقعی است؛ لغو مقدار قبلی را حفظ می‌کند و تأیید مستقیم بدون انتخاب ساعت نیز تاریخ را بدون ساعت ثبت می‌کند.
- در مدل Task، تاریخ موعد و ساعت اختیاری آن در قرارداد JSON به‌صورت `dueDate` (فقط تاریخ) و `dueTime` (nullable) ذخیره می‌شوند. در SQLite نیز `due_date` و `due_time` ستون‌های مستقل‌اند.
- در TaskReminder، `date` فقط تاریخ و `time` ساعت اختیاری است؛ `time = null` به معنی یادآور تمام‌روز است. مقدار واقعی ۰۰:۰۰ با null متفاوت است.
- Schema v10 ستون `tasks.due_time` را اضافه می‌کند. مهاجرت v9→v10 باید transactional و retry-safe باشد، داده‌های قدیمی را به تاریخ/ساعت جدا تبدیل کند و JSON اصلی و تاریخ/ساعت Reminderهای تو‌در‌تو را نیز با حفظ فیلدهای ناشناخته به قرارداد جدید منتقل کند.
- ساعت اجرای اعلان یادآور تمام‌روز از تنظیم مستقل `allDayReminderHour/allDayReminderMinute` در AppSettings می‌آید؛ پیش‌فرض ۰۹:۰۰ است، قابل تنظیم و قابل Backup/Restore است و پس از تغییر باید آلارم‌ها دوباره زمان‌بندی شوند.
- Due Date، Reminder، Follow-up event و زمان پیگیری بعدی مستقل‌اند. Sync تقویم خارجی نیز نباید با زمان اجرای آلارم یکی شود.
- قانون overdue: موعد ساعت‌دار پس از گذشت لحظه انتخابی؛ موعد بدون ساعت پس از پایان روز؛ کار تکمیل‌شده هرگز overdue نیست.
- ساعت محصول بر مبنای IranClock و UTC+03:30 / Asia/Tehran است. تغییر این قرارداد یا پشتیبانی از منطقه زمانی دیگر نیازمند تصمیم و آزمون مستقل است.
