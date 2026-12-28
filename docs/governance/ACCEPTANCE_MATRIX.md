# ARVIN — Unified Acceptance Matrix
**تنها ماتریس پذیرش | Release: BLOCKED / NO-GO**

وضعیت‌ها: NOT ACCEPTED، PARTIAL، PASS ON EXACT SHA، BLOCKED، OWNER APPROVAL REQUIRED. «Implemented» به معنی «Accepted» نیست.

| ID | دامنه | شرط پذیرش | اولویت | وضعیت فعلی |
|---|---|---|---|---|
| A-01 | مسیر توسعه واحد | فقط شاخه Canonical و PR #3495؛ تعیین تکلیف ۱۴۳ PR دیگر | P0 | BLOCKED |
| A-02 | حاکمیت | شش مرجع یکتا و شواهد دقیق SHA | P0 | PASS ON EXACT SHA 0deda0603abb588be42e8184120dd4f80663055d — Governance Validation 50611347168 موفق |
| A-03 | Build/Quality | Analyze، شش Shard، Debug و Release روی SHA واحد | P0 | PASS ON EXACT SHA 0deda0603abb588be42e8184120dd4f80663055d — Build 50611347249؛ همه ۱۲ Job موفق |
| A-04 | Async/Trace | Async regression و Trace واقعی؛ بدون Hang پنهان | P0 | PASS ON EXACT SHA 0deda0603abb588be42e8184120dd4f80663055d — Async regression و Trace JSONL در Build 50611347249 موفق |
| A-05 | SQL-only | یک SQLite canonical و یک مالک برای هر داده/رابطه | P0 | NOT ACCEPTED؛ بدهی Legacy باقی است |
| A-06 | Migration | Migration ترتیبی، فایل‌محور، Idempotent، Transactional، parity و rollback | P0 | PASS ON EXACT SHA 0deda0603abb588be42e8184120dd4f80663055d برای Main v7→canonical v9-B؛ آزمون fixture واقعی v7 و مهاجرت فایل‌محور v8→v9 در Build موفق؛ مسیر v7→v20 همچنان خارج از مسیر مصوب و پشتیبانی‌نشده است |
| A-07 | M2M graph | Center↔Project، Project↔Category، Task optional links و Task↔Tag حفظ شوند | P0 | PARTIAL — migration و A→B backup parity روی a94473fb شواهد مثبت دارند؛ ممیزی کامل ownership/cardinality هنوز باز است |
| A-08 | Task persistence | فیلدها، زمان تکمیل، لینک‌ها، Tag، Checklist، NULL و metadata حفظ شوند | P0 | PARTIAL |
| A-09 | Follow-up | تاریخچه Append-only، ID، waiting state و unknown fields حفظ شوند | P0 | PARTIAL — Follow-up File Persistence 50611347157 روی SHA فعلی PASS؛ پذیرش کامل DEC-022/A-38 همچنان جداست |
| A-10 | Reminder | Reminder مستقل، چندگانه، Alarm، Edit/Delete و Restart | P0 | PARTIAL — Reminder-window Device Smoke روی a94473fb PASS؛ ماتریس کامل edit/delete/restart هنوز باز است |
| A-11 | Calendar | Due Date/Reminder، ویرایش همان رویداد، لینک پایدار، مجوز، Restart، عدم Duplicate | P0 | PASS ON EXACT SHA 0deda0603abb588be42e8184120dd4f80663055d — Provider 50611347165، سناریوی Device Calendar و شواهد Restart در COMMAND 20-E موفق |
| A-12 | Backup A→B | دو فایل مستقل، parity کامل، reopen، Restore تکراری، FK/Integrity و rollback | P0 | PASS ON EXACT SHA 0deda0603abb588be42e8184120dd4f80663055d — آزمون مستقل SQLite A→B و سناریوی Device Backup/Restore در Build 50611347249 و Device 50611347340 موفق؛ رمزگذاری/Exactly-one-write در A-13 جداست |
| A-13 | Backup رمزگذاری | رمز اشتباه بدون Write، موفقیت دقیقاً یک Write، recovery و Busy release | P0 | PARTIAL — wrong-passphrase no-mutation، cancel/no-write و Busy recovery روی a94473fb PASS؛ exactly-one-write موفقیت هنوز صریحاً اثبات نشده |
| A-14 | Device Smoke | Home، People، Quick Capture، Backup، SQL persistence/migration، Calendar، Reminder | P0 | PASS ON EXACT SHA 0deda0603abb588be42e8184120dd4f80663055d — هر ۸ سناریو در Device Smoke 50611347340 موفق؛ پذیرش UX گسترده‌تر همچنان جداست |
| A-15 | Home | پنج فیلتر Time/Center/Project/Category/Tag؛ OR داخل و AND بین ابعاد؛ اولویت overdue | P1 | PARTIAL — تصویر دستگاه فقط Project/Center/Time را آشکارا نشان می‌دهد؛ نمایش/عملکرد Category و Tag هنوز باید اثبات شود |
| A-16 | People | UI مدیریت، exclusion/tombstone، ارتباط Task/Follow-up و Backup | P1 | PARTIAL |
| A-17 | Checklist/Recurrence | چک‌لیست روزانه/تکراری، فعال‌بودن، Occurrence و تاریخچه | P1 | PARTIAL |
| A-18 | RTL/Typography | Vazirmatn 300/400/500/600/700، بدون VazirHarf/System fallback و Device visual | P1 | PARTIAL |
| A-19 | Task Form | آیکون ساعت و تقویم کنار هم؛ یک Universal Time Picker؛ Keyboard/Scroll | P1 | NOT ACCEPTED |
| A-20 | Report Center | فیلتر، تاریخچه Follow-up، خروجی فارسی/Jalali، Export/Scroll | P1 | NOT ACCEPTED |
| A-21 | Security/Artifact | Signing custody، checksum، provenance، نصب/ارتقا/بازیابی و تحویل | P0 | NOT ACCEPTED |
| A-22 | Release Closure | تمام ردیف‌های لازم روی SHA نهایی و تأیید صریح مبین | P0 | OWNER APPROVAL REQUIRED |

## قانون پذیرش واحد
تمام شواهد لازم باید روی دقیقاً یک SHA نهایی باشند. با هر Commit جدید، Gateهای لازم باید دوباره اجرا شوند؛ PASS از SHA قبلی منتقل نمی‌شود.

## A-38 — سناریوهای اجباری DEC-022
1. Task با createdAt/updatedAt/Due Date/Reminder و بدون FollowUp، خط زمانی خالی دارد.
2. Task با چند FollowUp دقیقاً همان رکوردها و IDها را، جدیدترین ابتدا و با tie-break قطعی، نشان می‌دهد.
3. افزودن FollowUp فقط همان Task را تغییر می‌دهد؛ Task جدید یا event/history دوم ساخته نمی‌شود و سوابق قبلی باقی می‌مانند.
4. ویرایش FollowUp، ID همان رکورد را حفظ می‌کند و رکورد تکراری ایجاد نمی‌کند.
5. کارت آخرین پیگیری با اولین رکورد همان تاریخچه یکسان است.
6. Due Date، Task Reminder، Reminderهای مستقل، Recurrence/Occurrence و FollowUp.nextFollowUp/reminderDate رویداد تاریخی جعلی تولید نمی‌کنند.
7. legacy followUpDate به‌تنهایی خط زمانی/آخرین پیگیری واقعی تولید نمی‌کند.
8. ذخیره، بستن/بازکردن پایگاه داده و Backup/Restore تمام FollowUpها، IDها و ترتیب را بدون حذف یا Duplicate حفظ می‌کنند.
9. Detail و صفحه مستقل سوابق پیگیری از همان منبع و ترتیب استفاده می‌کنند؛ تفاوت صفحه/عنوان به معنی دو قابلیت یا دو منبع نیست.

## قانون Promotion
فقط PR #3495 مجاز به ادغام مسیر Canonical در Main است. تمام ردیف‌های لازم، از جمله A-38، باید روی دقیقاً یک SHA نهایی پذیرفته شوند؛ هیچ PASS از SHA قبلی منتقل نمی‌شود. Waiver فقط با تصمیم صریح و ثبت‌شده مبین معتبر است. تأیید ضمنی وجود ندارد.


## LIVE OWNER/ACTION CHECKPOINT — 2026-12-07

- Owner authorization for autonomous development, PR management, merge and release has been granted explicitly and recorded as DEC-018. The former missing-owner-permission blocker is cleared.
- This is not a technical acceptance. The latest inspected product candidate `8903cc5ddf7f966f1cb02457cc7fd1cfc69cc3f3` failed Build because test shard 4 timed out and COMMAND 20-E returned INCOMPLETE / NO-GO. Device Smoke passed on that SHA, but does not replace the failed gates.
- Documentation commits that record DEC-018 and the exact-SHA checkpoint are not product fixes. All technical gates must be rerun on the latest resulting SHA.
- A-22 owner authorization component: **SATISFIED**. A-22 final release closure: **NOT SATISFIED** until all required rows and final exact-SHA evidence pass.
- Current decision: **DO NOT MERGE / DO NOT RELEASE YET**. Continue remediation; do not waive data safety, exact-SHA CI, physical-device, production-signing or rollback requirements.


## A-23 — Home Task Card information hierarchy and preservation

| ID | دامنه | شرط پذیرش | اولویت | وضعیت فعلی |
|---|---|---|---|---|
| A-23 | Home Task Card | ترتیب پنج‌ردیفی DEC-019؛ موعد عادی/فراموش‌شده؛ آخرین اقدام و زمان ثبت؛ اقدام بعدی؛ رنگ پس‌زمینه چهار حالت آیزنهاور؛ حذف نشان اولویت و فیلدهای ممنوع از کارت؛ مخفی‌سازی ردیف نامعتبر؛ حفظ کامل داده در Task Details/history؛ تست اندازه‌های مختلف | P1 | PARTIAL — چیدمان و مخفی‌سازی نمایشی پیاده‌سازی و تست اولیه شده؛ نگاشت رنگ آیزنهاور، CI دقیق SHA و پذیرش دستگاه معطل است |

سناریوهای اجباری A-23:
1. Task دارای موعد و بدون Follow-up.
2. Task دارای آخرین Follow-up و Next Action.
3. Task بدون موعد و دارای Follow-up.
4. Task دارای موعد فراموش‌شده.
5. Task بدون Follow-up و Next Action.
6. اثبات حفظ Project/Meeting/Tag/Reminder/Checklist/Priority و تاریخچه در صفحه اختصاصی و سوابق.
7. تست نمایش responsive و حالت‌های اطلاعات ناقص.

A-23 presentation-only است و هیچ مجوزی برای حذف/مهاجرت داده، تغییر schema، ساخت Store/Repository موازی یا تغییر semantics Reminder/Follow-up ایجاد نمی‌کند.


### وضعیت اجرایی A-23 — 2026-12-15
- پیاده‌سازی اولیه پنج ردیف و مخفی‌سازی فیلدهای ممنوع در کارت Home ثبت شده است.
- داده‌های مخفی‌شده در مدل Task و صفحه اختصاصی حفظ می‌شوند؛ تست‌های widget برای این موضوع اضافه شده‌اند.
- نگاشت رنگ پس‌زمینه به چهار ربع آیزنهاور هنوز انجام نشده است: مدل فعلی فقط TaskPriority خطی دارد و نگاشت تأییدشده‌ای برای فوریت/اهمیت در مخزن پیدا نشد.
- ردیف اقدام بعدی از زمان‌بندی موجود FollowUp.nextFollowUp استفاده می‌کند؛ متن آزاد جداگانه‌ای برای اقدام بعدی در مدل فعلی وجود ندارد.
- وضعیت A-23 همچنان PARTIAL / NOT ACCEPTED تا تعیین نگاشت رنگ، CI دقیق SHA و تست فیزیکی دستگاه.


## Live exact-SHA checkpoint — 2026-12-15

Code candidate before this documentation update: 9635f451bf45bef4a22b0058f818a51e31baf839. Main remains 45e4202b03a434459e4c021a04efa7e8396359db; PR #3495 is OPEN / DRAFT / UNMERGED.

| Acceptance area | Current evidence | Status |
|---|---|---|
| A-03 Build/Quality | Current Push/PR Build queued. Previous 524ac79 Build had test-5 failure, test-4 still running, Trace failure; Analyze, APK Debug/Release and test shards 0–3 passed on that older SHA. | NOT ACCEPTED |
| A-04 Async/Trace | Async Runner passed on earlier SHA; Trace failed downstream of Home widget test failure. Current SHA queued. | PARTIAL |
| A-10 Reminder | Canonical Task reload candidate exists; detail reminder regression not yet proven on current SHA. | NOT ACCEPTED |
| A-11 Calendar | Provider passed on earlier SHAs; b24 COMMAND 20-E calendar restart failed during emulator/SDK/adb environment setup; current Provider run queued. | PARTIAL |
| A-14 Device Smoke | Prior runs incomplete/queued; current Push/PR smoke queued. | PARTIAL |
| A-23 Home Task Card | Compact layout and five-row presentation candidate exists; data-preservation/detail navigation tests refined, but current exact-SHA tests and physical-device review remain pending. Eisenhower mapping remains unresolved. | PARTIAL |

The current SHA 9635f45 runs are: Build Push 49473574392 and PR 49473581359 QUEUED; Governance PR 49473581373 SUCCESS and Push 49473574353 QUEUED; Follow-up, COMMAND 20-E and Device Smoke Push/PR QUEUED; Calendar Provider PR 49473581450 QUEUED; Zero Dollar and all-test-files diagnostic PENDING.

This documentation commit changes HEAD. Every required gate must be rerun on the resulting documentation SHA; none of the 9635f45 results can be promoted to the new SHA.


## Project / subject / timeline acceptance additions — DEC-021


| A-31 | Project-as-subject | Independent Project lifecycle, information, Notebook links and safe deletion | P1 | NOT IMPLEMENTED / NOT ACCEPTED |
| A-32 | Project timeline | Canonical read projection of Task-owned FollowUps across current and formerly assigned Tasks; stable IDs; newest-first; source Task navigation; no duplicate history store | P1 | IMPLEMENTATION COMMITTED — focused tests and exact-SHA CI pending |
| A-33 | Historical attribution | `projectIdAtEvent` snapshot in existing FollowUp extension metadata; legacy missing attribution is never inferred; reassignment preserves old Project ownership; Project deletion is blocked while referenced by history | P1 | IMPLEMENTATION COMMITTED — file-backed reopen/reassignment/deletion regression pending exact-SHA CI |
| A-34 | Independent Project events | Canonical event ownership, append/edit/delete, timestamp and backup/restore contract approved | P1 | OWNER DESIGN APPROVAL REQUIRED |
| A-35 | Center/global timelines | Center↔Project M2M projection, direct Task→Center inclusion and stable-event deduplication | P1 | NOT IMPLEMENTED / NOT ACCEPTED |
| A-36 | Timeline vs planned items | Project timeline includes only actual FollowUps; due dates, reminders, alarms, recurrence and planned next actions are excluded | P1 | IMPLEMENTATION COMMITTED — focused regression pending exact-SHA CI |
| A-37 | Report Center interoperability | Shared canonical query primitives; reports remain analytical and do not own timeline history | P1 | NOT IMPLEMENTED / NOT ACCEPTED |
| A-38 | Task Timeline = Follow-up History (DEC-022) | One canonical Task.followUps[] source; timeline contains only actual FollowUp records; newest-first deterministic order; latest summary derives from same list; no new Task/history/store; Due Date/Reminder/Recurrence/nextFollowUp excluded; stable IDs and history preserved across add/edit/reopen/Backup-Restore | P1 | IMPLEMENTATION COMMITTED — exact-SHA focused/full regression, reopen and Backup/Restore evidence pending |


## Live evidence correction — 2026-12-19

On exact candidate `adb178dc765cd00e7c20cdb59cc3eb441cd0d706`, PR Build 50199798345 completed SUCCESS with Analyze, all six quality shards, Debug/Release APK, async-runner regression and trace JSONL evidence. Device Smoke 50199798326, Calendar Provider 50199798319 (attempt 2), COMMAND 20-E 50199798488, Follow-up Persistence 50199798369, Governance 50199798365 and Zero Dollar 50199790156 also completed SUCCESS. The older statement that Calendar was still running is superseded by the completed attempt-2 result.

This is exact-SHA CI evidence only. A-05 through A-22 and A-38 retain their independent product/data-safety acceptance criteria; no row is implicitly closed by a green workflow. This checkpoint documentation commit creates a new HEAD, so A-03/A-04 require fresh validation on that new SHA before promotion.


## Exact-SHA acceptance reconciliation — 2026-12-19

Candidate `a94473fb9c58b9d1d3e156c7366b1e282deb8549` has the following confirmed evidence:

- A-03: PR Build 50398475493 SUCCESS — Analyze, six shards, Debug/Release APK, Async Runner and Trace.
- A-04: Async Runner and Trace JSONL evidence both SUCCESS.
- A-06: explicit `G1MainV7ToV8Migration` followed by v8→v9 hierarchy migration; physical Main v7 fixture rollback/retry/reopen/preservation/integrity/FK tests passed in the full exact-SHA matrix.
- A-11: Calendar Provider 50398475492, Device Calendar scenario 155494626302, and COMMAND 20-E process-restart evidence all PASS.
- A-12: `test/independent_sqlite_backup_restore_test.dart` passed, including independent A→B, reopen, a second distinct backup file, repeated restore, parity, FK/integrity and injected rollback; Device backup-restore scenario also passed.
- A-13: wrong passphrase never mutates local Tasks, cancel performs no write, encrypted envelope rejects tampering/wrong passphrase, and write failure releases Busy state; the explicit successful exactly-one-write assertion remains open.
- A-14: all eight Device Smoke scenarios passed: Home, Quick Capture, SQL persistence, SQL migration, Reminder window, Backup/Restore, People and Calendar.

These are PASS records for the exact candidate above only. The workflow-consolidation commit creates a new HEAD; rerun the required exact-SHA gates before carrying these statuses forward. A-05, A-07, A-08, A-09, A-10 and A-15–A-22/A-38 retain their independent open criteria.


## New HEAD 50a43c89 — workflow contract regression

- PR Build 50403792229: Analyze, Debug APK, Release APK, Async Runner and Trace PASS; shards 1, 3, 5 PASS; shards 0 and 2 failed only because `ci_concurrency_contract_test.dart` still asserted the retired candidate-Push and Main-default-branch dispatcher policies. Shard 4 was still active at checkpoint time.
- Device Smoke 50403792103: Home, Quick Capture, SQL persistence and SQL migration PASS; People and Backup/Restore were active; Calendar and Reminder were queued.
- Calendar Provider 50403792249 and Follow-up Persistence 50403792208: PASS.
- COMMAND 20-E 50403792231: storage-persistence PASS; evidence collection active.
- Governance 50403792179, COMMAND 49-R 50403784402 and COMMAND 50-R 50403784388: PASS.
- Corrective test-only change updates `test/ci_concurrency_contract_test.dart` to enforce the new no-duplicate PR route and exact-head recovery behavior. It does not weaken application tests or remove product coverage.
- This candidate is not accepted until all fresh runs complete on the resulting HEAD.


## Final contract-test correction — HEAD cd69b652

The two Build shard failures on parent `50a43c89` were stale CI policy assertions in `test/ci_concurrency_contract_test.dart`. The updated test now asserts Main-only Push triggers, PR candidate validation, exact-head recovery, active-run skip, candidate-branch dispatch, and exact target checkout. A literal-template escaping correction was applied in HEAD `cd69b6528973483f8f8f54b477504f3a930b98d7`. Fresh exact-SHA validation is pending; parent runs are not evidence for this HEAD.


## 2026-12-19 — exact-SHA validation checkpoint

- Candidate test correction: `729f0a81464e6b90b3e673fe35bb272163737261`.
- Root cause: two obsolete string assertions in `test/ci_concurrency_contract_test.dart` did not match the existing recovery dispatcher implementation. Both now assert the actual source structure.
- Parent `848b45b11c5998a5ab81806aba2ef0122a2168bf`: Build guard, async runner, Analyze, Debug APK, Release APK, trace evidence, quality shards 1 and 5 passed; shards 0, 2, 3, 4 still running at last inspection. Device Smoke Home and Quick Capture passed; SQL Persistence was running and other scenarios queued. COMMAND 20-E storage-persistence, Flutter Analyze, parser tests, ProjectStore and fresh-process SharedPreferences verification passed; final evidence/gate job still running. Governance, Follow-up Persistence and Calendar Provider passed on this parent SHA.
- Do not transfer parent results to the corrected SHA. Main was not changed. PR #3495 remains OPEN/DRAFT/UNMERGED. No active run was cancelled or stopped; merge/release remain NO-GO until all required gates pass on one exact SHA.


## Exact candidate evidence update — 2026-12-19 — 729f0a8

All six required PR workflows completed SUCCESS on exact code candidate `729f0a81464e6b90b3e673fe35bb272163737261`:
- Build/Quality run [50409188336](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/50409188336): canonical guard, async-runner regression, trace JSONL, Analyze, all six quality shards, Debug APK and unsigned Release APK all SUCCESS.
- Device Smoke [50409188441](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/50409188441): all eight scenarios SUCCESS (Home, Quick Capture, Backup/Restore, SQL migration, SQL persistence, Calendar, Reminder window, People).
- COMMAND 20-E [50409188411](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/50409188411): storage-persistence and final evidence collection SUCCESS; log confirms `EVIDENCE_COLLECTION_STATUS=COMPLETED` and `COMMAND_20E_OVERALL=PASS`.
- Calendar Provider [50409188405](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/50409188405): SUCCESS.
- Follow-up file-backed SQLite persistence [50409188291](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/50409188291): SUCCESS.
- Governance [50409188272](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/50409188272): SUCCESS.

Build artifacts include Debug APK (artifact 17277137367, SHA-256 zip digest `304fb57ebd9ccef25b6a04bcb3f05ca1644d34b047e0365b9011063f3756dbf2`) and unsigned Release APK (artifact 17276572131, digest `476750a356719f2638c680dfddfab3520588b12a97845e2ca920f0b120eef73c`). COMMAND 20-E evidence artifact 17277343854 digest `69c3b1d116b1b47b2f3c5795ef1e93df7d0368ddbcc4c2ef4a54813fef74f2b4`.

These results validate the code candidate only. This documentation checkpoint creates a new HEAD, so required gates must be rerun on the resulting SHA; do not transfer the above PASS statuses. Remaining P0 product acceptance includes canonical SQL ownership/M2M parity, complete Task and Follow-up parity (including DEC-022/A-38), full Reminder lifecycle, encrypted backup exactly-one-write proof, signing/provenance/install/upgrade/recovery and final release closure. P1 Home filters, People, Checklist/Recurrence, RTL/device visuals, Task Form and Report Center remain open. Release remains NO-GO.


## A-39 — Reference-led unified visual language (DEC-023)

| ID | Scope | Acceptance contract | Priority | Status |
|---|---|---|---|---|
| A-39 | Home / Details / Settings / shared pages | Blue Home header and white search; ice-blue page canvas; white rounded cards; canonical #4169A1 remains unchanged; navigation selection uses canonical blue; type filter is reachable only through hamburger as «فیلتر نوع موضوع»; preserve all five DEC-008 filters and every data/action contract; RTL, compact/regular responsive layouts, contrast and device screenshots | P1 | FIRST IMPLEMENTATION SLICE COMMITTED; exact-SHA CI and device visual acceptance PENDING |

A-39 must not infer Eisenhower color mapping or alter TaskPriority semantics. A-39 is presentation-only and cannot remove filters, history, reminder behavior, or persisted fields.


## A-39 color-role correction — DEC-024

Home, Task Details and shared page headers must use Primary Blue #4169A1, not sampled #298AEF or #4B52B4. Shared canvas #F0F5FC, Soft Blue #E5EDF8, Light Neutral #F4F6F9, White #FFFFFF, Main Text #27364B. Exact REV7.1 semantic priority and notebook tokens must be covered by palette contract tests. Shadow #403A86EF may be used only in shadow properties. Acceptance remains PENDING exact-SHA CI, responsive RTL/device screenshots and visual contrast review.

- A-39 color test also locks the extracted status accents (#E85B5B, #D99024, #31CE9A, #7976F1), Details pastel surfaces (#E1E4FC, #DDF1EE, #FDF0D5, #F9D7D8) and timeline line (#BCBED0).


## Exact-SHA reconciliation — 2026-12-20 — candidate 0deda0603abb588be42e8184120dd4f80663055d

All evidence below belongs to this exact SHA; no result is carried forward from an earlier version:

- Build/Quality 50611347249: all 12 jobs succeeded; Analyze, all six shards, Debug APK, unsigned Release APK, Async Runner and Trace JSONL.
- Device Smoke 50611347340: all eight scenarios succeeded (Home, Quick Capture, Reminder window, SQL migration, People, Calendar, Backup/Restore and SQL persistence).
- COMMAND 20-E 50611347206: both jobs succeeded; final log reported EVIDENCE_COLLECTION_STATUS=COMPLETED and COMMAND_20E_OVERALL=PASS; artifact ID 17361130808.
- Calendar Provider 50611347165, Follow-up File Persistence 50611347157 and Governance 50611347168: succeeded.
- All-test-files diagnostic 50611339242: 290 files passed, zero failures and zero infrastructure errors.
- Zero Dollar Environment Smoke 50611339239: succeeded; Android environment and smoke tests completed.

These results update A-02/A-03/A-04/A-06/A-11/A-12/A-14 only for the candidate above. A-05/A-07/A-08/A-10/A-13/A-15 through A-23/A-38/A-39 and A-21/A-22 retain independent open criteria. This documentation update changes HEAD; the results above do not transfer to the new documentation SHA and must be rechecked there.


## Exact-SHA acceptance update — 2026-12-20 — candidate 75cd348b189c5c237c26fa187494c88ebc201168

This update records completed evidence on the exact candidate SHA only. It does not claim full product acceptance.

- Build/Quality 50623145305: completed SUCCESS; all 12 jobs passed, including Analyze, six quality shards, Debug APK, unsigned Release APK, Async Runner and Trace JSONL.
- Device Smoke 50623145389: completed SUCCESS; all eight scenarios passed.
- Calendar Provider 50623145322: completed SUCCESS.
- Follow-up File Persistence 50623145332: completed SUCCESS; the broader DEC-022/A-38 acceptance remains independently open.
- Governance Validation 50623145333: completed SUCCESS.
- All-test-files diagnostic 50623141177: completed SUCCESS.
- Zero Dollar Environment Smoke 50623141178: completed SUCCESS.
- COMMAND 20-E 50623145330, attempt 2: both jobs completed SUCCESS. The storage-persistence job passed file-backed ProjectStore persistence and fresh-process SharedPreferences read; the complete-evidence job reported `EVIDENCE_COLLECTION_STATUS=COMPLETED` and `COMMAND_20E_OVERALL=PASS`, and asserted `regression_summary.json.overall == PASS`.
- COMMAND 20-E phase artifact 17366746700: SHA-256 `588f27f8d8c81cc114aca222a6d8a5190741d85bb6775c7485af68387c1edd11`.
- COMMAND 20-E final evidence artifact 17366248935: SHA-256 `4692d94f1a5db01f12144ba925f283edf025e88cd9f2d7768cb0e80de0a95cc7`.

The first COMMAND 20-E attempt encountered Maven HTTP 429 while resolving a Kotlin dependency. Only the failed portion was rerun; the second attempt completed successfully. No active or successful workflow was cancelled.

For this candidate, the above evidence supports exact-SHA PASS for the listed CI/device/provider/persistence/governance checks. It does not close SQL-only ownership, full M2M parity, complete Task and Follow-up semantics, full Reminder lifecycle, encrypted Backup exactly-one-write, full UI acceptance, signing/provenance, installation/upgrade/recovery, PR audit or final release approval. In particular A-09/A-38 remain open despite the focused file-persistence run.

The evidence is bound to candidate `75cd348b189c5c237c26fa187494c88ebc201168`. This documentation commit changes branch HEAD; none of these results transfers to the new documentation SHA. Required exact-SHA gates must be rerun on that new HEAD before promoting its status.


## A-40 — Unified Persian Date/Time and date-only persistence (DEC-025)

| ID | Scope | Acceptance contract | Priority | Status |
|---|---|---|---|---|
| A-40 | Task Editor, Quick Capture, Calendar, Follow-up, Reminder, Recurrence, Reports and time-related Settings | One Jalali picker; exact quick shortcuts; shared month/year panel; 24-hour two-ring Persian clock; exact minute keyboard; visible date context; true date-only state; direct confirmation; cancel preserves prior value; explicit midnight remains distinct; independent due/reminder/follow-up data; configurable all-day reminder delivery time; transactional v9→v10 SQLite/JSON migration; Backup/Restore parity; timed/all-day/completed overdue semantics; exact-SHA Android verification | P1 | IMPLEMENTED ON CANDIDATE SHA c3ff7c180658e752504a91515e30ab940fc8abdd; EXACT-SHA VERIFICATION PENDING |

### Required evidence for A-40
- Unit/widget tests for Jalali shortcuts, month/year navigation, clock ring mapping, manual minute entry, no-time confirmation, cancellation and edit-value preservation.
- Model/storage tests proving date-only JSON and SQLite values contain no fabricated clock time; explicit 00:00 remains timed.
- v9→v10 file-backed migration test proving timed and all-day Task due dates and nested TaskReminders survive with stable identities and unknown fields.
- Reminder scheduler/delivery tests proving the configurable default delivery time is used without changing the stored date-only reminder.
- Due-date semantics tests for timed deadlines, end-of-day all-day deadlines, future tasks and completed tasks.
- Exact-SHA Build/Analyze/all six test shards, Device Smoke, COMMAND 20-E, Calendar Provider, Follow-up Persistence, Governance, all-test-files diagnostic, Zero Dollar environment smoke and responsive RTL/device review.

A-40 is not accepted merely because source changes or tests were committed. All evidence must belong to the same final candidate SHA.


## A-41 — Task Detail: Single Column + Action Rows + Contextual Quick Presets (DEC-026)

| ID | Scope | Acceptance contract | Priority | Status |
|---|---|---|---|---|
| A-41 | Task Details and connected editor interactions | One-column mobile-first RTL layout; actionable rows with right-side icons and >=48×48dp touch targets; contextual anchored floating presets for due date, recurrence and reminders; canonical custom picker path; Floating UI consistency; preserve all Task/FollowUp/Reminder/Checklist/Report/Completion behaviors and SQLite-only persistence; no duplicate menus or attachment store | P1 | APPROVED — IMPLEMENTATION NOT COMPLETE / NOT VERIFIED |

### Required A-41 evidence
- Widget tests for responsive single-column layout, RTL row structure, tap-target dimensions, anchored menus, each preset, custom selection and cancellation.
- Regression tests for current Task Detail edit, checklist, FollowUp add/edit, timeline ordering, reminder display, recurrence, completion, reports and navigation.
- Prove each preset writes through the canonical TaskStore path and invokes required reminder/calendar reconciliation without duplicate records.
- Exact-SHA Analyze, all quality shards, Debug/Release APK, Device Smoke and applicable SQLite, Calendar, Follow-up, Governance and COMMAND 20-E evidence.
- Visual validation on physical Android at compact and regular widths, including Safe Area and accessibility text scaling.

A-41 cannot be accepted by a documentation change, screenshot, isolated widget test or parent-SHA result. All required evidence must match the final exact candidate SHA.


## A-42 — استاندارد مادر طراحی و تعامل محصول (DEC-027)

| ID | Scope | Acceptance contract | Priority | Status |
|---|---|---|---|---|
| A-42 | تمام صفحات و جریان‌های رابط آروین | اجرای ستون متمرکز در جریان‌های وظیفه‌محور؛ Action Row با عنوان/مقدار/رفتار و حداقل هدف ۴۸×۴۸ dp؛ Quick Preset متصل به ردیف و مسیر سفارشی canonical؛ Floating کنترل‌شده؛ RTL واقعی؛ تم روشن/تاریک؛ حالت‌های خالی/بارگذاری/خطا؛ Safe Area/keyboard/scroll؛ حفظ قابلیت‌ها و داده canonical؛ آزمون نسخه دقیق و دستگاه واقعی | P1 | APPROVED — IMPLEMENTATION IN PROGRESS / NOT VERIFIED |

### Required A-42 evidence
- ممیزی صفحه‌به‌صفحه Home، فهرست‌ها، Task Details، Editor، Settings، پنل‌ها و جریان‌های تأیید؛ هر استثنا باید دلیل ثبت‌شده داشته باشد.
- تست Widget برای اندازه و فاصله هدف لمسی، ترتیب RTL، کنتراست، مقیاس متن، متن طولانی، مقدار خالی و خطا.
- تست منوی شناور در لبه‌های صفحه، Safe Area، صفحه‌کلید و اسکرول.
- تست هر Quick Preset، مسیر سفارشی، لغو بدون تغییر، جلوگیری از Duplicate و ذخیره از مسیر canonical.
- Regression تست برای Task، FollowUp/Timeline، Reminder، Recurrence، Checklist، Calendar، گزارش، مهاجرت و Backup/Restore.
- Analyze، تمام Shardها، Debug/Release APK، Device Smoke و Gateهای مرتبط روی یک SHA دقیق؛ بررسی بصری Android در اندازه فشرده و معمولی.

A-42 با ثبت سند یا بازطراحی یک صفحه پذیرفته نمی‌شود. پذیرش محصولی فقط پس از تکمیل ماتریس و شواهد exact-SHA ممکن است.


### A-41 / A-42 current implementation checkpoint — 2026-12-25
- Task Details initial Action Row and contextual preset slice: IMPLEMENTED on source SHA `5470f99228aa493f004354bf224f06c0c85bf37e`.
- Shared `ArvinActionRow` component and dark-theme adaptation: IMPLEMENTED on the same source SHA.
- Exact-SHA Build, Device Smoke, COMMAND 20-E, persistence and Calendar Provider: PENDING; no verification inferred from parent SHAs.
- A-42 whole-product page audit and remaining screen adaptations: IN PROGRESS.


---

## CHECKPOINT — 2026-12-26 — DEC-027 / A-41 / A-42 — Unified Floating Interaction

**Canonical branch:** `recovery-02/main-based-integration`  
**Source implementation SHA:** `60529f61c7dc43e8c5734c7ed33a2dc5e8666ba1`  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` — unchanged.  
**PR:** #3495 — OPEN / DRAFT / UNMERGED.

### Confirmed code-level findings and fixes
1. Task Details already had the approved one-column structure and the due-date, recurrence and reminder Action Rows. The remaining architectural defect was that the AppBar overflow menu bypassed the same interaction component.
2. Added `lib/widgets/arvin_floating_menu.dart` as the shared Task Details menu controller. It measures the invoking control and available safe viewport, prefers opening below, flips above when the upper side has more usable space, and delegates final screen/sub-screen clamping, outside dismissal, Back dismissal, focus and animation to Flutter's menu route.
3. Routed both `ArvinActionRow` and the AppBar overflow/report menu through `ArvinFloatingMenu`. There is one modal menu route at a time; no row-specific popup implementation remains in Task Details.
4. Added shared light/dark `PopupMenuThemeData` tokens in `lib/main.dart`: surface, border, rounded shape, elevation, shadow, padding, text style and width constraints.
5. Moved RTL directionality to the MaterialApp builder boundary so Navigator overlays and popup routes inherit RTL too; page-local Directionality alone did not guarantee the overlay direction.
6. Preserved a 48×48dp target for the AppBar overflow control; operational rows remain at least 48dp (56dp minimum row height).
7. Added widget coverage for bottom-edge menu flipping and viewport containment, RTL icon placement in rows and popup content, shared menu use by Action Rows and AppBar, Back dismissal, 48dp overflow target, presets, canonical callback persistence, duplicate reminder rejection, recurrence metadata preservation and dark surfaces.

### Existing product/data contracts preserved
- Quick presets continue through the existing Task edit/apply and TaskStore save path; no parallel persistence or picker was introduced.
- SQLite remains the sole canonical source for product data and backup/restore. This UI change adds no secondary database, file store or SharedPreferences data mirror.
- Existing Task, FollowUp, reminder, recurrence, checklist, completion and report flows are not intentionally removed.
- No attachment row was fabricated: Task still has no canonical attachment ownership model in this audited source.

### Exact-SHA evidence — source SHA above
At the last observed Actions snapshot, the following runs for `60529f61c7dc43e8c5734c7ed33a2dc5e8666ba1` were **QUEUED** (not PASS):
- Build: run 51847553184
- Device Smoke: run 51847553252
- COMMAND 20-E: run 51847553182
- Governance Validation: run 51847553157
- Calendar Provider Acceptance: run 51847553156
- Follow-up File Persistence: run 51847553148
- All-test-files diagnostic: run 51847547829
- Zero Dollar Environment Smoke: run 51847547803

Older exact-SHA workflows were left intact. Results from older SHAs are not transferred to this source SHA. No test is marked VERIFIED on the basis of queued work.

### Status and next gate
- DEC-027: **APPROVED / BINDING**.
- A-41 Task Detail interaction: **IMPLEMENTED — EXACT-SHA TESTS QUEUED; NOT VERIFIED**.
- A-42 whole-product standard: **PARTIAL IMPLEMENTATION — WHOLE-PRODUCT AUDIT NOT COMPLETE**.
- Merge / Release: **NO-GO** until Build, all quality shards, Device Smoke, COMMAND 20-E, SQLite persistence, Calendar, Governance, visual and owner acceptance evidence pass on one exact final SHA.
- This is a state checkpoint, not product progress by itself. Any subsequent checkpoint must record actual code changes and same-SHA test evidence, not commit count.


## A-43 — کارت‌های فشرده صفحه اصلی و لایه وضعیت موعد (DEC-028)

| ID | Scope | Acceptance contract | Priority | Status |
|---|---|---|---|---|
| A-43 | کارت‌های Task در Home | برچسب «عنوان کار» کنار مقدار عنوان؛ موعد کوچک‌تر زیر عنوان؛ آیکون‌های کم‌حجم؛ کادر موعد گذشته در لایه بالایی؛ ردیف‌های اختیاری کاملاً پویا و بدون فضای خالی؛ حفظ ترتیب DEC-019، تعامل‌ها و تمام داده/قابلیت‌های Task Details | P1 | IMPLEMENTED — EXACT-SHA VALIDATION PENDING |

### Required A-43 evidence
- تست Widget برای برچسب عنوان و مقدار، قلم ۱۰ برای موعد، آیکون تقویم ۱۲ و آیکون وضعیت ۱۸؛ حفظ اندازه هدف‌های تعاملی.
- تست کادر موعد گذشته: پس‌زمینه/متن در بالاترین لایه، عدم هم‌پوشانی با عنوان و حذف کادر پس از بستن هشدار بدون حذف موعد ذخیره‌شده.
- سناریوهای موعد تنها، پیگیری تنها، داده کامل، داده کاملاً خالی و نبود اقدام بعدی؛ ردیف ناموجود و فاصله رزروشده نباید ساخته شود.
- اثبات ترتیب عنوان → موعد → آخرین پیگیری → تاریخ آخرین پیگیری → اقدام بعدی در کارت کامل.
- حفظ project/category/tag/reminder/checklist/priority/FollowUp و سایر داده‌ها در TaskStore و صفحه اختصاصی؛ هیچ مسیر ذخیره‌سازی جدیدی ایجاد نشود.
- Analyze، تمام Shardها، Debug/Release APK، Device Smoke و COMMAND 20-E روی یک exact SHA؛ بازبینی RTL، تم روشن/تاریک و عرض فشرده Android.

A-43 با تغییر کد یا یک Widget test به‌تنهایی VERIFIED نمی‌شود؛ تمام شواهد باید متعلق به یک SHA نهایی باشند.


## A-44 — State-Morphing Action Rows (DEC-029)

| ID | Scope | Acceptance contract | Priority | Status |
|---|---|---|---|---|
| A-44 | Task Details Action Rows | Unified content slot; verb-first empty labels; filled value replaces label in place with active tint and optional Jalali caption; RTL icon right / 48dp clear action left; body tap reopens anchored presets; due/recurrence/reminder clear semantics preserve canonical data; next reminder edits in place without changing identity or other reminders | P1 | IMPLEMENTED — EXACT-SHA VALIDATION PENDING |

### Required A-44 evidence
1. Empty due, recurrence and reminder rows show «افزودن ...» and do not render duplicate visible field titles.
2. Filled values replace the empty labels in the same slot; active text/icon use the theme primary color; optional Jalali date/time caption is readable.
3. Clear affordance appears only for configured values, is at least 48×48 dp, sits on the left in RTL and does not open the parent menu.
4. Due clear sets dueDate = null and allDay = false; recurrence clear preserves its rule fields and tracking metadata while setting active = false.
5. Reminder preset edits the next reminder in place and preserves ID, title, sequence, extension data and all other reminder records. An unchanged or colliding schedule performs no write and reports the duplicate.
6. Reminder clear removes canonical and legacy-visible reminders, persists migration version 1 to prevent legacy resurrection, and preserves monotonic nextReminderSequence.
7. Reopen/edit/custom/cancel, menu re-entry, legacy reminder display, all-day dates, Jalali date/time, dark/light theme, compact RTL and 48dp hit targets.
8. Existing follow-up/timeline, checklist, recurrence, report, completion, TaskStore persistence, alarm rescheduling and linked Calendar reconciliation remain intact.
9. Analyze, focused Widget tests, all six quality shards, Debug/Release build and applicable Device Smoke / COMMAND 20-E / Governance evidence must refer to the same exact candidate SHA. Real-device visual acceptance remains required.

A-44 is not VERIFIED by source inspection or a successful focused test alone. Prior-SHA PASS evidence is not transferable.


## A-45 — تفکیک و پذیرش سراسری انواع چک‌لیست (DEC-030)

| ID | Scope | Acceptance contract | Priority | Status |
|---|---|---|---|---|
| A-45 | Task Checklist / Recurring Occurrence Checklist / Notebook Checklist | سه مفهوم مستقل با هویت و چرخه‌عمر روشن؛ Task checklist روی Task canonical؛ snapshot و تیک مستقل هر occurrence تکرار؛ Notebook checklist با نوع و مسیر Notebook موجود؛ بدون Store/Task/Reminder/History موازی؛ حفظ persistence و Backup/Restore | P1 | PARTIAL IMPLEMENTATION — UI / LIFECYCLE / EXACT-SHA ACCEPTANCE NOT VERIFIED |

### Required A-45 evidence
1. Task checklist: افزودن، ویرایش، حذف، reorder و toggle از Create/Edit و Task Details؛ حالت خالی/غیرفعال؛ حفظ checked/unchecked پس از ذخیره، restart و Backup/Restore.
2. Task checklist روی Task عادی، دارای FollowUp، Reminder و Recurrence قابل استفاده باشد؛ بدون ساخت Task type، Reminder یا occurrence جدید.
3. Recurring checklist: دو یا چند occurrence با شناسه canonical مستقل؛ toggle در یک نوبت روی نوبت دیگر اثر نگذارد؛ وضعیت پس از reload/restart حفظ شود.
4. Snapshot هر occurrence در زمان معتبر ایجاد آن تثبیت شود؛ ویرایش قالب فقط بر occurrenceهای آینده اثر بگذارد، حتی اگر occurrence گذشته برای اولین بار دیرتر باز شود.
5. توقف/پایان/تغییر قانون تکرار، occurrenceHistory و checklist snapshots گذشته را حفظ کند؛ زمان‌بندی، timezone، DST و مرز نیمه‌شب با هویت occurrence canonical آزموده شوند.
6. Notebook checklist: ایجاد/ویرایش/حذف/toggle و نمایش checkbox در RTL؛ ممیزی دوباره سابقه #850/#1139 و اثبات عدم اختلاط با Task checklist.
7. Backup/Restore واقعی A→B، reopen و سازگاری JSON قدیمی؛ حفظ ID، ترتیب، وضعیت‌ها و unknown fields بدون duplicate یا data loss.
8. فراخوانی‌های production از UI تا repository/TaskStore ردیابی شوند؛ وجود متد و تست repository به‌تنهایی پذیرش end-to-end نیست.
9. تست‌های Unit/Widget/Integration/Persistence و Analyze، همه Shardها، Debug/Release Build، Device Smoke و Gateهای مرتبط روی یک exact final SHA؛ RTL و اندازه فشرده Android نیز بررسی شوند.

A-45 با وجود فیلد مدل، متد repository، تست منفرد یا ثبت تصمیم VERIFIED نمی‌شود. وضعیت هر سه کاربرد جداگانه گزارش شود؛ prior-SHA PASS قابل انتقال نیست.
