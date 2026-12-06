# ARVIN — Decision Log
**تنها دفتر رسمی تصمیمات | مالک محصول: مبین | تاریخ تثبیت: 2026-12-06**

وضعیت‌ها: APPROVED=تصمیم صریح مالک؛ SUPERSEDED=تصمیم قدیمی جایگزین‌شده؛ IMPLEMENTED=تغییر در کد وجود دارد؛ VERIFIED=شاهد موفق روی SHA دقیق؛ PROPOSAL=فاقد مجوز اجرا؛ NEEDS OWNER DECISION=نباید حدس زده شود.

| ID | تاریخ/مرجع | تصمیم | وضعیت | مرز اجرا |
|---|---|---|---|---|
| DEC-001 | REV10 | آروین یک محصول مستقل Local-First و Offline-capable است. | APPROVED | داده اصلی محلی است. |
| DEC-002 | 2026-11-10 | Sync چنددستگاهی P2P/LAN/Cloud/Dropbox/Remote متوقف است. | APPROVED | طرح قبلی P2P فاز۱ و Cloud فاز۲ SUPERSEDED است. |
| DEC-003 | REV10 / تصمیم مالک | یک SQLite canonical، SQL-only و یک مالک برای هر Entity/Relation. | APPROVED | Storeهای قدیمی باید مهاجرت/تطبیق شوند؛ DB موازی ممنوع. |
| DEC-004 | 2026-10-10 | Project، Category و Tag جدا هستند؛ Group فقط مترادف Category است. | APPROVED | Group Entity/Store/Table ممنوع. |
| DEC-005 | 2026-11-14 و تأییدهای بعدی REV10 | Center↔Project و Project↔Category چندبه‌چند؛ Task→Center/Project/Category هرکدام اختیاری ۰..۱؛ Task↔Tag چندتایی. | APPROVED | Migration/Repository/UI/Backup هنوز جداگانه باید پذیرفته شوند. |
| DEC-006 | REV10 | Due Date، Reminder، Recurrence/Occurrence و Follow-up History مستقل‌اند. | APPROVED | از Follow-up تاریخی Reminder یا Calendar event مصنوعی نساز. |
| DEC-007 | REV10 | Follow-up تاریخچه Append-only است و Legacy fields تا Migration مصوب حفظ می‌شوند. | APPROVED | حفظ تاریخچه و سازگاری الزامی است. |
| DEC-008 | 2026-11-21 | Home پنج فیلتر Time/Center/Project/Category/Tag دارد؛ OR داخل هر بُعد و AND بین ابعاد. | APPROVED | مدل چهار فیلتر/گروه‌بندی قدیمی SUPERSEDED است. |
| DEC-009 | Issue #2974 / تصمیم جدید مالک | فونت رسمی UI فقط Vazirmatn؛ VazirHarf و System fallback مجاز نیستند. | APPROVED | وزن‌های 300/400/500/600/700 مطابق Architecture. |
| DEC-010 | 2026-11-21 | Primary Blue رسمی #4169A1 است و نباید بی‌اجازه تغییر کند. | APPROVED / OWNER-LOCKED | #4A4CAB در تعارض، SUPERSEDED است. |
| DEC-011 | REV10 UX | آیکون ساعت و تقویم در فرم Task کنار هم؛ استفاده از Universal Arvin Time Picker موجود. | APPROVED | Picker دوم ممنوع. |
| DEC-012 | REV10 | Checklist و Recurrence روی Task/SQLite canonical می‌مانند. | APPROVED | چک‌لیست آماده‌سازی روزانه اولویت بالا است؛ DB دوم ممنوع. |
| DEC-013 | REV10 | People، Follow-up، Reminder، Calendar، Home، Report Center، Note، Template و Backup/Restore اجزای یک محصول‌اند. | APPROVED | سطح UI جدا ممکن است؛ Data Core موازی نه. |
| DEC-014 | REV10 | Backup/Restore باید ID، metadata، NULL، Catalog، Relation، History و Rollback را حفظ کند. | APPROVED | A→B مستقل و رمزگذاری هنوز پذیرفته نشده‌اند. |
| DEC-015 | 2026-12-06 | فقط یک شاخه Canonical Development و یک PR رسمی برای Main. | APPROVED — دستور فعلی مالک | فقط #3495 و recovery-02/main-based-integration مجازند. |
| DEC-016 | REV10 | بدون تأیید صریح مالک: Main merge، Release، Deploy و تغییر DB واقعی ممنوع. | APPROVED | وضعیت فعلی NO-GO است. |
| DEC-017 | REV10 | NIRA از آروین مستقل است و در این مأموریت تغییر نمی‌کند. | APPROVED | محدوده فقط Arvin-clean. |

## تصمیمات جایگزین‌شده
- P2P فاز۱/Cloud فاز۲: با DEC-002 جایگزین شد.
- مدل تک‌والدی Center→Project و Project→Category: با DEC-005 جایگزین شد.
- Home چهار فیلتر: با DEC-008 جایگزین شد.
- فونت‌های چندگانه/VazirHarf/System fallback: با DEC-009 جایگزین شد.
- Primary #4A4CAB: با DEC-010 جایگزین شد.
- «Parallel by default»: با DEC-015 جایگزین شد.

## مواردی که نباید حدس زده شوند
- Sync آینده تا دستور جدید مالک متوقف می‌ماند.
- جزئیات نهایی کلید امضای Release و مقصد توزیع باید در فرایند تحت کنترل مالک مشخص شوند؛ هیچ Secret یا مقصدی حدس زده نمی‌شود.
- هر تغییر در Cardinality، فونت، رنگ، Home filters، معماری داده یا مسیر واحد توسعه به Decision ID و تأیید صریح جدید نیاز دارد.

هر تصمیم جدید باید ID، تاریخ، متن دقیق، مرجع اختیار، دامنه، تصمیم جایگزین‌شده، اثر معماری، تست‌ها و Migration/Rollback را ثبت کند. تاریخچه پاک نمی‌شود.
