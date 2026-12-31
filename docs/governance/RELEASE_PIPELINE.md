# ARVIN — Single Release Pipeline
**قرارداد Pipeline واحد | وضعیت فعلی: BLOCKED / NO-GO**

فایل‌های Workflow می‌توانند کارهای محدود اعتبارسنجی انجام دهند، اما همگی مراحل همین یک Pipeline هستند، نه مسیرهای انتشار مستقل.

## مسیر و قفل SHA
- Source: HEAD دقیق شاخه `recovery-02/main-based-integration` در PR #3495 به مقصد `main`.
- هر مرحله Repository، PR، Branch، SHA، Run ID، Attempt، Artifact و نتیجه را ثبت کند.
- شواهد Parent/Sibling/Old SHA پذیرفته نیست.
- اجرای تکراری Push و PR برای یک SHA باید به یک مجموعه شواهد واحد تبدیل شود.

## مراحل اجباری به ترتیب
۱. **Governance/Path Guard:** مخزن، Base=main، شاخه Canonical، PR #3495 و SHA دقیق تأیید شوند.
۲. **Static Quality:** قفل وابستگی‌ها، Analyze و هر شش Shard؛ هیچ Shard حذف یا تضعیف نشود.
۳. **Trace/Async:** آزمون Async Runner و Trace JSONL واقعی و امن؛ Trace ساختگی ممنوع.
۴. **APK:** Debug و Release روی همان SHA؛ بررسی فونت‌ها، محتوا، Provenance و unsigned بودن APK داخلی.
۵. **Persistence:** Follow-up file-backed و COMMAND 20-E شامل persistence/restart/cleanup و complete-evidence.
۶. **Calendar:** Provider، ویرایش همان رویداد، لینک پایدار، مجوز و عدم تکرار.
۷. **Device Smoke:** هر ۸ سناریو: Home، People، Quick Capture، Backup/Restore، SQL persistence، SQL migration، Calendar، Reminder Window؛ Artifactها بازبینی شوند.
۸. **Data Safety:** SQLite A→B مستقل، Restore تکراری، parity کامل، FK/Integrity، Rollback، Backup رمزگذاری‌شده و بازیابی خطا.
۹. **Golden Flow و Device واقعی:** Task، تاریخ/ساعت، Checklist، Recurrence، Follow-up، Reminder، Calendar، People، Report، RTL، Keyboard/Scroll/Error.
۱۰. **Final-head Validation:** فقط پس از موفقیت مراحل قبلی و روی همان SHA.
۱۱. **Manual Owner Gate:** بازبینی شواهد و اجازه صریح مبین برای Merge/Release. Merge خودکار ممنوع.

## Workflowهای موجود و نقش آن‌ها
Canonical branch در حال حاضر ۱۴ فایل Workflow دارد؛ Main تعداد ۲۳ فایل دارد. نقش‌های اصلی:
- `.github/workflows/build.yml`: Guard، Analyze، شش Shard، Trace، Async و Debug/Release APK.
- `.github/workflows/device-smoke.yml`: هشت سناریوی Smoke.
- `.github/workflows/follow-up-file-persistence.yml`: Persistence فایل‌محور.
- `.github/workflows/command-20c-storage-persistence.yml`: Storage/restart/cleanup و complete-evidence.
- `.github/workflows/calendar-provider-acceptance.yml`: پذیرش Calendar.
- `.github/workflows/arvin-governance-validation.yml`: قراردادهای حاکمیتی.
- `.github/workflows/zero-dollar-environment-smoke.yml`: آمادگی محیط.
- `.github/workflows/final-head-release-validation.yml` و `.github/workflows/release-closure.yml`: اعتبارسنجی نهایی و Release Closure دستی.
- Workflowهای Migration/Compatibility فقط شاهد و تست محدود هستند، نه مسیر انتشار دوم.

این مجموعه ۱۴تایی هنوز روی Main فعال نشده؛ تا Merge مصوب، Main همان ۲۳ Workflow را دارد. حذف/غیرفعال‌سازی Workflow فقط پس از بررسی وابستگی‌ها و شواهد مجاز است.

## Artifact و امنیت
- Run ID و Artifactهای متصل به SHA نهایی حفظ شوند.
- SHA-256 برای APK و بسته تحویلی ثبت شود.
- APK Release داخلی CI unsigned است مگر مرحله امضای تحت کنترل مالک صریحاً اجرا شود.
- کلیدها و Passphrase فقط در Secretهای امن؛ هرگز در Source/Log/Issue/Artifact نباشند.
- نصب، ارتقا، Backup/Restore و Recovery روی دستگاه‌های پشتیبانی‌شده بررسی شوند.
- Tag/Release تاریخی معتبر حذف نشود.

## Fail-Closed
هر Gate شکست‌خورده، Pending، Queued، Cancelled، Missing، Stale-SHA یا بازبینی‌نشده مانع Promotion است. HTTP429 زیرساختی می‌تواند به‌عنوان خطای محیط طبقه‌بندی شود، اما Gate همچنان نیازمند اجرای موفق مجدد روی همان SHA است.

## Snapshot پیش از Commit این اسناد
- Governance، Calendar Provider و Follow-up File Persistence: موفق.
- Push Build: Guard، Trace، Async، Debug/Release و Shardهای 0,1,2,3,5 موفق؛ Shard4 و Analyze در حال اجرا.
- PR Build: Debug به علت Maven HTTP429 شکست؛ Release و پنج Shard موفق؛ Analyze و Shard4 در حال اجرا.
- Device Smoke: ناقص؛ People/Backup-restore در حال اجرا؛ Calendar/Reminder در صف.
- COMMAND 20-E: storage-persistence موفق؛ complete-evidence در حال اجرا.
- Zero Dollar Environment Smoke: Pending.

Commit مستندات SHA را تغییر می‌دهد؛ هیچ‌یک از این نتایج به SHA جدید منتقل نمی‌شود.


## Live pipeline checkpoint — 2026-12-15

- Code candidate before this checkpoint documentation commit: 9635f451bf45bef4a22b0058f818a51e31baf839.
- Main: 45e4202b03a434459e4c021a04efa7e8396359db; PR #3495 OPEN / DRAFT / UNMERGED.
- Current exact-SHA Build Push 49473574392 and PR 49473581359 are QUEUED. Governance PR 49473581373 is SUCCESS; Push 49473574353 is QUEUED. All other current Push/PR technical gates remain QUEUED or PENDING.
- Older SHA 524ac79: Analyze, APK Debug/Release, Async Runner, test shards 0–3 and all-test-files diagnostic passed; test shard 5 failed, shard 4 remained in progress, Trace failed. Follow-up Persistence, Governance and Calendar Provider passed. Device Smoke and COMMAND 20-E remained incomplete.
- Older SHA b24c09d: ProjectStore file persistence itself passed in COMMAND 20-E evidence, but Calendar Link Process Restart failed and cleanup was not tested because the runner could not reliably install/start Android SDK/NDK/emulator/adb components.
- The Home Details and Calendar interaction test harnesses have been refined on the current branch; their result is pending.
- All previous-SHA evidence is diagnostic only. This documentation commit creates a new HEAD and requires a complete exact-SHA rerun.
- **Promotion: BLOCKED / NO-GO.** No merge, signing, distribution or deployment.

