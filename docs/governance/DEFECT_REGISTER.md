# ARVIN — Defect Register
**تنها دفتر رسمی عیب‌ها و کارهای باقی‌مانده | Snapshot: 2026-12-06**

## P0 — موانع انتشار و ایمنی داده
| ID | مورد | شواهد/وضعیت | شرط بسته‌شدن |
|---|---|---|---|
| P0-01 | Build دقیق SHA | روی SHA قبلی `9413dc2`، APKهای Debug/Release، Guard، Async و Trace موفق شدند؛ اما Analyze lane در تست مستقل BackupPage Timeout ده‌دقیقه‌ای داشت و Shard 2 به‌علت قرارداد تاریخی DOCUMENT_AUTHORITY_INDEX شکست خورد. Shard 4 نیز در همان تست BackupPage Timeout شد. پس از اصلاح تست/سند، Commitهای جدید `8bbc0d9`, `0f376a5`, `40f6d94` ثبت شدند؛ CI تازه روی HEAD جدید باید کامل شود. | Analyze، شش Shard و Debug/Release روی SHA نهایی جدید موفق شوند. PASSهای SHA قبلی منتقل نمی‌شوند. |
| P0-02 | Device Smoke ناقص | Run [47653505224](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/47653505224) روی `9413dc2`: ۷ سناریو موفق؛ Calendar شکست خورد چون نقطه Tap کارت زیر hit target ناوبری پایین افتاد و Artifact اسکرین‌شات تولید نشد. تست برای اسکرول واقعی محتوا به ناحیه قابل لمس اصلاح شده؛ نتیجه باید روی HEAD جدید تکرار شود. | هر ۸ سناریو و Artifactها روی SHA واحد موفق و بازبینی شوند؛ Tap باید واقعاً به کارت برسد و Dialog ویرایش باز شود. |
| P0-03 | COMMAND 20-E | Run [47653505367](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/47653505367) روی `9413dc2`: storage-persistence موفق؛ evidence collection کامل شد اما Overall=NO-GO. فایل‌های شواهد موجودند ولی gateهای Build/Smoke/Calendar هنوز سبز نیستند. | همه شواهد روی SHA نهایی جدید کامل و Overall=PASS شود. |
| P0-04 | SQLite Backup/Restore مستقل A→B | [Issue #3619](https://github.com/mobinpda-lab/Arvin-clean/issues/3619). علاوه بر آزمون مستقل A→B، ممیزی دقیق `7fe22d2` ثابت کرد جدول `person_directory_exclusions` در payload و rollback snapshot قبلی جا افتاده بود. در `f94120f` مسیر موجود BackupManager، TaskStore، BackupPage و Home برای ذخیره/بازیابی tombstoneها تکمیل و آزمون A→B و rollback اضافه شد؛ نتیجه CI این SHA هنوز در انتظار است. | فایل مستقل A→B، parity کامل Entity/NULL/metadata/catalog/relation و Person Directory exclusions، reopen، Restore تکراری بدون Duplicate، FK/Integrity و Rollback دقیق به وضعیت قبل از خطا. |
| P0-05 | Backup رمزگذاری‌شده و علت Timeout | [Issue #3671](https://github.com/mobinpda-lab/Arvin-clean/issues/3671). Timeout فعلی تست مستقل BackupPage به `File.exists()` در FakeAsync مربوط است؛ هنوز نباید آن را به Timeout رمزگذاری نسبت داد. رفتار رمز اشتباه/یک Write موفق/Busy recovery جداگانه پذیرش نشده است. | رمز اشتباه بدون Write، موفقیت دقیقاً یک Write، بازیابی خطا و آزادشدن Busy state. رمز و داده کاربر در Log ممنوع. |
| P0-06 | Migration و M2M | Main در اسناد REV10 با Schema v7 ثبت شده؛ PRهای #3384/#3463 زنجیره تاریخی v19/v20 هستند. Migration ترتیبی و Repository integration کامل پذیرفته نشده‌اند. | بررسی Schema واقعی، Migration ترتیبی فایل‌محور، حفظ ID/Legacy/Relation، Rollback/Retry و parity. |
| P0-07 | گراف روابط در Restore | ممیزی منبع قبلی خطر عدم تطبیق Center↔Project و Project↔Category هنگام Restore را ثبت کرده؛ باید بعد از اصلاحات اخیر دوباره روی کد فعلی بررسی شود. | مالک یکتای Edgeها، ترتیب امن Restore و اثبات parity/rollback. |
| P0-08 | حذف مسیرهای موازی | GitHub در دو صفحه ۱۴۴ PR باز نشان داد؛ فقط #3495 مجاز است، ۱۴۳ PR دیگر قرنطینه‌اند. | ممیزی Unique Commit؛ بازیابی موارد مفید در #3495؛ بستن PRهای غیررسمی؛ حذف شاخه فقط بعد از حفظ تاریخچه. |
| P0-09 | پذیرش نهایی و تأیید مالک | [Issue #2102](https://github.com/mobinpda-lab/Arvin-clean/issues/2102) باز است؛ #1901 منبع تاریخی Regression است. | Golden Flow، Device واقعی، Backup/Restore، Calendar و UI پذیرفته شوند؛ سپس تأیید صریح مبین. |

## P1 — تکمیل محصول و UX
- **Project Timeline / DEC-021:** اضافه‌شدن projection خواندنی FollowUpهای دارای `projectIdAtEvent`، عنوان‌های رسمی «خط زمانی کار» و «خط زمانی پروژه» و عدم انتساب حدسی legacy. پذیرش A-32/A-33/A-36 باز است تا focused tests، file-backed reopen، reassignment، Backup/Restore و exact-SHA CI تکمیل شوند.
- **P1-01 Home:** پنج فیلتر Time/Center/Project/Category/Tag، OR داخل بُعد و AND بین ابعاد، اولویت کار عقب‌افتاده و شواهد RTL/device.
- **P1-02 People:** UI کامل مدیریت Person، exclusion/tombstone، لینک Task/Follow-up و Backup/Restore؛ Persistence تنها کافی نیست.
- **P1-03 Checklist/Recurrence:** چک‌لیست روزانه و تکرارشونده، فعال/غیرفعال، Occurrence، تکمیل و تاریخچه.
- **P1-04 Calendar:** ویرایش همان رویداد، مجوزها، بازیابی لینک خراب، جلوگیری از رویداد تکراری، Restart و Restore.
- **P1-05 Typography/RTL:** Vazirmatn و وزن‌های 300/400/500/600/700، اعداد و متن ترکیبی، نمایشگر کوچک/بزرگ و تست دیداری روی دستگاه.
- **P1-06 Report Center:** فیلترها، تاریخچه Follow-up، خروجی فارسی/Jalali، Scroll و Export. نقص ثبت‌شده: `WorkAgendaProjection` در SHA `7fe22d2` فقط `Task.dueDate` و `Task.reminderDate` را وارد می‌کرد و `Task.taskReminders` مستقل را جا می‌انداخت. در `f94120f` projection، برچسب UI/PDF و آزمون‌های projection/adapter/PDF برای شناسه و عنوان یادآورهای مستقل تکمیل شد؛ CI همان SHA هنوز تعیین‌کننده پذیرش است.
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


## ممیزی CI جدید — ریشه‌یابی شکست‌های SHA `9413dc23`
- Build run [47653505350](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/47653505350): Analyze واقعاً `No issues found` گزارش کرد؛ همان Lane بعد از Analyze تست مستقل BackupPage را اجرا کرد و در تست دوم، به علت انتظار Future فایل‌سیستم در FakeAsync، ده دقیقه Timeout شد. APK Debug/Release، Guard، Async و Trace موفق بودند. Shard 4 نیز روی همان تست Timeout شد.
- Shard 2 run: شکست صرفاً از قرارداد تاریخی تست `test/recovery_authority_contract_test.dart` بود که عبارت `Current owner recovery ledger` و پیوند Issue #845 را در DOCUMENT_AUTHORITY_INDEX انتظار دارد. Index به‌جای حذف سابقه، با برچسب Historical و بدون اعطای Authority فعال اصلاح شد.
- Device Smoke Calendar run [47653505224](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/47653505224): لاگ نشان داد Tap در مرکز ListTile به‌جای کارت، روی آیکون ناوبری پایین فرود می‌آمد؛ کارت از نظر finder موجود بود اما مرکز آن قابل لمس نبود. تست اکنون قبل از Tap، ListView را واقعاً به سمت بالا اسکرول می‌کند و hitTestable بودن را الزام می‌کند. این اصلاح هنوز اثبات نشده تا CI تازه سبز شود.
- این سه اصلاح ثبت‌شده در شاخه Canonical هستند. HEAD هنگام ثبت این به‌روزرسانی: `40f6d942f5ab5a84963e5f0cd2c097af543a9462`. هیچ‌کدام از نتایج CI روی SHA قبلی، پذیرش SHA جدید محسوب نمی‌شوند.


## ممیزی کامیت‌محور نمونه‌های زنجیره‌ای — Snapshot 2026-12-06
- **#3548 / UI tokens:** Patch هفت‌فایلی شامل تغییر Primary به فیروزه‌ای `#078B91`، تغییر سطوح/رنگ‌ها و Home با چهار فیلتر (بدون Center) است؛ این با DEC-005/DEC-008/DEC-010 تعارض مستقیم دارد. این PR بر اساس شاخه Canonical قدیمی ساخته شده و به‌عنوان تغییر قابل انتقال رد می‌شود؛ هیچ بخشی از پالت یا Home contract آن وارد شاخه رسمی نشود. اعداد مقایسه Commitها به دلیل تاریخچه‌های بسیار بزرگ/محدودیت API، مبنای تشخیص Unique Commit قرار نگرفتند.
- **#3633 / Task JSON field contract:** تغییر نام `_knownJsonKeys` به `jsonFieldNames` در شاخه Canonical حاضر است؛ در نتیجه این بخش از تغییر از قبل در مسیر رسمی وجود دارد.
- **#3634 / second backup file:** تست رسمی فعلی `test/independent_sqlite_backup_restore_test.dart` از `secondBackupFile` مستقل استفاده می‌کند و Restore دوم را از فایل دوم می‌خواند؛ سهم اصلی این PR در تست موجود است. تست فعلی به علت Future خام `File.exists()` در WidgetTest دچار Hang بود که اصلاح شده و منتظر CI جدید است.
- **#3639 / nested unknown fields:** PR از APIای به نام `preservedUnknownFields` استفاده می‌کند که در مدل Canonical وجود ندارد؛ مدل فعلی از `extensionData` استفاده می‌کند. `TaskReminder.toJson` و `FollowUp.toJson` فیلدهای توسعه را حمل می‌کنند، Follow-up نیز `extension_json` در SQLite دارد، و تست مستقل A→B فیلدهای ناشناخته Reminder/Follow-up را می‌آزماید. اجرای تست اول در SHA `9413dc2` موفق شد؛ تست دوم همان فایل به دلیل Hang فایل‌سیستم متوقف شد. بنابراین PR #3639 به شکل فعلی cherry-pick نمی‌شود؛ اگر تست جدید نشان داد شکاف واقعی وجود دارد، اصلاح باید با API فعلی و آزمون رگرسیون مستقل انجام شود.
- **#3463 / M2M v19/v20:** Main فعلی `G1DriftSchema.version=7` و فاقد جداول M2M است. شاخه Canonical فعلی `G1DriftSchema.version=9` دارد و مهاجرت `g1_rev10_hierarchy_v9_migration.dart` جداول canonical `center_projects` و `project_categories` را می‌سازد. بنابراین طرح مستقل v19/v20 این PR نباید به‌صورت wholesale وارد شود؛ مسئله واقعی، اثبات مسیر ترتیبی Main v7 تا Canonical v9 و پذیرش داده/رابطه/rollback است. PR #3463 یک تاریخچه diverged بزرگ دارد و تنها در صورت کشف یک رفتار مفقود مشخص، ایده یا تست آن جداگانه بررسی می‌شود.
- **#3384 / envelope migration:** هنوز بررسی فایل‌به‌فایل و Unique Commit کامل نشده؛ در قرنطینه باقی می‌ماند.

این نمونه‌ممیزی به معنی بسته‌شدن PRها نیست. PRها و شاخه‌ها تا پایان بررسی همه کامیت‌ها حفظ می‌شوند؛ هیچ حذف یا بستن گروهی انجام نشده است.


## Branch inventory — live GitHub count 2026-12-06
- GitHub REST Branches API was paged through all results: **1,486 branch refs** were returned (pages 1–14: 100 each; page 15: 86; page 16 empty).
- Exactly two refs are the protected product line endpoints: `main` and the sole Canonical Development branch `recovery-02/main-based-integration`. The remaining **1,484 branch refs are non-canonical** and must not be used as active development routes.
- The 144 open PRs contain 144 distinct head branch names (including #3495). Thus the open-PR inventory does not account for all branch refs; most refs have no open PR head in this snapshot and require classification against closed/merged PRs, unique commits, tags, release artifacts and provenance.
- This is an inventory count, not authorization to delete. Do not delete 1,484 refs in bulk. Preserve all history and artifacts; audit in batches, identify branch owner/PR/unique commits, recover useful changes into the canonical branch, then close obsolete PRs and delete branches only when safe.


## LIVE EXECUTION CHECKPOINT — 2026-12-07 — exact SHA 8903cc5

**Canonical route:** PR #3495, branch `recovery-02/main-based-integration`; Main remains `45e4202b03a434459e4c021a04efa7e8396359db` and was not modified. Candidate SHA: `8903cc5ddf7f966f1cb02457cc7fd1cfc69cc3f3`.

### Fresh exact-SHA evidence
- Arvin Build run [47743603747](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/47743603747): FAILURE. Analyze and test shards 0, 1, 2, 3 and 5 passed; shard 4 timed out at its 15-minute step limit. Both Debug and Release APK build jobs succeeded; release APK is unsigned CI output, not a production-signed release.
- Failed job: `quality (test-4)`, Job ID `146380615422`. The final log line confirms the Test action timed out after 15 minutes. Its trace artifact was uploaded with metadata reporting `TEST_OUTCOME=failure` and `TRACE_EVIDENCE_STATUS=MISSING`; therefore trace evidence is not accepted.
- The shard log contains a `FormatException` event from `home.task_store_load` at `lib/main.dart:444`. This is a concrete diagnostic lead, not yet proven to be the cause of the later hang. The log shows TaskStore/ProjectStore schema and load operations completing in the observed excerpt; no final Flutter test summary was emitted before timeout.
- Arvin Device Smoke run [47743603768](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/47743603768): SUCCESS on this SHA; all eight jobs visible in the run succeeded, including Home, Quick Capture, SQL persistence, SQL migration, Backup/Restore, People, Calendar and Reminder Window. This is CI smoke evidence, not physical-device acceptance.
- COMMAND 20-E run [47743603749](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/47743603749): FAILURE / `EVIDENCE_COLLECTION_STATUS=INCOMPLETE` / `COMMAND_20E_OVERALL=NO-GO`. Its complete-evidence job failed the final `.overall == PASS` assertion. Storage-persistence job passed, but the collector did not produce a complete acceptance package.
- Governance Validation, Follow-up File Persistence and Calendar Provider Acceptance runs succeeded on the same SHA. Their PASS does not override the failed Build or COMMAND 20-E gates.

### Root-cause status and next action
- Confirmed failure mode: test shard 4 exceeded its 15-minute action timeout. Do not label this a product defect or a harmless infrastructure flake until the exact stalled test is isolated.
- Diagnostic lead: `home.task_store_load` emitted a FormatException event. Inspect the corresponding test fixture/input and the complete event sequence before changing runtime parsing or weakening assertions.
- Separate collector failure: COMMAND 20-E returned incomplete evidence and NO-GO. Inspect its generated `external-workflow-wait.txt`, fetch-status files and regression summary from artifact `16027299358` before changing collector logic. Do not convert missing evidence into PASS.
- A targeted retry of failed jobs was requested for Build run `47743603747`; its new attempt must be checked against the same candidate SHA. No retry result is assumed here.
- Do not merge or release on this evidence. The latest owner instruction authorizes considering promotion/release, but does not waive the documented data-safety, exact-SHA, signing and product-acceptance gates.

**Current product state:** NOT ACCEPTED. **Build:** FAILED. **Device Smoke:** PASS ON EXACT SHA (CI only). **COMMAND 20-E:** NO-GO. **Merge/Release:** NOT READY.


## AUTOMATION ROOT-CAUSE CHECKPOINT — 2026-12-07

### Canonical PR is not enrolled in the active promotion queue
- PR #3495 currently has only the `zero-dollar-environment-smoke` label; it does **not** have `arvin-auto`.
- The active `main` workflow `.github/workflows/production-orchestrator.yml` filters all candidate PRs by the `arvin-auto` label. Its latest observed run `47889777445` processed stale PRs #2918 and #1901 and skipped them; it did not process #3495.
- Therefore the canonical PR is not currently being advanced by that orchestrator. This is a confirmed queue-enrollment gap, not a product-code failure.
- **Do not add `arvin-auto` yet.** The active `main` orchestrator's merge condition checks Fast, Build and Device Smoke, but does not check COMMAND 20-E, Governance Validation, Calendar Provider Acceptance, Follow-up Persistence, the unified Acceptance Matrix or data-safety gates. Enrolling #3495 before that guard is corrected could permit premature merge.
- The active `main` Factory REST Promotion Bridge also promotes Draft PRs based on Fast-only evidence. It does not merge, but its Ready-for-review transition is weaker than the canonical acceptance contract.
- The candidate branch contains a contract test asserting the legacy orchestrator paths are retired, but those workflow files still exist on Main until the canonical PR is merged. This transition state must remain safe; do not activate the label as a workaround.

### Release path safety
- Main's `.github/workflows/release-closure.yml` starts from successful Device Smoke on a push to Main or manual dispatch. It checks Issue #2102 and PR #1901 before creating an Arvin prerelease; both must be resolved. This is not a substitute for the full acceptance matrix.
- The workflow's later stale-prerelease cleanup is destructive to prior release records. Before any release workflow is enabled, audit the cleanup behavior and require an explicit retention/rollback policy; preserve prior tags and release assets unless their removal is specifically approved and proven safe.
- Latest observed orchestrator run `47889777445` completed successfully without merging #3495. Latest release-closure run `47889777335` was SKIPPED. No merge or release occurred in this checkpoint.

**New root blocker:** P0-10 — Promotion orchestration is not aligned with the canonical acceptance contract. Close only after a single guarded path evaluates exact SHA, PR #3495, Build, Device, COMMAND 20-E, Governance, Calendar, Follow-up, migration/backup/restore, final acceptance and owner authorization; no label-only or Fast-only promotion.


## MAIN ↔ CANONICAL BRANCH RECONCILIATION CHECKPOINT — 2026-12-07

**Scope:** Diagnose and safely resolve the apparent divergence between `main` and `recovery-02/main-based-integration`.

### Verified Git graph (live GitHub compare)
- Base branch: `main` at `45e4202b03a434459e4c021a04efa7e8396359db`.
- Canonical branch: `recovery-02/main-based-integration` at `62380624dfc11151c12ed46070d53c54e4295dc9`.
- Compare result: `ahead`; canonical branch is **1,433 commits ahead and 0 commits behind**; merge base equals the current Main SHA.
- Therefore there is no two-sided Git-history divergence and no Main-only commit to merge into the canonical branch at this checkpoint. Do not merge Main into the canonical branch, rebase, force-push, or rewrite history as a supposed fix.
- PR #3495 remains the only canonical promotion route: OPEN, DRAFT, unmerged, mergeable=true at inspection; base `main`, head `recovery-02/main-based-integration`; 1,433 commits, 460 changed files, 104,156 additions, 3,760 deletions. The scale of this promotion is a review/acceptance risk, not proof of code correctness.

### Root-cause correction
- The earlier shorthand “Main and development diverged” is inaccurate for the live Git graph. The verified problem is **promotion backlog / stale Main**, not Git ancestry divergence.
- Main remains behind because the only canonical candidate has not passed the required acceptance gates and is still a draft PR. Main must remain unchanged until the candidate is safely accepted.
- A prior exact-SHA checkpoint at `8903cc5...` is historical and must not be presented as evidence for current HEAD `6238062...`.

### Current blockers carried forward (not yet remediated by this checkpoint)
- COMMAND 20-E on SHA `62380624dfc11151c12ed46070d53c54e4295dc9` returned NO-GO; evidence collection completed but final regression summary was not PASS. The failure must be traced to the exact failed acceptance row/artifact; missing evidence must never be converted to PASS.
- Build/quality acceptance on the current SHA is not established by the older run. Re-run the required Build, Analyze, test shards, Debug/Release packaging and exact-SHA evidence after each product-code change.
- Historical defect register identifies P0 migration, SQLite ownership/relations, Backup/Restore, unknown-field/NULL preservation, and promotion orchestration gaps. Re-verify each against current HEAD before changing code; do not assume old defect status is still current.
- Promotion automation gap remains: PR #3495 is not enrolled in the active Main orchestrator, and that orchestrator's current gates are weaker than the canonical acceptance contract. Do not add an automation label or enable auto-promotion until the guard is proven to require every mandatory exact-SHA gate.
- Device Smoke CI PASS is not physical-device acceptance. No production-signed release evidence is established here.

### Safe resolution plan
1. Keep Main untouched and keep PR #3495 as the sole promotion route.
2. Reconcile all 1,433 commits and 460 changed files by risk domains, beginning with migration/data preservation, SQLite single-writer ownership, Backup/Restore, and workflow/promotion safety. Preserve history; do not cherry-pick or squash the entire candidate blindly.
3. Inspect the current COMMAND 20-E artifact and current-SHA Build job logs; identify the precise failing/missing gate and reproduce it. Fix the root cause, not the assertion or timeout symptom.
4. Re-run the complete mandatory acceptance suite on one exact candidate SHA; record run IDs, artifacts, and outcome in this register and the Acceptance Matrix.
5. Audit the promotion workflow so it cannot merge or release on label-only, Fast-only, stale-SHA, partial, or missing evidence.
6. Only after all mandatory gates pass, review the complete PR diff and promote through PR #3495 under the recorded owner authorization. Verify Main's resulting SHA and rerun post-merge smoke/upgrade checks.
7. Do not bulk-close PRs or delete branches. First inventory unique commits and artifacts; recover useful work into the canonical route, then retire duplicates individually with evidence.

### Checkpoint result
- **Git ancestry diagnosis:** VERIFIED — 0 behind / 1,433 ahead.
- **Main modified:** NO.
- **History rewritten:** NO.
- **PR merged:** NO.
- **Product code changed:** NO.
- **Release:** BLOCKED / NO-GO.
- **Next action:** exact-SHA CI and COMMAND 20-E artifact for `62380624...`, followed by defect-specific remediation and checkpoint update.

This checkpoint records diagnosis and safe operating constraints only. It does not claim the migration, data, product, build, or release blockers are fixed.


## COMMAND 20-E ARTIFACT FORENSIC CHECKPOINT — 2026-12-07

**Target source SHA:** `62380624dfc11151c12ed46070d53c54e4295dc9` (pre-documentation checkpoint SHA; source code under test).
**Evidence artifact:** [arvin-command-20e-evidence](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/47890054345/artifacts/16092897210), artifact ID `16092897210`.

### Confirmed evidence
- Flutter Analyze: PASS.
- Test shards 0, 1, 2, 3 and 5: PASS.
- Test shard 4: FAILURE because the GitHub Actions Test step exceeded its 15-minute timeout. Its trace artifact `16092757692` contains only the missing-evidence metadata; no usable JSONL trace was emitted.
- Debug APK build: PASS; Release APK build: PASS as **unsigned CI artifact only**.
- Device Smoke CI: PASS across its eight scenarios, including SQL persistence/migration, Backup/Restore, People, Calendar and Reminder. This is emulator/CI evidence, not owner-device acceptance.
- Follow-up persistence, Calendar Provider Acceptance, Governance Validation, ProjectStore persistence, Calendar restart and cleanup checks: PASS on source SHA `62380624...`.
- COMMAND 20-E overall: NO-GO because Build failed and the final regression summary was not PASS. Do not treat the passing sub-gates as an overall pass.

### Shard 4 forensic narrowing
- The failed job was `quality (test-4)`, job ID `146881889551`, in Build run `47890054124`.
- Its last emitted passing test was `test/work_agenda_pdf_renderer_test.dart: existing PDF renderer builds grouped Work Agenda bytes` at 18:34:52 UTC. The process then emitted repeated Helvetica/PDF font Unicode warnings and produced no further test completion output before the 15-minute timeout at 18:45:57 UTC.
- The PDF test source injects Helvetica/HelveticaBold and asserts generated PDF bytes. The warning is consistent with the chosen test font lacking Persian glyph coverage, but **the available log does not prove that the font warning caused the hang**. It is a diagnostic lead only.
- An earlier Home test emitted a FormatException trace at `home.task_store_load`, but the trace shows the operation completed and subsequent Home tests passed. This is not established as the shard timeout cause.
- No test assertion failure was observed before timeout. No timeout increase, assertion weakening, test deletion or blind font substitution is authorized as a “fix”.

### Retry / next forensic action
- A retry of failed job `146881889551` was requested via GitHub Actions. At checkpoint update, GitHub reported the workflow run queued and no completed retry result was available. Treat it as pending, not PASS.
- If retry reproduces the same hang, isolate the final test and preceding test-file cleanup/resource lifecycle. Run the PDF renderer test alone and with the preceding shard-4 subset; inspect open timers, isolates, streams, image/font resources and asynchronous teardown. Keep the existing 5-minute per-test timeout and 15-minute job step timeout until evidence identifies the correct bound.
- Once the root cause is corrected, rerun all required shards and COMMAND 20-E on the new exact SHA.

### Checkpoint result
- Artifact inspection: COMPLETED.
- Root cause of shard-4 hang: **NOT YET PROVEN**.
- Retry: REQUESTED / PENDING.
- Product code modified for this defect: NO.
- Main modified / PR merged / release published: NO.
- Release: BLOCKED / NO-GO.



## LIVE RECONCILIATION CHECKPOINT — 2026-12-07 (follow-up)

**Purpose:** Refresh the Main/development comparison and reconcile the previously requested shard-4 retry with newly observed exact-SHA workflow runs.

### Live Git graph
- Main remains at `45e4202b03a434459e4c021a04efa7e8396359db`.
- Canonical branch compare now reports **1,438 commits ahead / 0 behind**; merge base remains exactly Main SHA `45e4202...`.
- The count increased from the earlier checkpoint because new commits landed on the canonical branch. There is still no Main-only ancestry to merge into development. This is a promotion backlog, not two-sided history divergence.
- PR #3495 remains OPEN / DRAFT / UNMERGED; the PR metadata reports 1,438 commits and 461 changed files. No Main write or merge was performed.

### Fresh workflow evidence observed
- COMMAND 20-E run `47901064286` is queued for branch `recovery-02/main-based-integration`, head SHA `34f099babfe3ac7625090bed374a1f7541dfbfaf`; it is **PENDING**, not PASS.
- Device Smoke run `47901062033` is queued for the same head SHA `34f099babfe3ac7625090bed374a1f7541dfbfaf`; it is **PENDING**, not PASS.
- The older COMMAND 20-E run `47890054345` remains completed with conclusion FAILURE on source SHA `62380624...`. Its latest reported attempt is still 1; therefore the earlier single-job retry request has **not been verified as a completed retry attempt**. Do not count it as a pass or as a successful reproduction.
- The previously inspected Build run `47890054124` targeted SHA `62380624...`; its shard-4 timeout remains a historical failing result and does not describe the new documentation HEAD.
- The current exact-SHA Build result has not yet been confirmed from the available run listing. Missing Build evidence remains a blocker.

### Interpretation / next actions
- Two exact-head workflows have now been observed queued after the latest checkpoint commit. Wait for their completion and inspect every job/artifact against the exact run SHA.
- Locate or trigger the required Build workflow for the same exact head only through the repository's existing approved workflow path; do not fabricate a pass from prior SHA runs.
- Continue isolating the shard-4 PDF renderer test only if a fresh Build reproduces the timeout. The Helvetica warning remains a lead, not a proven root cause.
- Do not merge the 1,438-commit candidate merely to make the branch counts equal. Promotion requires the full fail-closed acceptance contract, complete diff/data-safety review, and post-merge verification.

### Checkpoint result
- Git graph: VERIFIED — 1,438 ahead / 0 behind; merge base = Main.
- Main changed: NO.
- PR #3495 merged: NO.
- Fresh COMMAND 20-E: QUEUED / PENDING on `34f099b...`.
- Fresh Device Smoke: QUEUED / PENDING on `34f099b...`.
- Exact-head Build: NOT YET VERIFIED.
- Shard-4 root cause: NOT PROVEN.
- Release: BLOCKED / NO-GO.


## MAIN / CANONICAL BRANCH RECONCILIATION — LIVE CHECKPOINT 2026-12-07 23:17 ASIA/TEHRAN

**Audit scope:** Main vs the sole canonical development branch; current PR ancestry; exact-SHA workflow evidence; current owner authorization.

### Verified Git graph
- Main: `45e4202b03a434459e4c021a04efa7e8396359db`.
- Canonical PR #3495 branch: `recovery-02/main-based-integration`.
- Latest observed canonical head: `1448c87b59f65aab52253e6681c9122843d9c2a1` (confirmed by the latest PR checkpoint comment and the live compare count).
- Live compare: **1,439 commits ahead / 0 behind**; merge base is exactly Main SHA `45e4202...`.
- Conclusion: this is **not a two-sided Git ancestry divergence**. The canonical development branch already contains Main's full history; Main has no unique commit missing from development. The outstanding difference is a very large, unpromoted development backlog (1,439 commits / 461 changed files), not a need to merge or rebase Main into the development branch.
- Do not merge Main into development, rebase, force-push, squash the full history, or reset either ref to make the counts appear equal. Such actions would not solve the real acceptance backlog and could discard provenance.

### PR and owner authority
- PR #3495: OPEN / DRAFT / UNMERGED; base `main`; remains the sole canonical promotion route.
- The Product Owner's explicit autonomous-completion authorization is recorded as DEC-018 in `docs/governance/DECISION_LOG.md`. Development, testing and PR management are authorized. Merge/release categories are owner-authorized, but only after all technical/data/device/signing gates pass.
- Main is unchanged. No merge, release, deployment, force-push, history rewrite, branch deletion or production database operation was performed.

### Exact-head evidence at `1448c87...`
- Combined commit status: **no status checks returned**.
- Pull-request workflow runs queried for this exact SHA: **none returned**.
- Therefore the live PR head has no verified complete exact-SHA acceptance set.
- COMMAND 20-E run `47890054345` was on older source SHA `62380624...`; its `complete-evidence` job `146883833934` failed because `regression_summary.json` did not satisfy `.overall == "PASS"`. Storage-persistence job `146877551325` passed. This is an explicit NO-GO, not a workflow infrastructure success.
- Build run `47890054124` did not return jobs in the current inspection; the previous exact-SHA shard-4 timeout remains historical failure evidence, not a current-head result.
- Zero Dollar Environment run `47902912206` on SHA `34f099...` failed its exact-head guard because the PR head had moved by the time the diagnostic compared `PR_HEAD_SHA` to `TARGET_SHA`. This is a stale-target guard failure, not proof of an Android product defect.
- Build run `47902912109` on `34f099...` was cancelled after the canonical branch moved; it is not PASS.
- All these runs are older than the live head and cannot be transferred to it.

### Root-cause classification
1. **Git ancestry:** VERIFIED — Main is fully contained in canonical development; 0 behind.
2. **Promotion backlog:** VERIFIED — 1,439 commits / 461 changed files remain unpromoted and require a complete risk-based review and acceptance; do not treat commit count equality as the goal.
3. **Exact-SHA CI coverage:** BLOCKED — current head has no returned status checks or PR workflow runs.
4. **COMMAND 20-E:** BLOCKED — complete-evidence rejected the old SHA's regression summary.
5. **Build shard 4:** UNRESOLVED — prior timeout root cause not proven; do not increase timeout or weaken/remove tests.
6. **Zero-dollar smoke:** STALE-TARGET failure on `34f099...`; reconcile dispatch so the guard and test use one frozen PR head.
7. **Data safety, migration, backup/restore, Reminder, product UX, physical device, production signing:** remain NOT ACCEPTED as recorded in the Unified Acceptance Matrix.

### Next execution order
1. Freeze and re-read the live PR head before launching any workflow; ensure all required workflows target that same SHA and that no new commit supersedes it mid-run.
2. Run/inspect Build (Analyze, all six shards, Debug and unsigned Release APK, async/trace), Device Smoke, COMMAND 20-E, Calendar Provider, Follow-up Persistence and Governance Validation on the same frozen head.
3. Inspect the COMMAND 20-E evidence artifact and reproduce the first failing acceptance predicate; fix the source/evidence producer, not the final assertion.
4. Isolate shard-4 timeout with the existing time limits; prove the root cause before changing runtime/test harness behavior.
5. Continue migration and independent SQLite A→B backup/restore acceptance, plus product P0/P1 acceptance. Preserve all valid unique commits from quarantined PRs before any closure/deletion.
6. Only after a single exact SHA satisfies the full Acceptance Matrix, use PR #3495 for the authorized promotion and verify Main's resulting SHA plus post-merge checks.

### Checkpoint result
- Git ancestry reconciliation: **VERIFIED**.
- Main changed: **NO**.
- Main-only commits missing from development: **NONE**.
- Canonical branch moved/reset/rebased: **NO**.
- Current-head CI acceptance: **NOT VERIFIED**.
- Product acceptance: **NOT ACCEPTED**.
- Merge / release: **NOT PERFORMED — TECHNICAL GATES OPEN**.


## LIVE CONTINUATION CHECKPOINT — 2026-12-09

**Exact source candidate inspected:** `b356f518d69a5ef0b9b308054cd6e20b3f27ac8b`  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` (unchanged)  
**Canonical route:** `recovery-02/main-based-integration` → PR #3495 → `main`.  
**PR #3495:** OPEN / DRAFT / UNMERGED. No Main write or release.

### Exact-SHA CI and COMMAND 20-E
- PR Build run `48144373344`; targeted retry of failed job `147784442812` completed **FAILURE**. The Test step again reached its unchanged 15-minute timeout.
- The final emitted passing test was `test/work_agenda_pdf_renderer_test.dart: existing PDF renderer builds grouped Work Agenda bytes` at 20:27:10 UTC; the Test step was terminated at 20:37:45 UTC. No assertion failure was emitted. The trace extraction step recorded `TRACE_EVIDENCE_STATUS=MISSING` because the test process was killed before extraction.
- The retry log references 186 distinct test files, but it does not provide a final successful test-run summary. Do not infer all suites completed.
- Root cause of the process hang remains **NOT PROVEN**. The PDF renderer is the last observed completed test, not an established cause. Do not increase timeouts, remove tests, or weaken assertions.
- Build lanes on this SHA: Analyze PASS; shards 0,1,2,3,5 PASS; shard 4 FAILURE; Debug APK PASS; unsigned Release APK PASS; Async Runner PASS; Trace JSONL PASS.
- COMMAND 20-E PR run `48144378500`, artifact `16208876684`, digest `sha256:4717c5f97a963d05906fefb63c1b740fe660175d340dfbcd02129ff29e281361`: exact target SHA matched, overall **NO-GO** because selected Build failed on shard 4.
- On the same SHA: Device Smoke (8 scenarios), Calendar Provider, Follow-up Persistence and Governance PASS. These are CI/emulator results, not physical-device/signing acceptance.

### SQLite A→B restore evidence
- Build run `48144373344`, Analyze job `147755216371`, ran `test/independent_sqlite_backup_restore_test.dart`; log ended **All tests passed!** (2 tests).
- Proven on this SHA: independent file A→backup→database B; repeat restore without duplicates; identity/nullable/extension-data and listed relation preservation; close/reopen; injected failure rollback; `PRAGMA integrity_check=ok`; empty `PRAGMA foreign_key_check`.
- This is a verified core slice, not full backup acceptance. Encrypted-backup behavior and all Person Directory exclusion/tombstone parity still need their dedicated evidence.

### Schema-version reconciliation — code and workflow evidence
- Current canonical code declares `G1DriftSchema.version = 9`.
- Its ordered path is Main v7 → additive transactional v8 base migration (`G1MainV7ToV8Migration`) → additive transactional v9 hierarchy migration (`G1Rev10HierarchyV9Migration`) → marker-based Person Directory exclusion and Occurrence mirror migrations.
- Historical source SHA `310c0e20e3447c488c1e1c102c38bea5040708ca` declares schema version 19. Historical source SHA `812082964c649be7660c41213209ec34aea7167b` declares schema version 20 and contains a separate v19→v20 M2M migration. These are distinct historical source snapshots, not steps in the current v7→v8→v9 installer. Do not downgrade or splice them into the current schema by changing a version integer.
- `command-48-r-v19-compatibility.yml` runs the actual historical v7→v19 installer on an isolated v7 fixture.
- `command-49-r-v19-safety.yml` and `command-50-r-occurrence-forensic.yml` run the historical v19 retry/rollback and occurrence forensic harnesses; their test files are deliberately excluded from general shards because they require dedicated historical fixtures.
- `arvin-historical-migration.yml` checks out both historical v19 and v20 source SHAs and opens the v7 fixture read-only. It verifies historical runtime/source compatibility; it does **not** itself execute a v7→v20 migration.
- Therefore v7→v8→v9 source migration is present; historical v7→v19 and v19→v20 remain separate acceptance tracks. A full v7→v20 migration acceptance is **not established** by the read-only runtime workflow.

### Scope and current defect states
- P0-01 Build acceptance: **VERIFICATION PENDING** — shard 4 fails.
- P0-03 COMMAND 20-E: **VERIFICATION PENDING** — exact artifact NO-GO.
- P0-04 independent Restore/Rollback: **PARTIAL / VERIFICATION PENDING** — core A→B slice passes; encrypted backup and remaining parity gates open.
- P0-05 encrypted Backup: **OPEN**.
- P0-06 migration/version parity: **OPEN** — current v9 path and historical v19/v20 tracks must be independently evidenced; v7→v20 migration is not yet proven.
- P0-07 complete relation-graph restore: **OPEN** pending full Center↔Project and Project↔Category backup/restore parity.
- DEC-002 explicitly keeps P2P / multi-device sync out of release scope until a new owner decision. P2P is therefore not a current release gate.
- Merge/release remain blocked by technical gates. No timeout, test, assertion, Main history or release guard was changed in this checkpoint.


---

## LIVE CONTINUATION CHECKPOINT — 2026-12-10 — exact source SHA 493db947 / remediation cd216559

**Canonical route:** PR #3495, branch `recovery-02/main-based-integration`. Main remains `45e4202b03a434459e4c021a04efa7e8396359db`; no Main write, merge, release or deployment was performed.

### Exact-SHA evidence on source `493db94718166aba40fa420e2bdbc196ea00d681`

- Build run [48302632769](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/48302632769): **FAILURE**. Canonical-path guard, Analyze, independent SQLite A→B core test, Debug APK, unsigned Release APK, trace JSONL and Async Runner passed. Test shards 0, 1, 2 and 3 passed; shard 4 timed out at its existing 15-minute limit; shard 5 failed one Reminder Window widget test.
- Shard 4 log ends after the Work Agenda PDF renderer test passed, then emits no further test completion before the 15-minute timeout. No failing assertion or trace identifies the stalled test. **Root cause remains UNPROVEN**; do not change timeout or remove tests as a workaround.
- Shard 5 failure was exact and reproducible in the test contract: `Snooze action updates the same Reminder through the picker flow` expected `Navigator.pop` to remove `TaskReminderWindow`, but mounted that dialog widget directly as the app's root Home body. The production widget correctly pops its dialog route; the fixture was not using a dialog route.
- Remediation commit [cd216559e23a190fd92c6f9dcf81080b8c4d5eed](https://github.com/mobinpda-lab/Arvin-clean/commit/cd216559e23a190fd92c6f9dcf81080b8c4d5eed) changes only `test/widgets/task_reminder_window_test.dart` to open the Reminder Window through `showDialog`, matching production navigation. This is a test-harness correction, not a claim that the test has passed; fresh CI on the new SHA is required.
- COMMAND 20-E run [48302632848](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/48302632848): **NO-GO** because exact-SHA Build was FAILURE. Its storage-persistence phase passed: Flutter Analyze, parser tests, file-backed ProjectStore persistence, real SharedPreferences write/force-stop/fresh-process read, and cleanup. The collector's overall assertion correctly rejected the failed Build.
- Device Smoke run [48302633129](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/48302633129): **SUCCESS** for all eight CI emulator scenarios (Home, Quick Capture, SQL persistence, SQL migration, Backup/Restore, People, Calendar, Reminder Window). This is CI emulator evidence, not physical-device acceptance.
- Zero Dollar Environment run [48302617803](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/48302617803): **CANCELLED** during emulator/KVM environment verification; it is not a pass.

### Entity, relationship, migration and recovery state

- Approved contract remains: Center↔Project M2M; Project↔Category M2M; optional Task→Center/Project/Category 0..1; Task↔Tag M2M; Person is independently reusable and linked to Task/Follow-up.
- Canonical source declares Drift schema v9 with ordered Main v7→transactional v8→transactional v9 hierarchy migration and marker-based Person exclusion / Occurrence mirror steps. This is source implementation evidence, not complete historical migration acceptance. Full v7→v20 migration is **NOT ESTABLISHED**; historical v19/v20 tracks must not be spliced into the active v7→v9 installer.
- Independent SQLite A→B core test passed on this SHA: independent file B, repeat restore without duplicates, listed identity/nullable/extension-data/relation preservation, close/reopen, injected failure rollback, `integrity_check=ok`, and empty `foreign_key_check`. Full Backup acceptance remains **PARTIAL**: encrypted wrong-password/no-write, exactly-one-write, busy recovery, Person Directory exclusion/tombstone parity, and full Center↔Project / Project↔Category relation parity remain open.
- Product/UI acceptance remains open for full People management, Checklist/Recurrence end-to-end, Home/Report coverage, Calendar recovery/duplicate prevention, typography/RTL device acceptance and physical-device validation.
- PR #3495 remains the sole OPEN/DRAFT/UNMERGED promotion path. DEC-018 authorizes the owner-approved action categories, but no promotion gate is waived. Release remains **BLOCKED / NO-GO**.

### Next execution order

1. Run and inspect Build + COMMAND 20-E + Device Smoke on the remediation HEAD `cd216559...`; confirm the dialog-route test now passes.
2. Isolate shard-4's stalled test without raising its timeout or weakening coverage. Use a targeted split/reproduction to identify the exact test before changing production code or harness behavior.
3. Continue full relation-graph and Person tombstone Backup/Restore parity, encrypted backup acceptance, and historical migration evidence.
4. Reconcile the remaining non-canonical PR/branch histories only after unique commits and evidence are preserved; do not close/delete blindly.
5. Update this checkpoint with the new exact SHA and run/artifact IDs after each meaningful stage.

**Acceptance:** NOT ACCEPTED. **Build:** FAILED on prior source SHA; remediation awaiting fresh CI. **Data safety:** PARTIAL. **Merge/Release:** BLOCKED / NO-GO.


---

## LIVE CONTINUATION CHECKPOINT — 2026-12-14 — exact HEAD c599dd035a19238f18e201d260d8298cb605a8a3

**Canonical route:** PR #3495, branch `recovery-02/main-based-integration` → `main`.  
**Observed Main SHA:** `45e4202b03a434459e4c021a04efa7e8396359db`.  
**Observed PR state:** OPEN / DRAFT / UNMERGED.  
**Observed canonical HEAD:** `c599dd035a19238f18e201d260d8298cb605a8a3`.  
No merge, Main write, release, deployment, force-push or branch deletion was performed.

### Exact-SHA workflow evidence

All following workflow runs target the exact HEAD above:

- Build run [49077095578](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49077095578): **FAILURE**.
  - Canonical path guard: PASS.
  - Analyze and independent SQLite A→B test: PASS.
  - Debug APK and unsigned Release APK: PASS.
  - Async Runner regression and trace JSONL: PASS.
  - Test shards 0, 1, 3 and 5: PASS.
  - Test shard 2: FAILURE — 306 tests passed, then `test/backup_page_encrypted_restore_test.dart` timed out after 10 minutes in the test named `wrong encrypted-backup passphrase is rejected before any restore snapshot or write`.
  - Test shard 4: FAILURE — the Test step timed out after 30 minutes. Last emitted passing tests included `task_dialog_test.dart`, `work_agenda_page_test.dart` and `work_agenda_pdf_renderer_test.dart`; no assertion failure or final test summary identifies the active stalled test. Trace artifact for shard 4 reports MISSING.
- Device Smoke run [49077095653](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49077095653): **SUCCESS** (all eight CI emulator scenarios). This is not physical-device acceptance.
- Calendar Provider Acceptance run [49077095733](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49077095733): **SUCCESS**.
- Follow-up File Persistence run [49077095632](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49077095632): **SUCCESS**.
- Governance Validation run [49077095599](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49077095599): **SUCCESS**.
- COMMAND 20-E run [49077095656](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49077095656): **FAILURE / NO-GO**.
  - ProjectStore file persistence passed.
  - The real SharedPreferences fresh-process stage failed while Gradle attempted to fetch Kotlin Gradle plugin artifacts; Maven Central returned HTTP 429 Too Many Requests.
  - Calendar process restart was consequently recorded as FAILURE; cleanup was NOT TESTED. This run does not establish a Calendar product defect because the Android build did not complete successfully.

### Root-cause classification — do not overstate

1. **Encrypted wrong-password test — OPEN / ROOT CAUSE NOT PROVEN.** The current test encrypts a fixture, opens the real BackupPage flow, submits a wrong passphrase and waits for `onRestoreComplete`. Production `_restore` calls that callback in its `finally` block, including on decode failure. The CI log establishes a timeout but does not show which asynchronous stage failed to settle. The Argon2id derivation, WidgetTester `runAsync` boundary, dialog completion and callback delivery must be instrumented/reproduced before changing production crypto or test expectations. The required invariant remains: wrong password must cause zero snapshot reads and zero writes.
2. **Shard 4 — OPEN / ROOT CAUSE NOT PROVEN.** The separate diagnostic Snooze test step succeeded, but the general Shard 4 Test step later timed out. The last visible passing test is not proof of the stalled test. Preserve the existing test coverage and timeout while isolating the exact test and asynchronous teardown/lock lifecycle.
3. **COMMAND 20-E Gradle 429 — ENVIRONMENT FAILURE CONFIRMED.** Maven returned HTTP 429 while resolving Kotlin Gradle plugin BOM dependencies. ProjectStore persistence itself passed. Retry with bounded backoff or a fresh CI attempt may distinguish transient repository throttling from a persistent build problem; do not mark Calendar restart PASS until the full two-process test and cleanup finish.
4. **Exact-SHA gate — CORRECTLY FAIL-CLOSED.** COMMAND 20-E did not accept the failed Build and incomplete storage evidence. Do not weaken the `.overall == PASS` gate or infer success from the other green workflows.

### Retry attempt

A targeted GitHub Actions rerun request for failed jobs was attempted, but GitHub returned HTTP 403 stating that the containing workflow run was already running. No retry completion is claimed. Re-read the run/attempt state before requesting another retry.

### Next execution order

1. Reproduce the encrypted wrong-password timeout in isolation; add stage-level, secret-free diagnostics around dialog return, envelope decode/KDF completion, catch/finally and callback delivery. Keep assertions that prove zero snapshot reads and zero writes.
2. Make the isolated Task Reminder Window widget test run even when the general Shard 4 Test step fails, then identify the exact stalled general-suite test from deterministic shard membership and teardown traces. Do not raise limits or exclude tests to hide the hang.
3. Retry COMMAND 20-E only after Build evidence is available; if Maven 429 recurs, implement bounded dependency-fetch retry/cache behavior in the workflow without treating infrastructure retry as product acceptance.
4. Freeze the resulting new HEAD, run every required gate against that one SHA, and update this register with exact run IDs and outcomes.
5. Keep PR #3495 OPEN / DRAFT / UNMERGED and Release BLOCKED / NO-GO until the unified Acceptance Matrix and data-safety gates pass.

### Checkpoint result

- Live branch/PR identity: **VERIFIED**.
- Exact-SHA Build: **FAILURE** (shards 2 and 4).
- Device Smoke: **PASS ON EXACT SHA — CI emulator only**.
- Calendar Provider / Follow-up Persistence / Governance: **PASS ON EXACT SHA**.
- COMMAND 20-E: **NO-GO** (Gradle 429; Calendar restart and cleanup incomplete).
- Encrypted wrong-password root cause: **NOT PROVEN**.
- Shard-4 root cause: **NOT PROVEN**.
- Product acceptance: **NOT ACCEPTED**.
- Main changed / PR merged / release published: **NO**.
- Release: **BLOCKED / NO-GO**.


---

## LIVE CONTINUATION CHECKPOINT — 2026-12-14 — exact source SHA ffa45c225a9b5ab69f315d53f2c0cb80c4c74957

**Canonical route:** PR #3495, branch `recovery-02/main-based-integration` → `main`.  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` (unchanged).  
**PR #3495:** OPEN / DRAFT / UNMERGED.  
**Source HEAD under verification:** `ffa45c225a9b5ab69f315d53f2c0cb80c4c74957`.

### Reconciliation from prior checkpoint

The previous checkpoint commit `ffa45c2` did not contain product-code changes; it recorded the forensic findings for source SHA `c599dd0`. The current source SHA includes the prior code changes:
- `8e9a02d`: replaced a hanging `pumpAndSettle` in the wrong-password WidgetTest with a completion future and `tester.runAsync`.
- `c599dd0`: advanced the passphrase dialog reverse transition by 300 ms before awaiting the restore completion signal.
- `6d544af`: moved the full Task Reminder Window widget test file out of the general six-way shard and added an isolated execution step in shard 4. Test coverage is intended to remain once, not be dropped.
These are attempted remediations, not accepted fixes until the current exact-SHA tests pass.

### Fresh exact-SHA workflow runs observed

All run records below reported `head_sha=ffa45c225a9b5ab69f315d53f2c0cb80c4c74957`:

- PR Build: [49239577826](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49239577826) — QUEUED at last poll. Canonical path guard, async-runner regression and trace JSONL jobs had passed; Debug/Release APK builds and all quality shards were still pending/running.
- PR Device Smoke: [49239577809](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49239577809) — QUEUED at last poll; selected emulator scenarios had started.
- PR COMMAND 20-E: [49239577947](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49239577947) — IN PROGRESS; Analyze, evidence-parser tests and file-backed ProjectStore test passed; real SharedPreferences fresh-process stage was still running.
- PR Calendar Provider: [49239577936](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49239577936) — IN PROGRESS; exact-SHA guard and setup passed; real provider instrumentation still running.
- PR Follow-up File Persistence: [49239577886](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49239577886) — SUCCESS.
- PR Governance Validation: [49239577889](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49239577889) — SUCCESS.
- Push all-test-files diagnostic: [49239568005](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49239568005) — IN PROGRESS; individual test-file isolation was running to locate the general-suite hang.
- Push Zero Dollar Environment Smoke: [49239568023](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49239568023) — IN PROGRESS; environment/emulator validation still running.
- Push COMMAND 20-E: [49239568010](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49239568010) — IN PROGRESS; storage persistence stage still running.
- Push Build: [49239567945](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49239567945) — Build jobs and shards were queued/running at last poll.

### Forensic interpretation

1. **Encrypted wrong-password timeout:** The current test now waits for `onRestoreComplete` rather than calling `pumpAndSettle` while the page's indeterminate progress animation is active. The passphrase dialog is also given 300 ms to complete its reverse transition. The prior 10-minute timeout is therefore not yet proven fixed. The exact-SHA test-2 job and all-test-files diagnostic must show completion; if it fails again, add secret-free stage diagnostics around dialog future completion, encrypted decode/KDF entry/exit, catch/finally and callback delivery. Keep zero snapshot reads and zero writes as hard assertions.
2. **Shard 4:** The full Reminder Window test file is now run in a separate step after the general shard. The workflow also runs the Snooze test in a diagnostic-only step. This helps distinguish a single-file defect from an accumulated shard lifecycle leak, but the general shard's stalled test remains unidentified until the diagnostic job emits its per-file results.
3. **Gradle 429 / COMMAND 20-E:** Current run had not reached a terminal result. Do not retry or report Calendar restart as PASS until the real fresh-process read and cleanup finish. If 429 recurs, diagnose dependency-resolution throttling separately from product storage behavior.
4. **No source-code change in this continuation:** This turn inspected the current code, test harness, workflow and commit diffs. No product-code fix was committed because the exact-SHA reproductions were still active and the root causes were not yet proven.

### Checkpoint result at last poll

- Current source SHA: `ffa45c225a9b5ab69f315d53f2c0cb80c4c74957`.
- Encrypted wrong-password test: **PENDING EXACT-SHA REPRODUCTION**.
- General Shard 4 hang: **ROOT CAUSE NOT PROVEN; PER-FILE DIAGNOSTIC RUNNING**.
- COMMAND 20-E: **IN PROGRESS**.
- Device Smoke / Calendar Provider: **IN PROGRESS**.
- Follow-up Persistence / Governance: **PASS ON EXACT SHA**.
- Product acceptance: **NOT ACCEPTED**.
- Merge / Release: **BLOCKED / NO-GO**.
- Main changed: **NO**.

**Next required action:** Poll the exact run IDs above to terminal status, inspect failed-job logs and per-file diagnostic artifacts, then make only evidence-supported code/workflow fixes and rerun all required gates on one frozen SHA. Do not change timeout limits, weaken assertions, or exclude coverage as a workaround.


---

## OWNER AUTHORIZATION + LIVE CI CHECKPOINT — 2026-12-14 — branch HEAD d7888ea

### Owner authorization

The Product Owner (Mobin) explicitly authorizes autonomous actions necessary to complete Arvin, including source and test fixes, workflow and build-system corrections, integration, PR management, merge and release. This authorization removes the need to request a separate permission solely for those action categories.

This authorization does **not** waive technical acceptance, security, privacy, data integrity, migration, backup/restore, signing, provenance or release gates. Do not claim completion without evidence. Preserve tests and assertions; do not hide failures by excluding coverage, weakening checks or changing timeouts without a proven technical justification. Use the single canonical development path: PR #3495 / branch `recovery-02/main-based-integration` → `main`.

### Live GitHub identity

- PR #3495: OPEN / DRAFT / UNMERGED; mergeable=true; mergeable_state=unstable.
- Branch HEAD: `d7888ea0a9377546339158e064e7de2dff897f4f`.
- Main base SHA: `45e4202b03a434459e4c021a04efa7e8396359db` (unchanged).
- PR currently reports 1,525 commits, 482 changed files, +106,586 / -3,797 lines. This unusually large integration surface requires continued unique-commit, migration, data-safety and acceptance review; it is not itself proof of readiness.

### Exact-SHA workflow evidence

For source SHA `d7888ea0a9377546339158e064e7de2dff897f4f`:

- Build PR run [49240073517](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240073517): **IN PROGRESS at checkpoint**. Canonical path guard and async-runner regression passed. Debug APK job **FAILED**; Release APK and trace JSONL were still running; Analyze and six test shards were queued.
- Device Smoke run [49240073525](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240073525): **IN PROGRESS**. Canonical path guard and scenario preparation passed; Home and Quick Capture were running; remaining scenarios were queued.
- COMMAND 20-E PR run [49240073723](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240073723): storage-persistence job **IN PROGRESS**.
- Calendar Provider run [49240073478](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240073478): provider instrumentation **IN PROGRESS**.
- Follow-up File Persistence run [49240073661](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240073661): **SUCCESS**.
- Governance Validation run [49240073545](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240073545): **SUCCESS**.
- Push diagnostic/Zero Dollar runs [49240064891](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240064891) and [49240064873](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240064873) had not exposed jobs at the last poll.

### Confirmed Build failure classification

The Debug APK job [151484443062](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240073517) failed during Gradle plugin classpath dependency resolution, before Dart/Flutter compilation. The log reports missing Kotlin 2.2.21 artifacts (including `kotlin-stdlib`, `kotlin-gradle-plugin` and `kotlin-gradle-plugins-bom`) from the Gradle Plugin Portal. This is currently classified as **dependency repository resolution failure**, not a proven Dart source-code failure.

Maven Central publishes Kotlin 2.2.21 artifacts (for example the Kotlin Gradle Plugin 2.2.21 and Kotlin stdlib 2.2.21). The current `android/settings.gradle.kts` already declares `google()`, `mavenCentral()` and `gradlePluginPortal()` under `pluginManagement.repositories`. Therefore simply adding another `mavenCentral()` declaration without identifying why Gradle resolved these transitive artifacts only from the Plugin Portal would be a speculative fix. Next inspect the included Flutter Gradle build/plugin resolution and repository provenance; then make a minimal reproducible repository-routing or cache/retry correction and rerun the APK build.

### Current decision

- Build: **FAILED on Debug dependency resolution; remaining Build jobs pending**.
- Device Smoke / COMMAND 20-E / Calendar Provider: **PENDING**.
- Follow-up Persistence / Governance: **PASS on exact SHA**.
- Encrypted wrong-password and Shard 4 historical defects: **not yet cleared by this new SHA**.
- Product acceptance: **NOT ACCEPTED**.
- Merge / Release: **NOT READY; technical gates remain mandatory**.
- Main changed: **NO**.

### Next execution

1. Poll all exact-SHA runs to terminal status and inspect every failed job log/artifact.
2. Trace the Kotlin artifact repository origin through Gradle's included Flutter build; correct the underlying repository-resolution issue without arbitrary version downgrades or blind duplicate repository declarations.
3. Diagnose encrypted restore and Shard 4 using the exact test outputs; preserve zero-write and full-coverage assertions.
4. Continue migration, full relation-graph, encrypted Backup/Restore, device and product UX acceptance.
5. Freeze one candidate SHA and rerun all required gates on that exact SHA. Only after every required gate, signing/provenance checks and owner/product acceptance evidence are satisfied may PR #3495 be merged and a release published.


---

## LIVE CONTINUATION CHECKPOINT — 2026-12-14 — exact candidate ba175b5

**Canonical route:** PR #3495, branch `recovery-02/main-based-integration` → `main`.  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` (unchanged).  
**PR #3495:** OPEN / DRAFT / UNMERGED.  
**Owner authorization:** Mobin has authorized autonomous fixes, integration, PR management, merge and release. This does not waive evidence-based acceptance or safety gates.

### Forensic results from exact predecessor SHA `9835fc0e847b9504e31721032f5373b6b38068cf`

- Build PR [49240843363](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240843363): Debug and unsigned Release APK **PASS**; Analyze **PASS**; shards 0, 1, 3 and 5 **PASS**; shard 2 **FAIL** on encrypted wrong-passphrase WidgetTest; shard 4 was **CANCELLED** after the matrix failure (not a shard-4 timeout on this run).
- Build Push [49240835413](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240835413): same outcomes; shard 2 failed and shard 4 was cancelled.
- Isolated all-test-files diagnostic [49240835363](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240835363), artifact [16731191360](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240835363/artifacts/16731191360): all 289 discovered test files were processed; 286 passed, 2 failed, 1 timed out, 0 infrastructure errors. Full Task Reminder Window file passed individually (4 seconds). Thus the separate Shard 4 cancellation in the Build run must not be misreported as a fresh shard-4 timeout.
- The diagnostic artifact's actual failing tests:
  - `test/canonical_calendar_launcher_test.dart`: recurrence test failed to find the next-week card after using a synthesized fling; no evidence established a production recurrence data defect.
  - `test/home/home_filter_contract_test.dart`: the multi-center/multi-tag test expected an Apply button in the Tag filter sheet; the production Tag sheet had no Apply button and applied each checkbox immediately, unlike Center/Project/Category. This was a real UX contract inconsistency.
  - `test/backup_page_encrypted_restore_test.dart`: isolated 60-second timeout before any encrypted decode trace for that test; its fixture creation awaited Argon2id encryption directly inside WidgetTest FakeAsync.
- The trace artifact [16729483721](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240835413/artifacts/16729483721) contains no decrypt START attributable to the stalled test; the observed decrypt event belongs to another test earlier in the shard. The failing test performs `writer.prepareBackupBytes(...)` before mounting the page, while still in the WidgetTest fake-async zone. This supports a test-fixture async-zone deadlock, not a production wrong-password acceptance failure. The security invariant (wrong password → zero snapshot reads and zero writes) remains mandatory.

### Remediation committed to the canonical branch

Commit `ba175b528812bfa268bd9ee01e0a19651291bdf2` changes three files:

1. `test/backup_page_encrypted_restore_test.dart`: create the Argon2id encrypted fixture using `tester.runAsync`, outside FakeAsync. This is a targeted test-harness correction; it is not yet accepted until the wrong-password flow itself completes and proves zero reads/writes.
2. `lib/main.dart`: Tag filter now stages checkbox selection locally and exposes the same explicit «اعمال فیلتر» confirmation pattern as the other Home filter sheets. The filter is applied once on confirmation; clearing all selected tags no longer mutates the active filter prematurely.
3. `test/canonical_calendar_launcher_test.dart`: recurrence-across-weeks test advances through the canonical next-period control. The test now isolates recurrence projection from gesture velocity synthesis; swipe interaction remains a separate UI behavior.

### Exact-SHA evidence before remediation

On predecessor SHA `9835fc0e847b9504e31721032f5373b6b38068cf`:
- Device Smoke [49240843503](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240843503): all 8 emulator scenarios **PASS**.
- Calendar Provider [49240843430](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240843430): **PASS**.
- Follow-up Persistence [49240843469](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240843469): **PASS**.
- Governance [49240843374](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240843374): **PASS**.
- COMMAND 20-E [49240843438](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240843438): storage-persistence **PASS**; complete-evidence remained **IN PROGRESS** at last poll. No overall PASS may be inferred.
- Zero Dollar Environment Smoke [49240835581](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240835581): still **IN PROGRESS** at last poll.

### Current candidate and validation status

- Candidate commit: `ba175b528812bfa268bd9ee01e0a19651291bdf2`.
- Branch and PR head were verified at this SHA. Main unchanged.
- The commit was created through Git tree/commit/ref operations; this update path did not immediately surface new workflow runs in the first poll. A documentation checkpoint update follows to create a fresh PR/push event and trigger validation on the new exact SHA.
- All fixes above are **PENDING exact-SHA CI**. No PASS is transferred from `9835fc0`.
- Product acceptance: **NOT ACCEPTED**.
- Merge / Release: **NOT READY**. Keep the release blocked until Build, COMMAND 20-E, device, backup/data integrity, migration, signing/provenance and product acceptance gates are all satisfied.


### Post-checkpoint evidence reconciliation — predecessor SHA `9835fc0`

COMMAND 20-E run [49240843438](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240843438) has now completed its evidence collection. The final artifact [16729799677](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49240843438/artifacts/16729799677) confirms:
- ProjectStore file persistence: **PASS**.
- Calendar Link real Android process restart: **PASS**; all 8 links and 32 field assertions matched after verified process stop and fresh process.
- Cleanup verification: **PASS**; test keys cleaned, app data was not cleared.
- Overall COMMAND 20-E: **NO-GO**, correctly, because the exact-SHA Build was cancelled after Shard 2 failed and Shard 4 was cancelled by fail-fast. The collector's NO-GO is not a Calendar defect.

The exact candidate `4b737be0c088add3c563b11e6273f467286d142b` has PR and Push Build, Device Smoke, Calendar Provider, COMMAND 20-E and diagnostic workflows running/queued. Those runs are candidate evidence only; they do not yet establish acceptance. A final unused local variable in the recurrence test adjustment was caught during source review and removed in this commit before accepting its Analyze result.

**Current merge/release status remains BLOCKED / NO-GO.**


### Frozen candidate for next exact-SHA validation

The calendar test cleanup and COMMAND 20-E evidence reconciliation are included in commit `3037626ee25cb28a1e7c253dba5c1cc5458e9060`. The branch is being advanced with this checkpoint record so the next CI wave runs against a frozen SHA that includes the full current checkpoint. No source or test result from an earlier SHA is transferred to that new candidate.


---

## LIVE EXECUTION CHECKPOINT — 2026-12-14 — candidate 63f4b28

**Canonical branch:** `recovery-02/main-based-integration`  
**PR:** #3495 — OPEN / DRAFT / UNMERGED.  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` — unchanged.  
**Candidate SHA tested:** `63f4b285a20c44587b75a60663b5d11b68e4c49c`.

### Exact-SHA test evidence

- Build PR [49252340065](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49252340065): Analyze **PASS**; Debug APK **PASS**; Release APK build **PASS**; test shards 0, 1, 2, 3 and 5 **PASS**; shard 4 **FAIL**. The encrypted wrong-passphrase restore test is now passing in shard 2. The recurrence test in shard 4 fails because the test advances the period while Calendar is still in its default Month mode, then expects a date only seven days later. The period control is intentionally mode-aware: in Month mode it advances one month, not one week. This is a test navigation/contract mismatch; no production recurrence projection defect is established by this evidence.
- Device Smoke PR [49252340045](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49252340045): **PASS**, all eight scenarios (SQL migration, SQL persistence, backup/restore, reminder window, Home, quick capture, People, Calendar).
- Calendar Provider Acceptance [49252340309](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49252340309): **PASS**.
- Follow-up File Persistence [49252340076](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49252340076): **PASS**.
- Governance Validation [49252340289](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49252340289): **PASS**.
- COMMAND 20-E [49252340161](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49252340161): **NO-GO**, because its complete-evidence gate correctly rejects the failed exact-SHA Build. The storage-persistence subjob itself passed; no evidence gate was weakened.
- Zero-dollar Android environment diagnostic [49252327229](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49252327229): **FAIL** at emulator integration-test startup because Gradle could not resolve Flutter plugin loader artifacts from the network. This is a separate environment/dependency-resolution issue, not evidence of an application runtime failure. The standard Build's Debug and Release APK jobs did succeed on this same candidate.
- All-test-files diagnostic [49252327227](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49252327227): workflow **PASS**. Its aggregate result does not override the explicit Build shard-4 failure.

### Consolidated correction in this checkpoint

The recurrence test will explicitly select **هفتگی** before tapping `calendar-period-next`. This exercises the real user-facing weekly period mode and keeps the expected +7-day recurrence assertion meaningful. No production code, recurrence algorithm, test timeout, or assertion strength is changed.

### Entity / product readiness

- Canonical Task and recurrence projection: **device smoke and broad diagnostics passed; full recurrence widget acceptance remains blocked by the test-mode correction and must be rerun**.
- Encrypted backup rejection before restore snapshots/writes: **the previously failing widget test now passes on candidate 63f4b28**; broader independent A→B restore, repeat/rollback and data-graph parity remain required.
- SQL migration and persistence: **device smoke passed**; full sequential migration/data-preservation evidence remains required.
- Calendar Provider, follow-up persistence, governance: **PASS on candidate 63f4b28**.
- Home filters: included in the passing test shards and broad diagnostic; exact filter contract test must remain green on the next candidate.
- Overall product acceptance: **NOT COMPLETE**.

### Promotion decision

**MERGE / RELEASE: BLOCKED.** The only remaining red Build shard is a reproducible test-mode mismatch; the environment smoke has a separate Gradle network-resolution failure. APK jobs passing does not mean a signed, provenance-verified release exists. Preserve the current PR as OPEN / DRAFT / UNMERGED until the next exact-SHA Build, all acceptance gates, signing/provenance and data-safety evidence pass.


---

## LIVE EXECUTION CHECKPOINT — 2026-12-14 — forensic correction and test continuity

**Parent candidate:** `f3e9fcd20e955079b05cad12c06fae7e7a0b5fb0`.  
**Canonical PR:** #3495 — OPEN / DRAFT / UNMERGED.  
**Main SHA:** `45e4202b03a434459e4c021a04efa7e8396359db` — unchanged.

### Exact-SHA evidence observed on parent candidate

- Build PR [49266539626](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49266539626): Analyze, Debug APK, Release APK, async-runner regression, trace JSONL and shards 0, 1, 2, 3, 5 **PASS**. Shard 4 reports a failure in `canonical_calendar_launcher_test.dart` after the test attempted to tap `calendar-period-next` while the widget was disabled/off the active hit-test path. The run is still processing the remainder of the shard; no final Build conclusion is recorded here.
- Build Push [49266529443](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49266529443): Analyze, Debug APK, Release APK, async-runner regression, trace JSONL and shards 0, 1, 3, 5 **PASS**; shards 2 and 4 still running at checkpoint time.
- Device Smoke [49266539657](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49266539657): Home, Quick Capture, People, SQL migration, SQL persistence and Backup/Restore **PASS**; Calendar and Reminder Window were still running.
- Calendar Provider [49266539605](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49266539605): **PASS**.
- Follow-up File Persistence [49266539564](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49266539564): **PASS**.
- Governance [49266539638](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49266539638): **PASS**.
- COMMAND 20-E, all-test-files diagnostic and Zero-dollar environment smoke were still running; no final result is asserted.

### Correction to the prior recurrence-test diagnosis

The earlier note that Calendar defaulted to Month mode was incorrect. Source inspection confirms `CalendarPage` starts in **Week** mode. The decisive log evidence is that the next-period IconButton was disabled and the hit-test was routed through an inactive/offstage Navigator route after the test had opened and dismissed the occurrence action sheet. The test was sequencing its recurrence navigation after that modal interaction. This does not establish a recurrence projection defect in production.

### Consolidated test correction

The recurrence +7-day projection assertion is moved to the beginning of the test, while the Calendar route is the active page. It explicitly asserts the Week view and that the next-period action is enabled, advances one week, verifies the same canonical Task's next occurrence, then returns to the original date before testing Edit/Register/Delete actions. No recurrence implementation, timeout, or acceptance assertion is weakened.

### Test-continuity correction

The Build, Device Smoke and Follow-up File Persistence workflows previously used `cancel-in-progress: true`, allowing a newer commit to cancel an active exact-SHA test run. Their concurrency groups now include event type and exact candidate SHA, and `cancel-in-progress` is disabled. Build and Device Smoke matrices already use `fail-fast: false`. This ensures a later candidate does not preempt an earlier candidate's active test evidence.

**Promotion remains BLOCKED / NO-GO** until the next exact-SHA Build, Device Smoke, COMMAND 20-E, data-safety and release-provenance gates complete successfully.


---

## LIVE EXECUTION CHECKPOINT — 2026-12-14 15:35 IRST — exact HEAD 24f2a366

**Canonical branch:** `recovery-02/main-based-integration`  
**Canonical PR:** #3495 — OPEN / DRAFT / UNMERGED.  
**Exact branch/PR HEAD:** `24f2a366489d1a987368fff6ccc335560ecbc028`.  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` — unchanged.  
**Promotion:** BLOCKED / NO-GO. No merge, tag, signed release or distribution performed.

### Exact-SHA run results

- Build [49269853588](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49269853588): **FAILURE**.
  - Canonical path guard: PASS.
  - Analyze + Android V2 audit: PASS.
  - Independent SQLite Backup/Restore test (analyze lane): PASS.
  - Debug APK and unsigned Release APK: PASS; font packaging audit and APK verification passed.
  - Async Runner regression and trace JSONL lane: PASS.
  - Test shards 1, 2 and 5: PASS.
  - Test shards 0, 3 and 4: FAIL.
- Device Smoke [49269853621]: **PASS**.
- Calendar Provider Acceptance [49269853585]: **PASS**.
- Follow-up File Persistence [49269853417]: **PASS**.
- Governance Validation [49269853559]: **PASS**.
- All-test-files diagnostic [49269840510]: **PASS** as a separate diagnostic execution; it does not replace the required sharded Build.
- COMMAND 20-E [49269853486]: **CANCELLED**. Earlier same-SHA run [49269840668] was **FAILURE**. Overall acceptance is not PASS.

### Failure evidence and root-cause boundaries

1. **Shard 0 / job 151586107516:** Flutter reports `232 tests passed, 1 failed`; after test execution the trace extractor also reports malformed JSONL at source log line 1476. The exact failing test identity is not yet established by the captured excerpt. Do not label this as trace-only.
2. **Shard 3 / job 151586107598:** Flutter reports `145 tests passed, 1 failed`; trace extraction independently fails on malformed JSONL at source log line 1056. Exact failing test identity remains unconfirmed.
3. **Shard 4 / job 151586107587:** recurrence widget test fails to find the expected next-week occurrence key `reminder-card-task-due:repeat-task:2026-12-21T12:00:00.000`. The log also records a tap against a disabled `calendar-period-next` control and the 30-minute Test step eventually times out. This is a reproducible test/projection acceptance failure, not evidence that increasing timeouts is a fix.
4. Workflow source currently extracts JSONL from human-readable Flutter console output by assuming one complete JSON record per log line. This assumption is disproved by malformed-record failures on two separate shards. Do not skip malformed records or weaken trace validation; replace the console scraping path with an atomic structured trace sink/file or an equivalently lossless framing protocol, then validate record count, JSON schema, mission identity and lifecycle pairing.
5. The recurrence test must be corrected only after isolating why its next-period control is disabled and why the expected next occurrence is absent. Keep the recurrence assertion strict and do not alter production recurrence behavior without source-level evidence.

### Next execution order

1. Inspect the exact malformed source lines and identify the actual one-test failures on shards 0 and 3; determine whether trace output interleaving is a separate failure from Flutter test assertions.
2. Replace fragile console-line JSONL extraction with a lossless structured output path and add a regression test for interleaved/non-JSON console output.
3. Isolate the recurrence widget failure with its exact fixture, week-range calculation and control-enabled state; correct the underlying test or product defect without suppressing the assertion.
4. Run the three failed shards and then the full exact-SHA Build; retain all existing successful shard evidence only as historical evidence, not as a substitute for the new candidate's checks.
5. Rerun COMMAND 20-E on the same exact candidate and require Overall=PASS. Preserve the passing Device Smoke, Calendar Provider, Follow-up and Governance evidence as useful but SHA-bound.
6. Reconcile the Acceptance Matrix and update this register again only with newly observed evidence.

**Current outcome: one verified candidate has real progress, but the product is not complete and is not releasable.**


---

## LIVE EXECUTION CHECKPOINT — 2026-12-14 — CI contract + recurrence test correction

**Canonical PR:** #3495 — OPEN / DRAFT / UNMERGED.  
**Main SHA:** `45e4202b03a434459e4c021a04efa7e8396359db` — unchanged.  
**Parent tested candidate:** `8bff1b828a371f942a30b914d5a24f9f576eb0f3`.  
**Current product candidate before this checkpoint update:** `8997d3adbeb1409ca9bee96ebb3fd463dd1cdf9c`.

### Newly proven root causes

1. Two Build test shards failed on `test/ci_concurrency_contract_test.dart`, not on application code. The test still required `cancel-in-progress: true` after the workflows were deliberately changed to `false` to preserve exact-SHA test evidence. Both assertions were corrected to require `false` and retain exact-head SHA expectations. No CI cancellation safeguard was weakened.
2. The recurrence calendar widget test attempted to tap the next-period control without first ensuring it was visible. The run's own diagnostic showed the selected day remained Dec 14 and therefore only the current day's card was rendered, while the recurrence projection contained the surrounding week. The test now ensures the control is visible and pumps layout before tapping. The next-week occurrence assertion remains strict and unchanged.

### Source commits

- CI contract test correction: `0dccb8ccfa49de6f8a6ee6855cc978c57971e763`.
- Calendar next-period hit-test correction: `33fc091007fec24caf69e1e594dce4067ac8d8f4`.
- Follow-up cleanup removed an unnecessary calendar-header assertion while preserving the next-week occurrence assertion: `8997d3adbeb1409ca9bee96ebb3fd463dd1cdf9c`.

### Test continuity and current evidence

Exact-SHA runs for candidate `33fc091007fec24caf69e1e594dce4067ac8d8f4` were observed active after the two corrections:
- Build PR run `49351893697`: queued after canonical guard passed.
- Build push run `49351879366`: active; canonical guard passed; APK, trace and async-runner lanes starting.
- COMMAND 20-E push run `49351879320`: active.
- COMMAND 20-E PR run `49351893785`: active.
- Device Smoke push run `49351879341`: active; canonical guard and scenario preparation passed.
- Follow-up persistence `49351879419`: active.
- Governance `49351879500`: PASS.
- All-test-files diagnostic `49351879532`: pending at last observation.

These are historical exact-SHA executions, not final evidence for the later candidate `8997d3a...`. New checks must run against the current exact PR HEAD. No test is considered passed merely because it is queued or running.

### Still open

- Verify all six Build test shards, especially recurrence test-4 and the two CI contract shards.
- Confirm JSONL trace extraction produces a complete valid artifact on the exact candidate; do not skip malformed records.
- COMMAND 20-E must report Overall=PASS with complete exact-SHA regression evidence.
- Reconfirm Device Smoke, SQLite migration/persistence, Backup/Restore, Calendar Provider, Follow-up and Governance on a single candidate SHA.
- Broader relational data-graph parity, restore rollback/repeatability, and signed release provenance remain acceptance gates.

**Promotion remains BLOCKED / NO-GO. No merge, release, signing or distribution has been performed.**


---

## LIVE EXECUTION CHECKPOINT — 2026-12-15 — Home Task Card decision registration and exact-SHA audit

**Canonical route:** PR #3495, branch `recovery-02/main-based-integration`.  
**Parent tested code SHA:** `686d1f6b3d0250578eb91b17d4d2212f5af7979d`.  
**Main SHA:** `45e4202b03a434459e4c021a04efa7e8396359db` (unchanged).  
**PR state at audit:** OPEN / DRAFT / UNMERGED.

### Product decision registered
- New canonical specification: `docs/governance/HOME_TASK_CARD_DESIGN.md`.
- Decision ID: DEC-019; approved by Product Owner.
- This is a presentation-only contract. No source implementation, build, test acceptance or data-model change is implied by registration.
- The decision log and acceptance matrix are updated to reference DEC-019 / A-23.

### Exact-SHA workflow evidence on parent code SHA 686d1f6
- Build PR run `49352047320`: FAILURE.
  - Analyze, independent SQLite Backup/Restore test, Debug APK, unsigned Release APK, font packaging audit, APK verification, async-runner regression and canonical path guard: PASS.
  - Test shards 0, 1, 2 and 5: PASS.
  - Test shard 3: FAILURE. The exact failing test is `test/ci_concurrency_contract_test.dart: parallel-wave duplicate CI path is retired`; it still expects `cancel-in-progress: true`, while the approved exact-SHA continuity contract in the live workflow sets it to `false`. Correct the stale test expectation, not the workflow safety setting. Trace extraction separately fails on malformed JSONL at source log line 1056; do not skip malformed records or weaken trace validation.
  - Test shard 4: FAILURE / 30-minute Test-step timeout. The captured test failure in `test/canonical_calendar_launcher_test.dart:636` expects occurrence key `reminder-card-task-due:repeat-task:2026-12-21T12:00:00.000`, but finds no matching widget. This is an unresolved recurrence projection/test-fixture failure. Keep the assertion; inspect date-range, selected-day and recurrence projection inputs before changing code. A `FormatException` was also recorded during Home TaskStore load, but current logs do not prove it caused the timeout.
- Device Smoke `49352047300`: SUCCESS.
- Follow-up File Persistence `49352047251`: SUCCESS.
- Governance Validation `49352047192`: SUCCESS.
- Calendar Provider Acceptance `49352047193`: FAILURE at Gradle dependency resolution; Maven Central returned HTTP 429 while resolving Kotlin artifacts. Treat as an external dependency-resolution failure, not as proof of a Calendar product defect.
- COMMAND 20-E `49352047169`: CANCELLED during complete-evidence collection. Its storage-persistence job passed, including Flutter Analyze, file-backed ProjectStore and SharedPreferences fresh-process read. The complete-evidence job was cancelled while collecting exact-SHA regression evidence; overall COMMAND 20-E is NOT PASS.

### Next actions — anti-duplication order
1. Finish DEC-019 registration in the Decision Log and A-23 in the Unified Acceptance Matrix; keep implementation status NOT ACCEPTED.
2. Inspect the exact recurrence test fixture and production projection code for the missing 2026-12-21 card. Do not change recurrence engine or loosen the assertion without source evidence.
3. Correct the stale `cancel-in-progress` test contract to match the approved no-cancel exact-SHA workflow policy; preserve the policy.
4. Diagnose the trace JSONL extraction failure separately; retain strict record validation.
5. Retry Calendar Provider dependency resolution only through an authorized exact-SHA run after checking dependency/network availability; do not change app code for an HTTP 429.
6. Reconcile COMMAND 20-E complete evidence without rerunning successful phases unnecessarily; require a complete Overall=PASS result on one frozen candidate SHA.
7. Implement DEC-019 only after auditing existing Home Task card widgets, canonical Task/Follow-up/Next Action sources, Eisenhower state/color tokens and Task Details/history. Reuse existing implementations; no parallel store/model/repository.
8. Add the six DEC-019 scenarios and responsive/incomplete-data checks, then run exact-SHA CI and physical-device visual acceptance.

**Continuity:** Existing workflows for the prior candidate were observed completed before documentation registration. Do not cancel, supersede or relabel any run. New documentation commits require their own exact-SHA governance/CI evidence. Preserve all existing artifacts and historical results.

**Promotion:** NOT ACCEPTED / RELEASE BLOCKED — NO-GO. Owner authorization for merge/release remains recorded in DEC-018 and the 2026-12-14 PR authorization note; technical acceptance gates remain mandatory.


---

## LIVE UPDATE — 2026-12-15 — DEC-019 implementation candidate and CI hardening

**Route:** PR #3495, branch recovery-02/main-based-integration.  
**Implementation parent SHA:** d53405294424ddf3511fc629d82f78a461fe1509.  
**Promotion:** OPEN / DRAFT / UNMERGED — RELEASE NO-GO.

### Home card implementation candidate
- The five-row information hierarchy is implemented in the Home card.
- Latest action line uses canonical FollowUp.title plus note, falling back to result; the recorded timestamp uses FollowUp.dateTime; the next-action value uses the latest FollowUp.nextFollowUp date/time.
- Task due date remains immediately below the title. All-day due dates display a date only.
- Missing rows are omitted. The Home card no longer displays project/category/tag, reminders, checklist, or priority text.
- Existing task completion, swipe, selection, restore and due-date interactions are retained.
- No Task model, storage schema, repository or parallel action/follow-up store was introduced.
- Widget tests cover row order, one-line content, hidden metadata, missing data, follow-up without due date, storage preservation, and the dedicated Task Details checklist/tag/reminder view.

### Explicitly unresolved design gate
The current Task model has TaskPriority.none/low/medium/high, which is a linear priority scale. It does not provide separate urgency and importance dimensions or a confirmed mapping to the four Eisenhower quadrants. No approved quadrant-to-color mapping was found in the repository. Do not infer a mapping or change the model without an explicit owner decision. The card surface remains neutral until this is resolved; A-23 is PARTIAL / NOT ACCEPTED.

The next-action row currently presents the scheduled next-action date/time from the latest FollowUp.nextFollowUp. No separate free-text next-action description field exists in the current Task/FollowUp model; no new field has been invented.

### CI and test harness hardening
- Parent SHA 35ca contains the correction to the stale concurrency test; cancel-in-progress remains false.
- The recurrence widget test now installs the canonical storage runner and deterministic device-calendar mock, and taps the hit-testable calendar-period control rather than calling ensureVisible on the non-scrollable header. The strict next-week occurrence assertion remains.
- The shard JSONL parser is centralized, strips terminal ANSI control sequences before parsing, and preserves raw malformed-record context in a diagnostic artifact while remaining strict. Unit tests cover ANSI-colored valid records and malformed-record failure.
- The dedicated 202-R trace artifact for parent run 49352047320 passed. The test-3 shard extraction error is a separate shard-level evidence issue; do not treat the dedicated trace pass as proof that shard-3 extraction passed.
- The FormatException observed in the shard-4 log occurred in a passing negative-path TaskReminder action test; it is not currently established as the cause of the timeout.
- On parent SHA 35ca, Governance, Follow-up Persistence and Calendar Provider passed; Build, Device Smoke and COMMAND 20-E were queued at the last status check. These exact-SHA runs were not cancelled. New candidate runs must also be preserved.

### Remaining gates
1. Product Owner decision for the four Eisenhower quadrants and their exact stored-value/color mapping.
2. Exact-SHA Flutter Analyze, all test shards, strict trace evidence, persistence, Device Smoke and complete COMMAND 20-E.
3. Physical-device verification of all six DEC-019 scenarios and responsive sizes.
4. Proof that Project, Meeting, Tag, Reminder, Checklist, Priority and complete action history remain available in Task Details/history.
5. Keep PR #3495 Draft and release blocked until every acceptance gate passes.

**Checkpoint rule:** This entry is included in the current candidate commit. Verify the actual GitHub branch HEAD and exact-SHA workflow results before promotion.


---

## LIVE EXECUTION CHECKPOINT — 2026-12-15 — DEC-019 UI refinement and detail-data regression

**Canonical route:** PR #3495, branch `recovery-02/main-based-integration`.  
**Parent source SHA inspected:** `266236d4ee128dd2b9202bfa6d6266966dc96e24`.  
**Main:** unchanged at the previously observed `45e4202b03a434459e4c021a04efa7e8396359db`.  
**PR #3495:** OPEN / DRAFT / UNMERGED.

### Product decisions carried forward
- DEC-019 remains the canonical Home card information hierarchy.
- Owner approved a more compact card, removal of the divider and excess gap between due-date and latest-follow-up rows, and the soft semantic four-color palette.
- All previously approved Arvin UI/UX rules remain in force. New card refinements do not supersede typography, RTL, spacing, interaction, accessibility or other approved design rules.
- Palette approval does not authorize inferring Eisenhower quadrant from the current linear TaskPriority enum. The data mapping / importance-urgency decision remains unresolved; do not implement quadrant colors by guessing.

### Exact-SHA CI evidence on parent 266236d
- Device Smoke runs `49410176872` and `49410165798`: SUCCESS.
- Follow-up File Persistence `49410176803`: SUCCESS.
- Governance Validation `49410176825`: SUCCESS.
- All-test-files diagnostic `49410165774`: SUCCESS.
- Build run `49410165791`: FAILURE. Analyze and APK jobs passed; test shard 5 failed because the DEC-019 regression expected `task-detail-reminders` in Task Details but found no widget. Trace JSONL evidence job also failed. Test shard 4 was still IN_PROGRESS in the other Build attempt at the last inspection.
- Build run `49410176832`: IN_PROGRESS at last inspection; Analyze passed, test shard 5 reproduced the reminder-section regression, trace JSONL job failed; another test shard remained in progress.
- Calendar Provider `49410176799`: FAILURE during external Maven Central dependency resolution (HTTP 429); not evidence of a product calendar defect.
- COMMAND 20-E runs `49410176957` and `49410165829`: CANCELLED by the workflow/provider state; no manual cancellation by this agent and no overall PASS claim.
- Zero Dollar Environment Smoke `49410166058`: CANCELLED; not a product failure or pass.

### Root-cause investigation and current candidate change
The failing assertion is in `test/widgets/home_page_test.dart`, DEC-019 detail-data preservation scenario. It proves TaskStore can reload the canonical TaskReminder record, while the Task Details widget is conditionally absent when opened from the Home card. The inspected route passed the in-memory Home Task object directly to TaskDetailPage.

A candidate fix re-reads the canonical Task from TaskStore immediately before opening Task Details, so the detail screen receives the latest complete Task record rather than relying on a Home-card projection object. This is a source-level hypothesis-backed fix, not yet validated. The existing regression assertion is intentionally retained; no test was weakened and no reminder data was removed.

The same candidate reduces Home card vertical padding, removes the excess gap between due date and latest follow-up, and tightens subsequent row spacing. It does not add a divider. No model/schema/store was added.

### Required next steps
1. Verify the candidate patch on the new exact branch SHA; inspect the regression test result and full Task Details reminder display.
2. Inspect every failing test shard and the trace JSONL extraction failure independently; do not bypass malformed records or weaken assertions.
3. Let protected in-progress workflows finish; do not cancel any run manually.
4. Retry Calendar Provider only after checking dependency availability; do not modify product code for an external 429.
5. Run exact-SHA Analyze, all test shards, APK builds, trace validation, Device Smoke, Follow-up Persistence, Governance and complete COMMAND 20-E; do not infer an overall pass from selected green jobs.
6. Perform physical-device visual acceptance for compact cards and all six DEC-019 scenarios, including responsive sizes.
7. Keep PR #3495 Draft and release NO-GO until all technical and product acceptance gates pass.

**Checkpoint status:** implementation candidate pending exact-SHA validation. No merge, release, signing or distribution performed.


## Live continuation checkpoint — 2026-12-15 — Home Details / Calendar interaction regression

### Canonical refs
- Branch: recovery-02/main-based-integration
- Code SHA before this checkpoint documentation commit: 9635f451bf45bef4a22b0058f818a51e31baf839
- Main SHA: 45e4202b03a434459e4c021a04efa7e8396359db
- PR #3495: OPEN / DRAFT / UNMERGED; Main unchanged.

### Candidate changes
- Commit e422cef changed _openTaskDetail to re-read the canonical Task from TaskStore before opening Task Details, and compacted Home-card vertical spacing. This remains a candidate fix; reminder visibility has not yet been proven on a passing exact-SHA regression.
- Commits 524ac79, 82c6d14, 6672906, b24c09d, 025324e, and 9635f45 refine only test setup/interaction. No additional production code or storage schema changed after e422cef.

### Evidence-backed root-cause findings
1. **Home → Task Details test:** On 524ac79, the revised test attempted to scroll Task Details before proving that the route had opened; the failure was Bad state: No element because no detail Scrollable existed. On 82c6d14, the title was made visible and the test waited for the summary key, but the detail route still did not appear. The current test on 9635f45 isolates the HomePage from ArvinApp startup hooks, taps the complete task-card surface, verifies the InkWell callback, and scopes the scrollable to the Task Details page. This is pending exact-SHA validation, not a proven product fix.
2. **Calendar period interaction test:** On 524ac79, the keyed control had a 48×48 layout, visible bounds and no offstage ancestor, but the hitTestable() finder returned no match. The current test directly taps the keyed IconButton and verifies the next-week occurrence appears. Pending exact-SHA validation.
3. **Trace JSONL:** The failed Trace evidence jobs on 524ac79 and 82c6d14 were downstream of failed widget tests. The parser unit tests passed; no independent JSONL parser defect has been established.
4. **COMMAND 20-E environment:** On b24c09d, the artifact recorded PROJECT_STORE_FILE_PERSISTENCE=PASS, CALENDAR_LINK_PROCESS_RESTART=FAILURE, and CLEANUP=NOT TESTED. The restart failure coincided with Android SDK/NDK/emulator/adb installation and startup failures. Do not classify this as a product calendar defect without a clean environment rerun.
5. **Other previous-SHA gates:** Calendar Provider passed on 524ac79 and 82c6d14; Follow-up File Persistence and Governance passed on those SHAs. The all-test-files diagnostic passed on 524ac79. Build on 524ac79 had successful Analyze, APK Debug/Release, Async Runner and test shards 0–3, but test shard 5 failed and test shard 4 remained in progress at last inspection; Trace failed. These results do not transfer to 9635f45.

### Exact current-SHA runs
- Push Build 49473574392: QUEUED.
- PR Build 49473581359: QUEUED.
- Governance Push 49473574353: QUEUED; Governance PR 49473581373: SUCCESS.
- Follow-up Persistence Push 49473574397 / PR 49473581375: QUEUED.
- COMMAND 20-E Push 49473574305 / PR 49473581365: QUEUED.
- Device Smoke Push 49473574427 / PR 49473581334: QUEUED.
- Calendar Provider PR 49473581450: QUEUED.
- Zero Dollar Push 49473574344: PENDING.
- All-test-files diagnostic 49473574332: PENDING.

### Required next actions
1. Preserve all active and queued workflows; do not manually cancel.
2. Complete the current exact-SHA Build on 9635f45; inspect all six shards, Trace, Async and both APKs.
3. Confirm the DEC-019 test actually opens Task Details and shows the saved checklist, tags/category and reminder card after scrolling. Do not weaken assertions.
4. Confirm calendar period navigation changes the visible week and the recurrence occurrence remains correctly projected.
5. Complete Device Smoke, Follow-up Persistence, Governance, Calendar Provider, Zero Dollar and full COMMAND 20-E including cleanup on the same final SHA.
6. Only then perform the remaining physical-device and product acceptance. Keep PR #3495 Draft and Release NO-GO until all gates pass.

**Checkpoint status:** source candidate under validation; no merge, release, signing, distribution or production-data operation.


---

## معماری موضوع، پروژه و خط زمانی — Checkpoint 2026-12-15

**تصمیم مرجع:** DEC-021 در Decision Log.  
**مبنای بررسی:** PR #3495، شاخه `recovery-02/main-based-integration`؛ Main برابر `45e4202b03a434459e4c021a04efa7e8396359db` و بدون تغییر. PR همچنان OPEN / DRAFT / UNMERGED؛ انتشار NO-GO.

### نتیجه چکش‌کاری
- Project موجود، ظرف canonical مدیریت موضوعات در محدوده فعلی آروین است؛ موجودیت Subject موازی ساخته نمی‌شود.
- استقلال Project از وجود Task حفظ می‌شود.
- Center↔Project همچنان M2M است؛ Center والد اجباری Project نیست.
- یادداشت‌ها از Notebook canonical موجود استفاده می‌کنند.
- Follow-up همچنان متعلق به Task است؛ Follow-up engine جدید برای Project ساخته نمی‌شود.
- Timelineهای Project/Center/Arvin باید projection خواندنی از منابع canonical باشند.
- Report Center ابزار تحلیل/فیلتر/خروجی باقی می‌ماند؛ منبع تاریخچه نیست.

### ریسک‌های معماری که پیش از کدنویسی باید حل شوند
1. انتساب تاریخی: جابه‌جایی Task بین Projectها نباید Follow-upهای قدیمی را از Project قبلی به Project جدید منتقل کند.
2. رویداد مستقل Project: قرارداد ذخیره‌سازی هنوز تأیید نشده؛ ابتدا وجود یا عدم وجود مکانیزم canonical فعلی بررسی شود. در صورت نبود، طراحی append-only SQLite با ID پایدار، زمان، و سیاست ویرایش/حذف، Backup/Restore و Rollback برای تأیید مالک ارائه شود.
3. تفکیک زمان: رویداد انجام‌شده با Due Date، Reminder و Next Action آینده یکسان نمایش داده نشود.
4. مرکزهای چندگانه: رویداد واحد در timeline چند مرکز می‌تواند دیده شود، اما با همان identity و بدون رکورد تکراری.
5. گزارشات: اشتراک query/projection مجاز است؛ وابسته‌کردن Timeline به خروجی Report Center مجاز نیست.

### وضعیت اجرا
- این Checkpoint صرفاً تصمیم و الزامات معماری را ثبت می‌کند.
- هیچ کد، Schema، Migration، UI یا تست محصولی در این به‌روزرسانی تغییر نکرده است.
- تست‌ها در این مرحله اجرا نشده‌اند؛ هیچ قابلیت Timeline یا Project-as-subject به‌عنوان Implemented/Verified/Accepted اعلام نمی‌شود.
- گیت‌های قبلی Build/Device/COMMAND 20-E همچنان مستقل و لازم‌اند؛ این تصمیمات آن‌ها را سبز یا Release را مجاز نمی‌کنند.

### مسیر بعدی
1. ممیزی دقیق source برای Task→Project reassignment، Follow-up identity/history و Notebook membership.
2. ممیزی Backup/Restore و حذف/بایگانی Project.
3. یافتن هرگونه event/activity model موجود؛ عدم وجود آن باید با جست‌وجوی کامل کد و Schema اثبات شود.
4. ارائه طراحی canonical Project Event و Timeline projection، با تست‌های attribution/deduplication.
5. ثبت تأیید جداگانه برای قرارداد رویداد مستقل Project؛ سپس طراحی Migration/Rollback و پیاده‌سازی روی همان PR واحد.


---

## LIVE EXECUTION CHECKPOINT — 2026-12-15 — DEC-019 Task Details lazy-list assertion correction

**Canonical route:** PR #3495, branch `recovery-02/main-based-integration`.  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` (unchanged).  
**PR:** OPEN / DRAFT / UNMERGED.  
**Code correction commit:** `79ede34579d98d3a77736d617add71749847482e`.

### Verified root cause

- On parent SHA `6b10c54a5c71e1d5f346f39f2d65e12d92d38e61`, Build run `49620512499` failed Shard 5 at `test/widgets/home_page_test.dart:872`.
- Exact failure: expected text containing `برچسب خصوصی`, but found no widgets. The same test also checked category and priority after scrolling to the checklist.
- The canonical Task was independently reloaded from TaskStore and the test had already verified that its category, tag, checklist, reminder and priority data were persisted.
- Source inspection confirmed TaskDetailPage renders tags/category/priority inside the summary card, while the checklist is a later section in a lazy scrollable detail list. The test scrolled to the checklist before asserting summary-card content. The summary subtree may legitimately be evicted from the widget tree after scrolling.
- This is a **test sequencing defect**, not evidence that Task tags were lost or should be displayed on the Home card. DEC-019's rule hiding tags from Home remains intact.

### Minimal correction

Commit `79ede34579d98d3a77736d617add71749847482e` changes only `test/widgets/home_page_test.dart`:
- Assert tag, category and priority while the Task Details summary card is visible.
- Then scroll to and assert the checklist card.
- Keep all data-preservation assertions strict; no product behavior, schema, persistence code or test expectations were weakened.

### Exact-SHA validation runs

For code-fix SHA `79ede34579d98d3a77736d617add71749847482e`:
- Push Build `49623899609`: QUEUED at last observation.
- PR Build `49623913962`: IN_PROGRESS at last observation.
- Push COMMAND 20-E `49623899836`: storage-persistence IN_PROGRESS.
- PR COMMAND 20-E `49623914013`: storage-persistence IN_PROGRESS.
- Push Device Smoke `49623899703`: scenario jobs QUEUED.
- Push Governance `49623899721`: IN_PROGRESS.
- Push Follow-up Persistence `49623899605`: IN_PROGRESS.
- Push Zero Dollar `49623899814`: PENDING.
- Push all-test-files diagnostic `49623899817`: IN_PROGRESS.
- PR Calendar Provider `49623914236`: QUEUED.
No result is promoted to PASS while queued or running.

### Prior-SHA workflow continuity — DO NOT CANCEL

Runs on parent SHA `6b10c54a5c71e1d5f346f39f2d65e12d92d38e61` were still active at the last inspection and must be allowed to finish:
- Build `49620512499`: Shard 4 IN_PROGRESS; Shard 5 FAILED; Analyze, APKs, Async Runner and shards 0–3 passed. Trace JSONL evidence job failed because the Home test aggregate exit code was 1; the dedicated 202-R JSONL itself was extracted and validated successfully.
- Device Smoke `49620512299`: Home, SQL persistence, SQL migration and Quick Capture passed; People and Backup/Restore were IN_PROGRESS; Reminder Window and Calendar were QUEUED.
- COMMAND 20-E `49620512867`: storage-persistence passed; complete-evidence IN_PROGRESS.
- Zero Dollar Smoke `49620512882`: IN_PROGRESS.
These runs were not manually cancelled. Preserve their eventual results and artifacts as parent-SHA evidence only.

### Remaining defects and acceptance gates

1. Allow Shard 4 and all parent-SHA workflows to finish; inspect their final logs and retain the evidence.
2. Validate the lazy-list assertion correction on the new exact SHA; inspect all six shards and both APKs.
3. Re-evaluate Trace JSONL and COMMAND 20-E on one exact candidate; require complete overall PASS.
4. Finish all Device Smoke scenarios and Backup/Restore, migration, Calendar, Reminder and People checks.
5. Keep DEC-019 A-23 PARTIAL until all required scenarios, responsive behavior and physical-device visual acceptance pass.
6. DEC-021 Project/subject/timeline acceptance additions A-31 through A-37 remain unimplemented or blocked as stated in the Acceptance Matrix; do not silently expand the current defect fix into that separate scope.
7. Do not merge or release until the unified acceptance matrix, data safety, signing/provenance and final owner approval gates are satisfied. Owner authorization exists; it does not waive technical gates.

**Promotion:** BLOCKED / NO-GO.  
**Continuity rule:** all existing runs remain untouched. Every new documentation commit requires exact-SHA validation; prior SHA results do not transfer.


---

## LIVE EXECUTION CHECKPOINT — 2026-12-15 — Gradle HTTP 429 remediation and per-SHA test continuity

**Canonical route:** PR #3495, branch `recovery-02/main-based-integration`, base `main`.  
**Code remediation SHA:** `d7fc7b131b1a7650b8106aef04a825e4b6447582`.  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` (unchanged).  
**PR:** OPEN / DRAFT / UNMERGED.  
**Promotion:** BLOCKED / NO-GO; exact-SHA validation and product acceptance remain outstanding.

### Root cause established from exact-SHA artifact

- COMMAND 20-E run [49624048376](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49624048376) checked out exact SHA `51c2cd089dad10de939b0c6b93a5f4595d6c840c`.
- Analyze and file-backed ProjectStore persistence both passed.
- KVM, emulator boot and API 35 device verification passed.
- The Calendar process-restart phase failed before installing or launching the fixture APK. The fixture build log proves Gradle could not resolve Kotlin plugin dependencies because Maven Central returned HTTP 429 Too Many Requests for the Kotlin Gradle plugin BOM. Flutter's own retry also received HTTP 429.
- Therefore this run does **not** establish a Calendar/SharedPreferences product defect. The Calendar process-restart test remains NOT ACCEPTED because its APK was not built and the restart scenario never ran.
- Phase artifact: [16921105369](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49624048376). The evidence file records `PROJECT_STORE_FILE_PERSISTENCE=PASS`, `CALENDAR_LINK_PROCESS_RESTART=FAILURE`, `CLEANUP=NOT TESTED`.

### Corrective change on the canonical branch

Commit `d7fc7b131b1a7650b8106aef04a825e4b6447582`:
1. Adds `.github/scripts/flutter-gradle-build-retry.sh`, retrying only explicit transient repository/network failures (HTTP 429/5xx, connection reset and timeout) with bounded attempts and backoff.
2. Permanent compiler/source failures are returned immediately; retry exhaustion remains a failure.
3. Adds `.github/scripts/test-flutter-gradle-build-retry.sh` covering transient-then-success, permanent compile failure without retry, and transient retry exhaustion.
4. Applies the helper to the normal Debug/Release APK Build, COMMAND 20-E fixture APK build, and final-head manual APK validation.
5. Does not change application code, dependencies, lockfiles, tests' assertions, database schema or user data.

### Test continuity and concurrency audit

- The Build workflow already keys concurrency by exact SHA and has `cancel-in-progress: false`; Device Smoke and Follow-up persistence also use exact-SHA groups.
- A queued all-test-files diagnostic run [49624029979](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49624029979) ended as `cancelled` before any job was created. No job ran and no test result was produced. It was not manually cancelled by this execution. The workflow used a branch-wide static concurrency group; a newer pending run can replace an older pending run even when `cancel-in-progress: false`.
- To prevent this queue-slot replacement on later commits, the governance, historical migration, shard-isolation and zero-dollar smoke workflows now include the exact target SHA in their concurrency group. This preserves independent queued runs for distinct revisions while retaining no-cancel behavior for active runs.
- Existing runs were not manually cancelled, stopped, skipped or weakened. Runs on parent SHA remain evidence for that SHA only.

### Exact-SHA validation state at checkpoint

For remediation SHA `d7fc7b131b1a7650b8106aef04a825e4b6447582`, new Push and PR runs were created:
- PR Build: [49626769911](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49626769911) — QUEUED at last observation.
- PR COMMAND 20-E: [49626769936](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49626769936) — QUEUED.
- PR Device Smoke: [49626769951](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49626769951) — QUEUED.
- PR Governance: [49626770104](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49626770104) — QUEUED.
- Push Build: [49626755329](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49626755329) — QUEUED.
- Push COMMAND 20-E: [49626755436](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49626755436) — QUEUED.
- Push Device Smoke: [49626755272](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49626755272) — QUEUED.
- Push Zero Dollar Smoke: [49626755238](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49626755238) — PENDING.
- Push COMMAND 50-R: [49626755255](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49626755255) — IN_PROGRESS.
- Push COMMAND 49-R: [49626755674](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49626755674) — QUEUED.

These are not PASS results. The new retry contract test must pass in the Build Analyze lane, and COMMAND 20-E must complete the real emulator process-stop/fresh-process-read flow before Calendar persistence is accepted.

### Remaining product and release gates

1. Confirm the retry contract test passes and observe the exact-SHA APK builds.
2. Re-run/complete COMMAND 20-E on the candidate SHA; require all evidence and `COMMAND_20E_OVERALL=PASS`.
3. Inspect all six Build shards, Analyze, Trace JSONL, Debug/Release unsigned APKs and all Device Smoke scenarios on one exact SHA.
4. Complete SQLite sequential migration, M2M parity, independent A→B Backup/Restore, repeat restore, rollback, encryption and file/provider tests.
5. Complete DEC-019 Home card acceptance and physical-device responsive/RTL checks.
6. Continue DEC-021 with the approved Project-as-subject direction: Project remains the canonical container, independent of Tasks; no parallel Subject entity, Project Follow-up engine or duplicate timeline records. Historical attribution, event identity and independent Project event persistence remain subject to the recorded design/approval gates.
7. Do not merge or release until the unified acceptance matrix, data safety, signing/provenance and final owner approval gates are satisfied.

**Continuity rule:** allow all existing runs to finish; do not cancel, re-run over, or replace active/queued tests merely to accelerate the work. Any rerun must preserve original run/artifacts and be limited to a diagnosed failed job.


---

## LIVE EXECUTION CHECKPOINT — 2026-12-15 — queued Zero Dollar SHA ancestry guard

**Candidate before this correction:** `35bed32d8783c6668461a06d466ecf9c379bfc77`.

### Additional CI defect diagnosed

Zero Dollar run [49626755238](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49626755238), targeting `d7fc7b131b1a7650b8106aef04a825e4b6447582`, failed in the immutable-ref preflight before runner/SDK/emulator setup or product integration tests. Its log shows the guard required the current PR head SHA to equal the historical run's target SHA. The branch had advanced, so a valid queued historical run failed before tests. This is a CI orchestration defect, not an app/test failure.

### Correction

The Zero Dollar workflow now:
- Validates both target and current PR head as full SHA values.
- Uses GitHub's compare endpoint to require the exact run target SHA to be an ancestor of the current canonical PR head (`ahead` or `identical`, with merge base equal to target SHA).
- Continues to verify PR #3495, open canonical branch, main base SHA, required label, and exact checkout of `github.sha`.
- Does not silently retarget an old run to the latest code; the checkout remains the original run SHA.

This allows queued historical runs to complete against their own immutable source while rejecting unrelated/diverged commits.

### Results observed on prior candidate SHA 35bed32

- Governance Validation: PASS (push and PR).
- Calendar Provider Acceptance: PASS.
- Follow-up File Persistence: PASS (push and PR).
- COMMAND 48-R historical V7→V19 compatibility: PASS.
- COMMAND 49-R retry/rollback/recovery: PASS.
- COMMAND 50-R occurrence migration forensics: PASS.
- All-test-files diagnostic: PASS.
- COMMAND 20-E push [49627140264] and PR [49627157532]: storage-persistence PASS; complete-evidence still running at last observation.
- Zero Dollar [49627140376]: IN_PROGRESS at last observation.
- Build push [49627140271] and PR [49627157588]: queued.
- Device Smoke push [49627140419] and PR [49627157624]: queued.

These statuses belong to SHA `35bed32`; they do not prove the next correction SHA.

### Separate known failure

Build run [49623899609] on older SHA `79ede34579d98d3a77736d617add71749847482e` failed in shard 4 because the Flutter test step hit its 30-minute timeout. Its trace artifact was marked MISSING. This is a timeout, not a proven assertion/product failure. The later all-test-files diagnostic on `35bed32` completed successfully; compare the exact shard logs before changing timeout policy or test code.

### Continuity

All currently running/queued workflows are to remain untouched. No cancellation, test skipping, assertion weakening, or rerun-over is authorized. New SHA workflows must be allowed to execute independently.


---

## LIVE CONTINUATION CHECKPOINT — 2026-12-16 — exact candidate c6c878a

**Canonical route:** PR #3495, branch `recovery-02/main-based-integration`, base `main`.  
**Code SHA under validation:** `c6c878a882a7893e6237c7d12aa0ad42df40a40a`.  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` (unchanged).  
**PR:** OPEN / DRAFT / UNMERGED.  
**Promotion:** BLOCKED / NO-GO.  
**Checkpoint update commit:** this documentation update; it does not change application code or acceptance results.

### Exact-SHA evidence observed before targeted retries

- Build PR run [49633093204](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49633093204), attempt 1: Analyze, shards 0, 1, 2, 3 and 5, Trace JSONL, Debug APK and unsigned Release APK succeeded. Shard 4 timed out after its 30-minute Test-step limit. No assertion failure was reported before timeout.
- All-test-files diagnostic [49633079380](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49633079380): **289/289 files PASS**, zero failures, zero timeouts, zero infrastructure errors. Each file was invoked in a separate Flutter test process. This does not replace the required sharded Build gate.
- Device Smoke PR run [49633093154](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49633093154): all eight scenarios PASS on this exact SHA (Home, Quick Capture, People, SQL Persistence, Reminder Window, Backup/Restore, Calendar and SQL Migration).
- Device Smoke Push run [49633079374](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49633079374), attempt 1: seven scenario jobs passed; Reminder Window failed during Android Emulator SDK setup with `Premature EOF`; SQL Persistence was cancelled by the runner/workflow state. This is not a product assertion failure.
- Zero Dollar run [49633079397](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49633079397), attempt 1: environment diagnostic failed while Gradle attempted to resolve Kotlin Gradle plugin BOM from Maven Central (HTTP 429); Emulator setup also reported `Premature EOF`. The real Android environment validation did not complete.
- Governance [49633093185](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49633093185), Follow-up Persistence [49633093395](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49633093395), and Calendar Provider [49633093284](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49633093284): PASS.
- COMMAND 20-E attempt 1: storage-persistence PASS, but complete-evidence was cancelled before final collection/upload/enforcement. Overall acceptance is NOT established.

### Root-cause assessment

1. **Shard 4 — unresolved aggregation/concurrency interaction.** The exact SHA passes every one of the 289 test files when run separately, while the combined shard hangs until the 30-minute timeout. The last visible test completions are in Home/Task Dialog/Work Agenda coverage; the log does not prove which pending test or shared resource is responsible. This strongly narrows the search to multi-file execution, test-runner lifecycle, or shared-resource contention, but is not yet a proven root cause. Do not weaken assertions or merely increase the timeout.
2. **Android environment — infrastructure failure.** Emulator SDK installation ended with `Premature EOF`; Gradle dependency resolution received HTTP 429. Do not misclassify either as a product defect or accept the affected scenarios.
3. **COMMAND 20-E — incomplete evidence.** The persistence phase passed, but the complete-evidence phase did not finish. Do not convert cancellation or missing artifacts into PASS.

### Targeted retries requested — preserve all

The following retries were started against the same immutable code SHA; they must be allowed to finish:
- Build [49633093204](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49633093204), attempt 2 — IN_PROGRESS at checkpoint time.
- COMMAND 20-E [49633093288](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49633093288), attempt 2 — IN_PROGRESS at checkpoint time.
- Zero Dollar [49633079397](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49633079397), attempt 2 — IN_PROGRESS at checkpoint time.
- Device Smoke [49633079374](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49633079374), attempt 2 — IN_PROGRESS at checkpoint time.

No active run was manually cancelled. Build, Device Smoke and Zero Dollar use `cancel-in-progress: false`; keep every active attempt and artifact intact.

### Immediate continuation order

1. Poll the four targeted retries to completion and record exact job-level outcomes; do not start duplicate full workflows while these attempts are active.
2. If Shard 4 times out again, use the completed 289-file isolation evidence and the full shard log to isolate multi-file/concurrency interference. Test a targeted serial execution strategy for Shard 4 only, without reducing coverage or changing product assertions; require fresh exact-SHA validation.
3. Resolve the Android environment setup deterministically. Retry only diagnosed transient SDK/network download failures with bounded attempts; never turn setup failure into a smoke-test PASS.
4. Complete COMMAND 20-E evidence collection, upload and all enforcement gates on one exact candidate SHA.
5. Continue migration v7→v9, M2M parity, independent SQLite A→B Backup/Restore, repeat restore, rollback, encryption, Person exclusions, and final data-integrity acceptance.
6. Continue DEC-021 within its approved scope: Project remains the canonical subject container independent of Tasks; do not add a parallel Subject entity or a duplicate Project Follow-up engine. Independent Project-event persistence still requires its own approved contract before implementation.
7. Preserve the compact Home-card spacing decision; the mandatory one-pixel spacing rule is removed. Maintain all other approved UI/UX decisions.
8. Update this register again after the retries finish. A later source fix must be validated on its own exact SHA; no prior-SHA PASS may be transferred.

**Release:** NO-GO. **Merge:** not performed. **Main:** untouched. No production data operation, signing, distribution or release was performed.


---

## LIVE CONTINUATION CHECKPOINT — 2026-12-16 — Shard 4 serialized-suite mitigation

**Canonical route:** PR #3495, branch `recovery-02/main-based-integration`, base `main`.  
**Previous validated code SHA:** `c6c878a882a7893e6237c7d12aa0ad42df40a40a`.  
**PR HEAD before this CI-only correction:** `0c25a13d7654cd43d64e7526ec5a871825a60739`.  
**PR state at inspection:** OPEN / DRAFT / UNMERGED; mergeability metadata was true, but acceptance gates remain incomplete.  
**Promotion:** BLOCKED / NO-GO.

### New evidence from completed attempts

- Build run [49633093204](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49633093204): Shard 4 failed because the Test step hit its 30-minute timeout. Its last completed tests include Home, Task Dialog and Work Agenda PDF coverage; no assertion failure is shown before timeout.
- Build run [49684913922](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49684913922): the same Shard 4 timeout reproduced on the documentation-only HEAD. Other five shards, Analyze, Debug APK, unsigned Release APK, async-runner regression and trace JSONL evidence passed.
- The separate 289-file diagnostic on the same product code SHA previously passed all files when each file was invoked in a separate Flutter test process.
- Snooze's isolated widget test passed in both Shard 4 diagnostic steps. Therefore Snooze is not established as the cause.
- In both failing shard logs, Home initialization and storage traces completed successfully; TaskStorageLock traces do not prove a deadlock. No product-code root cause is established.
- The repeated contrast between successful per-file processes and the failing combined shard points to test-suite lifecycle/resource interference inside a shared Flutter test process. This is a narrowed diagnosis, not proof of a specific leaking test or lock.

### CI correction applied

- `.github/workflows/build.yml` now passes Flutter's `--concurrency=1` only to Shard 4.
- The six-shard assignment, complete discovered test-file set, assertions, per-test timeout, and all other shard configurations remain unchanged.
- This serializes test-suite execution within Shard 4 without dropping tests or changing product behavior.
- No application source, database schema, dependencies, lockfiles, or user data were changed.

### Exact-SHA validation required

The correction is a mitigation for the proven execution-mode difference; it is not yet a PASS. Wait for the new Build workflow on the resulting exact SHA. Require Shard 4 to finish successfully and all other gates to remain green on that same SHA. If Shard 4 still times out, inspect per-suite progress and move to deterministic per-file subprocess execution while preserving the exact six-way partition and full test coverage.

### Other observed outcomes

- Device Smoke PR run [49684913924]: all eight scenarios passed, including SQL Persistence, SQL Migration and Backup/Restore, on the exact code-equivalent SHA.
- Device Smoke Push run [49633079374]: SQL Persistence was cancelled in that historical attempt; do not treat it as PASS. The separate PR run above is the successful exact-candidate evidence.
- COMMAND 20-E complete-evidence and Zero Dollar environment diagnostic jobs in the earlier runs ended cancelled before final evidence. Their overall gates remain NOT ACCEPTED.
- Build and Device Smoke results belong to the SHA shown by their workflow run; documentation-only SHA equivalence does not waive exact-SHA final validation.

### Continuity and release rules

No currently active test job was stopped by this continuation; the listed runs were already completed when inspected. Do not cancel, replace, or overlap active/queued tests. Preserve every original run and artifact. Retry only diagnosed failed jobs when no equivalent run is already active.

**Merge:** not performed. **Release:** NO-GO. **Main:** untouched. Do not promote until all required gates, evidence completeness, signing/provenance and final owner acceptance are proven on one exact candidate SHA.


---

## LIVE CONTINUATION CHECKPOINT — 2026-12-16 — exact SHA ce86d252

**Canonical route:** PR #3495, branch `recovery-02/main-based-integration`, base `main`.  
**Inspected branch HEAD before this checkpoint:** `ce86d252c4f9daf753d7ee5c0b3d015fd5cafd87`.  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` — unchanged.  
**PR #3495:** OPEN / DRAFT / UNMERGED.  
**Promotion:** BLOCKED / NO-GO.

### Exact-SHA evidence observed

- PR Build run [49691608331](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49691608331), attempt 1: Analyze, five test shards, async-runner regression, Debug APK, unsigned Release APK, canonical-path guard and trace-evidence job succeeded. Only `quality (test-4)` failed after its Test step reached the 30-minute timeout. Its JSONL trace artifact is missing; do not mark the shard accepted.
- The Shard 4 diagnostic-only Snooze test passed. The separate `task_reminder_window_test.dart` suite was skipped after the preceding Test step failed; it is not counted as a passing Build step in this attempt.
- Independent all-test-files diagnostic [49691603900](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49691603900) completed **289/289 PASS, 0 FAIL, 0 TIMEOUT, 0 infrastructure errors**, invoking every file in its own Flutter process. This includes the Task Reminder Window test file.
- Device Smoke [49691608328](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/49691608328), Calendar Provider Acceptance [49691608301], Follow-up File Persistence [49691608382] and Governance Validation [49691608292] succeeded on the same exact SHA.
- COMMAND 20-E run [49691608369], attempt 1: `storage-persistence` passed; `complete-evidence` was cancelled before final evidence upload and acceptance. Overall COMMAND 20-E remains NOT ACCEPTED. The cancellation cause is not inferred from the available evidence.
- Targeted retry attempt 2 was started for only the failed Build job and the cancelled COMMAND 20-E `complete-evidence` job. At checkpoint time, Build job `153168457203` and COMMAND 20-E job `153168460599` were **IN_PROGRESS**. The successful Build jobs and successful storage-persistence job were not rerun. These active attempts must be preserved and allowed to finish.

### Root-cause assessment

- No individual test file failed in the 289-file isolated diagnostic. Snooze also passed independently.
- The failing Build lane invokes the entire assigned suite set through one Flutter test process; the independent diagnostic invokes each file in a separate process.
- The evidence narrows the failure to shared-process test-suite lifecycle/resource interference or another interaction in the combined runner. It does **not** identify a particular leaking test, prove a product-code deadlock, or justify weakening any assertion.
- The previous `--concurrency=1` mitigation serialized suites inside one process but did not eliminate the timeout. It is therefore insufficient.

### CI harness correction committed after this checkpoint

- Shard 4 now invokes each discovered general test file in a separate Flutter process, while retaining Flutter's native `--total-shards 6 --shard-index 4` selection for every invocation.
- All test files remain in the same sorted discovery list; Task Reminder Window remains covered by its existing separate full-file step. No test, assertion, fixture, timeout, or product behavior is removed or weakened.
- The existing retry wrapper, per-test five-minute timeout, JSONL extraction and artifact metadata remain in place. Shards 0–3 and 5 retain their previous execution path.
- The redundant one-test Snooze diagnostic step is removed because the full Task Reminder Window suite is already run separately and the 289-file diagnostic has established its independent result.
- This is a test-harness isolation correction, not a claimed product-code root fix. It must pass on its own resulting exact SHA before the Build gate is accepted.

### Required continuation

1. Preserve and observe Build attempt 2 and COMMAND 20-E attempt 2 on SHA `ce86d252...`; do not cancel or replace them.
2. Validate the new per-file Shard 4 implementation on the resulting new exact SHA. Confirm the six-way partition, complete test inventory, trace artifact and all test outcomes.
3. Recheck Device Smoke, Calendar, Governance, Follow-up Persistence, COMMAND 20-E, Zero Dollar, migration, backup/restore, signing/provenance and the unified acceptance matrix on one final candidate SHA.
4. Continue the P0/P1 defects listed above. Prior-SHA PASS results are diagnostic only and do not transfer to the new candidate.

**Merge:** not performed. **Release:** NO-GO. **Main:** untouched. No production data operation, signing, distribution or deployment was performed.



---

## LIVE CONTINUATION CHECKPOINT — 2026-12-16 — exact SHA 1ed1e984

**Canonical route:** PR #3495, branch `recovery-02/main-based-integration`, base `main`.  
**Exact candidate SHA inspected:** `1ed1e984f0846cb4e335afd76836d8845e71d0c7`.  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` — unchanged.  
**PR #3495:** OPEN / DRAFT / UNMERGED.  
**Promotion:** BLOCKED / NO-GO.

### Exact-SHA workflow outcomes

- PR Build [49722514519]: FAILURE. Analyze passed; Shards 0, 1, 2, 3 and 5 passed; Debug APK, async-runner regression, canonical-path guard and JSONL trace-validation job passed. Shard 4 failed after its Test step reached the existing 30-minute cap; trace artifact correctly reports MISSING. Release APK failed after three attempts because Maven Central returned HTTP 429 while resolving Kotlin Gradle plugin artifacts. This is confirmed repository-rate-limit/network evidence, not a source compilation error.
- Device Smoke PR [49722514577]: SUCCESS; all selected scenarios completed, including Home, Quick Capture, Calendar, People, SQL migration, Backup/Restore and Reminder Window.
- Calendar Provider Acceptance [49722514536]: SUCCESS.
- Follow-up File Persistence [49722514497]: SUCCESS.
- Governance Validation [49722514991]: SUCCESS.
- COMMAND 20-E [49722514569]: storage-persistence passed; complete-evidence collected its package, but `regression_summary.json` did not report `overall == PASS`; the gate correctly returned NO-GO. Artifact [16967066374] preserved. No evidence is promoted to PASS.
- Push all-test-files diagnostic [49722507621]: SUCCESS. It ran the discovered test files independently; this remains diagnostic evidence only and does not satisfy the six-shard Build gate.
- Push Zero Dollar environment diagnostic [49722507692]: CANCELLED by workflow/provider state; no cancellation was issued during this continuation. Environment gate remains unaccepted.
- All inspected runs for this candidate were completed at observation time. No active job was cancelled, replaced or interrupted by this continuation.

### Shard 4 forensic narrowing

- The per-file Shard 4 runner completed files 1–81 of 288, then started `test/home/home_filter_contract_test.dart` (file 82). No Flutter test loading line or test-case result followed before the 30-minute Test-step timeout.
- The same test file is included in the independent all-test-files diagnostic, which completed successfully on the same SHA. Therefore the current evidence does **not** prove a product-code defect or a failing assertion in Home filtering.
- The failure is narrowed to the Shard-4-specific invocation/execution of this file (including native `--total-shards 6 --shard-index 4` selection) or an interaction between that invocation and the runner. The exact cause remains unproven. Do not edit Home filtering product code or alter assertions based on this evidence alone.
- Next diagnostic must compare the exact command for this one file with and without native shard flags, preserving the same Flutter version, environment, timeout and trace collection. If the shard-filtered command is hanging before test discovery, correct the CI invocation/selection semantics while preserving the complete six-way test inventory and coverage. If an individual test is then identified, reproduce and fix its actual lifecycle issue.
- Files previously emitted exit code 79 with “No tests ran / No tests were found” when their native shard partition contained no selected tests. This is an observed behavior requiring careful review of the per-file sharding contract; do not count those as test failures or silently count them as passes without validating the complete six-shard union.

### Release build diagnosis

- Debug APK built and font packaging audit passed.
- Release APK failed during dependency resolution: Maven Central returned HTTP 429 for `org.jetbrains.kotlin:kotlin-gradle-plugins-bom:2.2.20` and related Kotlin artifacts. The configured transient retry exhausted three attempts.
- No source-level Release compilation failure is established. Preserve the lockfiles and dependency versions; do not upgrade dependencies or weaken the build. Retry the failed Release job only when no equivalent attempt is active, or correct a proven repository mirror/cache/rate-limit configuration without changing dependency identity.

### Required continuation

1. Preserve the exact-SHA artifacts and completed runs above.
2. Inspect the Shard 4 command construction and diagnose the no-tests/native-shard behavior before making a code or workflow change.
3. Run a focused exact-command reproduction for `home_filter_contract_test.dart`, then rerun the full Build on the resulting new exact SHA.
4. Resolve the Release dependency-fetch failure without changing dependency versions; prove Debug and Release APKs on the same final candidate SHA.
5. Inspect COMMAND 20-E artifact [16967066374] and identify every non-PASS/missing evidence input; do not relax the final gate.
6. Re-run required exact-SHA acceptance gates after any source/workflow change. Prior-SHA PASS results remain diagnostic only.
7. Continue P0/P1 acceptance, migration and data-safety review. No test may be removed, weakened or hidden; no timeout may be enlarged to mask a hang.

**Merge:** not performed. **Release:** NO-GO. **Main:** untouched. No production data operation, signing, distribution or deployment was performed.


---

## P1-08 — DEC-022: Task Timeline = Follow-up History (Issue #3877)

**Priority:** P1 / High — explicit Product Owner decision, 2026-12-16.  
**Canonical route:** PR #3495 / `recovery-02/main-based-integration`.  
**Status:** ROOT-CAUSE FIX COMMITTED ON CANONICAL BRANCH; EXACT-HEAD VALIDATION AND FULL ACCEPTANCE PENDING.

### Required product behavior
- A Task has one canonical FollowUp history. Task Timeline is exactly that history; the two labels are synonyms, not separate capabilities or data stores.
- Each recorded call/action/result is a FollowUp attached to the original Task. Adding it does not create a new Task.
- Latest Follow-up is a derived summary of the newest entry in the same history.
- Task Due Date, Task Reminder, Recurrence/Occurrence, FollowUp.nextFollowUp and FollowUp.reminderDate are scheduling/future values, not completed historical actions.
- All Task history surfaces use deterministic newest-first ordering (date descending, stable ID descending for ties). Supported edits retain the same FollowUp ID.
- Project/Center/global timeline projections remain governed separately by DEC-021.

### Source audit evidence at parent SHA `bb17012db65e36f31bfe1557da4f15555c7a1f99`
- `lib/follow_up_repository.dart` writes FollowUps inside the original Task via the canonical TaskStore; this is aligned with the required single owner.
- `lib/services/task_timeline_service.dart` currently adds Task.createdAt, Task.reminderDate, FollowUps and Task.updatedAt to one timeline. This is a confirmed semantic mismatch.
- `lib/task_timeline_page.dart` renders the mixed event kinds and calls the page «خط زمانی».
- `lib/task_detail_page.dart` already renders the FollowUp list and derives the latest item from Task.lastFollowUp, but its separate heading «مسیر پیگیری» obscures that this is the same Task history. Its list sort currently lacks a deterministic equal-timestamp tie-break.
- `lib/models/task.dart` exposes Task.lastFollowUp from the same FollowUps collection; its equal-timestamp choice is not explicitly deterministic.
- `test/task_timeline_service_test.dart` and `test/task_timeline_page_test.dart` currently assert the old mixed timeline (created/reminder/updated) and chronological oldest-first order. They must be rewritten to assert DEC-022; do not remove valid coverage or weaken assertions.
- The existing FollowUp owner contract allows in-place edits retaining the stable ID. Append-only means new entries do not overwrite prior entries; it does not prohibit this approved edit behavior.
- `docs/CANONICAL_TASK_TIMELINE_2026-08-26.md` and `docs/TASK_TIMELINE_UI_2026-08-26.md` describe the superseded broad timeline and must be clearly marked historical/superseded, not deleted.

### Required remediation and closure evidence
1. Change TaskTimelineService to project only canonical FollowUps; exclude Task timestamps, Due Date, reminders and recurrence.
2. Make Task Detail, TaskTimelinePage and Task.lastFollowUp share deterministic newest-first semantics.
3. Clarify the UI labels: Task Detail may say «خط زمانی کار» and the dedicated page «سوابق پیگیری کار»; both are the same source and behavior. Latest summary is a projection, not a second history.
4. Rewrite service/widget regression tests for empty history despite other timestamps, exact FollowUp membership/IDs, newest-first, deterministic ties, legacy followUpDate exclusion, and no Task duplication.
5. Verify append/edit ID behavior, SQL persistence after reopen, Backup/Restore parity and no duplicate history.
6. Run focused tests and all required exact-SHA CI/device/COMMAND 20-E gates. A docs-only commit or previous-SHA PASS is not acceptance.

**No destructive migration, new table/entity/store, new repository, test deletion, assertion weakening, timeout increase or Main write is authorized by this issue.**


### Implementation checkpoint — 2026-12-16 — candidate change after exact-SHA baseline

The prior exact-SHA baseline `cd043aa0f7961c64116c6a382fe39a234d678729` completed these validation runs successfully: Build [49852116430], Device Smoke [49852116311], Calendar Provider [49852116429], Follow-up File Persistence [49852116314], Governance [49852116444] and COMMAND 20-E [49852116528] (latest attempt 2; both jobs and the run conclusion SUCCESS). These results validate the parent SHA only and do not transfer to the implementation commit below.

Implementation now uses one Task-level deterministic ordering (date descending, stable ID descending), with `Task.orderedFollowUps` shared by latest projection, Detail and Timeline. Task Timeline projects only canonical FollowUp records. Task timestamps, due dates, reminders, recurrence and legacy followUpDate no longer synthesize historical entries. The dedicated page and Task Detail labels identify the same concept. Service and widget regressions now assert newest-first, stable IDs/ties, empty history despite schedule metadata, and no fabricated event kinds.

**Candidate commit and validation status:** see the latest Issue #3877 checkpoint comment. Do not mark A-38 accepted until focused tests, all required exact-SHA CI/device/COMMAND gates, persistence/reopen and Backup/Restore parity pass on the same resulting SHA.


---

## LIVE ROOT-CAUSE / DELIVERY CHECKPOINT — 2026-12-19 — exact candidate adb178dc

**Canonical route:** `mobinpda-lab/Arvin-clean` / `recovery-02/main-based-integration` / PR #3495.  
**Validated code SHA before this documentation-only checkpoint:** `adb178dc765cd00e7c20cdb59cc3eb441cd0d706`.  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` — unchanged.  
**PR #3495:** OPEN / DRAFT / UNMERGED; 1,602 commits and 500 changed files in current GitHub PR metadata.  
**Promotion:** BLOCKED / NO-GO. Mergeability metadata alone is not acceptance.

### Exact-SHA evidence now reconciled

The prior checkpoint on Issue #3877 described Calendar Provider run 50199798319 as active. A fresh GitHub read on 2026-12-19 corrects that stale status:

- PR Build [50199798345]: SUCCESS, attempt 1; canonical-path guard, async-runner regression, Analyze, all six quality shards (0–5), Debug APK, Release APK and trace JSONL evidence jobs all completed successfully.
- Push Build [50199790133]: SUCCESS.
- PR Device Smoke [50199798326]: SUCCESS.
- PR Calendar Provider [50199798319]: SUCCESS, attempt 2; job 155382939182 completed successfully at 2026-12-18T19:09:16Z.
- PR COMMAND 20-E [50199798488]: SUCCESS; storage-persistence and complete-evidence both succeeded.
- PR Follow-up File Persistence [50199798369]: SUCCESS.
- PR Governance Validation [50199798365]: SUCCESS.
- Push Zero Dollar Environment Smoke [50199790156]: SUCCESS.
- Push all-test-files diagnostic [50199790138]: SUCCESS.
- Push COMMAND 20-E [50199790195]: SUCCESS.

All listed runs target exact candidate `adb178dc765cd00e7c20cdb59cc3eb441cd0d706`. These results close the earlier Shard 4 timeout and Calendar retry blockers for this candidate. They do not prove all product acceptance rows, physical-device UX, data migration, backup/restore safety, signing/provenance or release closure.

### Root-cause conclusion: why the project keeps failing to finish

1. **The CI failure loop is no longer the main blocker on this candidate.** The current exact-SHA Build and key gates are green. Continuing to rerun the same green CI set without a newly identified defect would create churn, not product completion.
2. **The acceptance backlog is still open.** The Unified Acceptance Matrix still has unresolved P0 data and architecture gates: SQL-only canonical ownership, ordered migration, M2M graph parity, Task/Follow-up persistence, independent Reminder semantics, full A→B Backup/Restore, encrypted restore rejection/recovery, and release artifact provenance. P1 product completion also remains partial/not accepted: Home five filters, People UI, Checklist/Recurrence, RTL/device typography, Task Form and Report Center.
3. **A passing smoke test is being confused with product completion.** Device Smoke proves its selected CI scenarios only; it does not close the complete product UX or real-device acceptance.
4. **The test harness still contains a deliberate duplication cost.** Shard 4 runs each general test file in a separate Flutter process while the other five lanes execute their six-way partitions. This is a containment strategy for shared-process interference, not a final performance design. It increases duplicate test work, but it passed on this candidate. Do not optimize it until full test inventory and six-way coverage equivalence are proven.
5. **The repository's change surface is too large for casual integration.** PR #3495 currently reports 1,602 commits and 500 changed files. That is a review and provenance burden, not a reason to restart or create another branch. Preserve the one canonical route and review unique changes/data ownership before promotion.
6. **Automation success is not candidate acceptance.** Recent scheduled orchestrator/task-queue runs are attached to Main SHA `45e4202b03a434459e4c021a04efa7e8396359db`, not candidate SHA `adb178dc765cd00e7c20cdb59cc3eb441cd0d706`. Their green result is not evidence for PR #3495 and must not be presented as candidate progress.
7. **Branch governance is weaker than required.** GitHub's branch endpoint reports the canonical branch as unprotected with required status-check enforcement off. Workflow guards exist, but repository-level protection is not enforcing the acceptance gates.

### Operational plan — one defect class at a time

1. Freeze feature expansion and stop creating parallel PRs/branches. Keep PR #3495 as the only integration path.
2. Treat `adb178dc765cd00e7c20cdb59cc3eb441cd0d706` as the last fully green CI candidate, not as release-approved.
3. Next P0 workstream: audit the current SQLite schema and migration path from Main v7 to canonical schema, then prove all M2M edges and rollback with representative file-backed databases. No schema rewrite or legacy-table deletion without parity evidence.
4. Next P0 workstream: complete independent Backup A→B, repeated restore, encrypted wrong-password/no-write, rollback and integrity/FK checks; inspect artifacts, not just workflow conclusion.
5. Next P0 workstream: verify Reminder/Calendar restart, edit/delete, duplicate prevention and independent scheduling semantics.
6. Close P1 Home/People/Checklist/Recurrence/RTL/Task Form/Report Center against the approved product decisions, with screenshots and real-device interaction evidence.
7. Audit non-canonical PRs/branches and unique commits in batches. Preserve all history/artifacts; do not bulk-close or delete.
8. Add repository branch protection and required status checks only after confirming the correct exact-SHA gate names and avoiding disruption to existing runs.
9. After this documentation commit, re-run the required exact-SHA checks on the new HEAD. Do not transfer the PASS results above to the documentation commit SHA.

### Active experiment preservation

At the time of this checkpoint, the latest Actions listing showed no queued or in-progress runs; all exact-candidate runs listed above were terminal. The Build workflow explicitly uses `cancel-in-progress: false`. No workflow was cancelled, stopped, replaced or force-rerun during this checkpoint.

**Current decision:** technical CI candidate PASS; product acceptance NOT COMPLETE; PR remains OPEN / DRAFT / UNMERGED; Main untouched; merge/release NO-GO.


---

## ROOT-CAUSE / WORKFLOW CONSOLIDATION CHECKPOINT — 2026-12-19 — a94473fb audit

**Canonical route:** PR #3495, branch `recovery-02/main-based-integration`; Main unchanged.  
**Last validated candidate:** `a94473fb9c58b9d1d3e156c7366b1e282deb8549`.

### Exact candidate evidence
PR Build 50398475493, Device Smoke 50398475466, Calendar Provider 50398475492, COMMAND 20-E 50398475494, Follow-up Persistence 50398475444 and Governance 50398475474 all completed SUCCESS. COMMAND 20-E artifact 17272867633 records **Evidence collection COMPLETED / Overall PASS**. Device Smoke had all eight scenarios PASS. Debug/unsigned Release artifacts and trace evidence were published with SHA/digests in the artifact.

### Root causes newly proven
1. Build, Device Smoke, Calendar, COMMAND 20-E and Follow-up workflows had Push triggers on the candidate branch in addition to PR triggers. This caused duplicate exact-SHA execution.
2. Recovery Dispatcher filtered PR runs through `run.pull_requests`, which was absent in the API result. It therefore failed to detect an already-active PR Build and dispatched another run.
3. Recovery Dispatcher deliberately ran Main's `build.yml` against candidate source. Main's stale test inventory compiled `test/command50_occurrence_forensic_test.dart`, which imports removed `lib/services/occurrence_sql_codec.dart`. Five dispatcher shards failed on this same harness mismatch while the candidate's own PR Build passed all six shards. This is a workflow-definition mismatch, not a candidate product regression.
4. The `apk` matrix job in `build.yml` had no job-level timeout. The duplicate Push Build 50398464232 remained IN_PROGRESS at `apk (release) / Build APK` while the PR Build had already passed. Future APK jobs now receive a 45-minute ceiling; the already-running job is not cancelled or modified.
5. The previous database audit was stale: the current source contains explicit `G1MainV7ToV8Migration`, followed by v8→v9; its physical Main v7 tests passed. The scoped A-06 blocker is closed on exact candidate a94473fb.

### Workflow corrections committed in this checkpoint
- Candidate-branch Push triggers are restricted to Main for Build, Device Smoke, Calendar Provider, COMMAND 20-E and Follow-up Persistence; PR events are the single candidate validation route. Governance push is likewise Main-only; its PR path filter remains.
- Follow-up PR trigger is restricted to base Main.
- APK matrix job now has `timeout-minutes: 45`.
- Recovery Dispatcher now checks exact PR run `head_sha`, and if recovery is genuinely needed dispatches the workflow on the canonical PR branch, not Main's potentially stale workflow definition.
- Existing in-flight runs are preserved. No run was cancelled, stopped, replaced or force-rerun. `cancel-in-progress: false` remains in Build, Device Smoke and Follow-up.

### In-flight runs at checkpoint time
- PR Build 50398475493: SUCCESS.
- PR Device Smoke 50398475466: SUCCESS.
- PR Calendar Provider 50398475492: SUCCESS.
- PR COMMAND 20-E 50398475494: SUCCESS.
- PR Follow-up 50398475444: SUCCESS.
- PR Governance 50398475474: SUCCESS.
- Push Build 50398464232: still IN_PROGRESS at Release APK build; preserve.
- Recovery-dispatch Build 50398510386: still IN_PROGRESS at test-4; test-0/1/2/3/5 failed compiling the same retired forensic test because Main workflow definition was used. Preserve until terminal; do not treat as a candidate code regression.
- Old recovery-dispatch run 50398519840 targeted a different historical SHA `6b1a03f...`; it is not evidence for current candidate.

### Next
1. Verify this new HEAD's PR workflows; preserve the two legacy in-flight runs above.
2. Confirm Dispatcher no longer dispatches while exact PR Build is active.
3. Audit all unique relationship mappings and close remaining M2M parity exceptions.
4. Finish Reminder edit/delete/restart, encrypted exactly-one-write, Home Category/Tag filters, People/Checklist/Recurrence, RTL/device UX, Task Form and Report Center.
5. Only after every required acceptance row and release provenance passes may PR #3495 be promoted.

**Decision:** no merge/release; Main unchanged; all existing experiments preserved.


## New-head CI regression — contract tests updated — 2026-12-19

On candidate `50a43c89fbc24556914d170a646827aa535fb020`, exact Build run 50403792229 exposed two failures in the same file, `test/ci_concurrency_contract_test.dart`:

1. Test 0 still required candidate-branch Push triggers for Build and Device. This assertion contradicted the approved anti-duplication change (candidate PR is the only candidate validation event; Push is Main-only).
2. Test 2 still required Recovery Dispatcher to use Main's default-branch workflow and to avoid filtering exact `head_sha`. This encoded the old broken implementation that missed active PR runs and ran a stale test inventory.

These are **stale governance assertions**, not application/runtime failures. The failed test groups had 233/1 and 308/1 pass/fail respectively; other shards 1, 3 and 5 passed, Analyze passed, Debug/Release APK passed, Async Runner and Trace passed. Shard 4 remained active when this checkpoint was prepared. Device Smoke continued independently.

Corrective action: rewrite the contract test to assert the intended invariants: candidate Push triggers are Main-only; candidate PR path is retained; canonical path guard and exact SHA checkout remain; `cancel-in-progress: false`; Dispatcher detects active runs by exact `head_sha`, skips active/recently successful runs, and dispatches using `pr.head.ref`. This updates the tests to validate the new intended behavior rather than reverting the workflow fix.

The correction is committed as a new HEAD; all old runs remain untouched and must finish normally. Fresh exact-SHA gates are required on the new HEAD.


## Latest correction — 2026-12-19 — contract assertions

The initial contract-test update contained an over-escaped literal interpolation assertion. It has been corrected to match the dispatcher source's literal `\${sha}` template. Final test-only correction HEAD: `cd69b6528973483f8f8f54b477504f3a930b98d7`.

This does not change application code or workflows; it only ensures the governance test correctly compares the literal JavaScript template expression. The new HEAD has not yet produced fresh Actions runs in the current GitHub event response; do not transfer the parent SHA's run results. The old runs continue independently and were not cancelled.


## 2026-12-19 — stale dispatcher contract assertions isolated and corrected

Build run `50405823962` on parent `cd69b6528973483f8f8f54b477504f3a930b98d7` failed exactly one test: `test/ci_concurrency_contract_test.dart`, because it expected the obsolete YAML text `workflow_id: 'build.yml'` and `event: 'pull_request'`. The dispatcher source instead defines `const workflowId = 'build.yml'` and filters PR runs with `.filter(run => run.event === 'pull_request')`. This is a stale test-contract mismatch, not an application failure. Updated only those two assertions in commit `729f0a81464e6b90b3e673fe35bb272163737261`; no application code or product test was removed. Exact-SHA validation for the correction is pending.


## Confirmed CI resolution — 2026-12-19 — candidate 729f0a8

The dispatcher contract test root cause is resolved. The corrected test-only commit `729f0a81464e6b90b3e673fe35bb272163737261` completed all six exact-candidate PR workflows successfully: Build/Quality (all six shards, Analyze, Debug and unsigned Release APK, async-runner and trace), eight-scenario Device Smoke, COMMAND 20-E (final evidence COMPLETED / Overall PASS), Calendar Provider, Follow-up SQLite persistence and Governance. The Build log confirms all 12 jobs passed; no quality shard failed. The earlier stale assertion failure is closed for this candidate.

Artifact provenance:
- Debug APK artifact 17277137367, SHA-256 archive digest `304fb57ebd9ccef25b6a04bcb3f05ca1644d34b047e0365b9011063f3756dbf2`.
- Unsigned Release APK artifact 17276572131, digest `476750a356719f2638c680dfddfab3520588b12a97845e2ca920f0b120eef73c`.
- COMMAND 20-E evidence artifact 17277343854, digest `69c3b1d116b1b47b2f3c5795ef1e93df7d0368ddbcc4c2ef4a54813fef74f2b4`; final evidence gate asserted `regression_summary.json.overall == PASS`.

Important scope: this closes the CI/test-contract issue and validates the listed acceptance workflows only. It does not close the remaining product-level P0/P1 acceptance rows. No signed production APK or release was created. A new docs-only HEAD requires its own exact-SHA validation. No run was cancelled or stopped.


## P1-08 — Reference-led unified Home / Details / Settings visual system — 2026-12-19

- Owner-approved reference direction recorded as DEC-023. The first implementation slice adds a bright-blue Home header, white search surface, ice-blue shared canvas, white shared surfaces, canonical-blue bottom navigation, and blue headers / white cards on Task Details and Settings.
- The owner-locked Primary Blue remains #4169A1; the bright Home header is a separate semantic token.
- The existing five Home filter dimensions are preserved. The existing type choices (پیگیری‌دار / بدون پیگیری) are exposed through the hamburger menu with the explicit label «فیلتر نوع موضوع»; no duplicate type control is introduced into Home content.
- Code changes are committed on the canonical branch. Exact-SHA Build, six-shard test suite, Device Smoke, contrast/RTL and device visual review are still required; no visual acceptance is inferred from source changes.
- Remaining work: extend the same semantic surface/header/card language to the rest of the product pages without overriding page-specific semantic colors; review responsive overflow and accessibility.


## P1-08 palette correction — DEC-024 — 2026-12-19

The first visual slice used a brighter sampled blue as the Home header. Product Owner clarified that the official REV7.1 Primary Blue #4169A1 must be the actual primary on Home and Details. Corrective source update replaces the header with #4169A1 and aligns shared background, card, text, priority and accent tokens to the exact palette. Sampled #298AEF/#4B52B4 are not primary colors; #403A86EF is shadow-only. Existing in-flight runs on parent SHA remain untouched; this new correction requires exact-SHA validation.

- Follow-up implementation centralized the extracted status colors and applied the Details timeline connector token; exact-SHA palette contract test now locks all extracted semantic accents and pastel surfaces.


---

## LIVE EXECUTION CHECKPOINT — 2026-12-20 — exact code SHA 0deda0603abb588be42e8184120dd4f80663055d

Canonical branch: recovery-02/main-based-integration  
PR: #3495 — OPEN / DRAFT / UNMERGED  
Main: untouched  
Candidate code SHA validated: 0deda0603abb588be42e8184120dd4f80663055d

### Code correction and exact-SHA acceptance

- Prior actual source correction in lib/main.dart: Home Empty State now sizes itself against the available viewport; the one-pixel bottom overflow was fixed. Filter-clear behavior and valid tests were retained.
- Build 50611347249: all 12 jobs succeeded, including Analyze, all six shards, Debug APK, unsigned Release APK, Async Runner and Trace JSONL.
- Device Smoke 50611347340: all eight scenarios succeeded.
- COMMAND 20-E 50611347206: both jobs succeeded; final log reported EVIDENCE_COLLECTION_STATUS=COMPLETED and COMMAND_20E_OVERALL=PASS. Artifact ID 17361130808; archive SHA-256 4462cb1e1eab6a7c97425151bed5d4d8bd4969ab2b3ee33edbbfbce7cf959bbc.
- Calendar Provider 50611347165: succeeded; create, no-op update without duplicate, update and delete in the provider were confirmed.
- Follow-up File Persistence 50611347157: succeeded.
- Governance Validation 50611347168: succeeded.
- All-test-files diagnostic 50611339242: PASS_FILES=290, FAIL_FILES=0, INFRA_ERROR_FILES=0.
- Zero Dollar Environment Smoke 50611339239: succeeded; Android environment and smoke tests completed.

### Result and acceptance boundaries

This is a complete same-version evidence set for the candidate in this cycle. The Home correction is verified by Build, all six shards and the device Home scenario. The Main v7→v8→canonical v9-B path also passed the real/file-backed migration tests in this Build; this does not add support for the historical v7→v20 path.

Still open: SQL-only canonical ownership and complete M2M audit; full Task/Follow-up parity and DEC-022/A-38; complete Reminder lifecycle; encrypted Backup and exactly-one-write proof; Home filters, People, Checklist/Recurrence, RTL and device visual review, Task Form and Report Center; signing custody, provenance and install/upgrade/recovery; PR audit and final product approval.

### Execution decision

- Candidate 0deda0603abb588be42e8184120dd4f80663055d: the specified CI and scenarios are PASS ON EXACT SHA.
- Complete product: NOT ACCEPTED.
- PR #3495: OPEN / DRAFT / UNMERGED.
- Merge/Release: BLOCKED / NO-GO until all independent criteria and final acceptance are satisfied.
- No active experiment was cancelled or stopped; every observed run reached terminal SUCCESS.
- This checkpoint documentation commit changes HEAD. Candidate evidence above does not transfer to the new documentation SHA; required gates must be rerun on that SHA.


---

## LIVE CHECKPOINT — 2026-12-20 — COMMAND 20-E completed on exact SHA 75cd348b189c5c237c26fa187494c88ebc201168

**Canonical branch:** `recovery-02/main-based-integration`  
**PR #3495:** OPEN / DRAFT / UNMERGED  
**Main:** unchanged  
**Validated candidate before this documentation commit:** `75cd348b189c5c237c26fa187494c88ebc201168`  
**Merge / Release:** BLOCKED / NO-GO.

### New verified evidence

- Build 50623145305: SUCCESS, all 12 jobs.
- Device Smoke 50623145389: SUCCESS, all eight scenarios.
- Calendar Provider 50623145322: SUCCESS.
- Follow-up File Persistence 50623145332: SUCCESS; not sufficient alone to close DEC-022/A-38.
- Governance 50623145333: SUCCESS.
- All-test-files diagnostic 50623141177 and Zero Dollar Environment Smoke 50623141178: SUCCESS.
- COMMAND 20-E 50623145330, attempt 2: both jobs SUCCESS. The final evidence collector explicitly reported `EVIDENCE_COLLECTION_STATUS=COMPLETED` and `COMMAND_20E_OVERALL=PASS`; the acceptance step verified the regression summary overall value is PASS.
- Phase artifact 17366746700 digest: `588f27f8d8c81cc114aca222a6d8a5190741d85bb6775c7485af68387c1edd11`.
- Final evidence artifact 17366248935 digest: `4692d94f1a5db01f12144ba925f283edf025e88cd9f2d7768cb0e80de0a95cc7`.

The initial COMMAND 20-E attempt was blocked by a transient Maven HTTP 429 dependency-resolution response. The failed portion alone was rerun; attempt 2 passed. No active/successful run was cancelled or stopped.

### Root-cause and progress accounting

This cycle did not identify a new application-code defect after the Home empty-state overflow correction. The remaining COMMAND 20-E failure was infrastructure rate limiting, not a product-code regression; it was resolved by rerunning only the failed stage. Therefore this cycle adds verified evidence, not a claim of a new source-code fix. No tests were removed or weakened.

### Open acceptance work

P0 remains open for canonical SQL-only ownership, complete M2M parity, complete Task persistence, DEC-022/A-38 timeline/history acceptance, full Reminder lifecycle, encrypted Backup exactly-one-write, signing/provenance/install-upgrade-recovery, noncanonical PR disposition and final release closure. P1 remains open/partial for Home filters, People, Checklist/Recurrence, RTL/Vazirmatn device review, Task Form, Report Center, Home card and unified visual acceptance.

### Decision and SHA boundary

- Candidate `75cd348b189c5c237c26fa187494c88ebc201168`: the listed exact-SHA workflows and scenarios are PASS.
- Product complete: NOT ACCEPTED.
- PR #3495: OPEN / DRAFT / UNMERGED.
- Main: untouched.
- Merge/Release: NO-GO.
- This checkpoint is documentation-only and changes HEAD. The evidence above remains attached only to `75cd348b189c5c237c26fa187494c88ebc201168`; it must not be transferred to the resulting documentation SHA. Run required gates again on the new HEAD.


---

## LIVE CHECKPOINT — 2026-12-21 — exact-SHA validation completed on 6e5183e

**Canonical branch:** `recovery-02/main-based-integration`  
**Candidate SHA validated:** `6e5183e98de20abcc33882b3c8dd5738359a72c5`  
**PR #3495:** OPEN / DRAFT / UNMERGED  
**Main:** unchanged at `45e4202b03a434459e4c021a04efa7e8396359db`.

### Previously incomplete runs — final exact-SHA outcomes

The prior checkpoint observed three jobs as in progress / cancelled in an earlier attempt. The latest attempt (attempt 2) has now completed successfully; the original attempts were not treated as passing.

- Device Smoke run 50643534655, attempt 2: SUCCESS; all eight scenarios passed, including Reminder Window. Reminder job 156305790137 reports “All tests passed” and uploaded screenshot artifact 17378460189.
- COMMAND 20-E run 50643534644, attempt 2: SUCCESS. Both storage-persistence and complete-evidence jobs passed. Final collector explicitly reported `EVIDENCE_COLLECTION_STATUS=COMPLETED` and `COMMAND_20E_OVERALL=PASS`; `regression_summary.json.overall == PASS` was asserted. Final evidence artifact 17377354715; archive SHA-256 `084851931129543a92d1193a46b244f8fc1d07daaa7620861d10fa1d9d415086`.
- Zero Dollar Environment Smoke run 50643531629, attempt 2: SUCCESS. Android environment and calendar smoke completed. Log confirms independent reminder edit/save did not change Task due date or Follow-up history; all tests passed. Artifact 17378612313; archive SHA-256 `8fc4d95797835222069641ba68c508c16a0fba63ca3fefe354753b341d78d51c`.

### Full exact-SHA workflow set

- Build 50643534653: SUCCESS, all 12 jobs, including all six quality shards, Analyze, Debug APK, unsigned Release APK, async-runner regression and Trace JSONL.
- Device Smoke 50643534655: SUCCESS, all eight scenarios.
- COMMAND 20-E 50643534644: SUCCESS, final evidence PASS.
- Calendar Provider 50643534656: SUCCESS.
- Follow-up File Persistence 50643534682: SUCCESS.
- Governance Validation 50643534716: SUCCESS.
- All-test-files diagnostic 50643531602: SUCCESS.
- Zero Dollar Environment Smoke 50643531629: SUCCESS.

All listed runs report the same exact `head_sha=6e5183e98de20abcc33882b3c8dd5738359a72c5`. No test was removed or weakened. The earlier cancelled attempts are not counted as evidence; their successful later attempts are the evidence above.

### Root-cause accounting and code-change decision

The prior three incomplete executions are now resolved by successful reruns of only the relevant incomplete jobs / attempts. The reminder-window run produced passing test output and a screenshot artifact; COMMAND 20-E completed artifact collection and its explicit PASS assertion; Zero Dollar completed the Android environment and calendar smoke. These logs do not establish a new application-code defect. Therefore no speculative application-code edit was made in this cycle. This is newly verified same-SHA evidence, not a claim of a new source-code fix.

### Acceptance boundary

This closes the exact-SHA CI / smoke evidence for the workflows listed above only. It does **not** close the remaining independent product acceptance items: SQL-only canonical ownership; complete M2M ownership/cardinality parity; full Task persistence parity; complete DEC-022/A-38 canonical Task Timeline = Follow-up History behavior including reopen and Backup/Restore; full Reminder lifecycle including edit/delete/restart and duplicate prevention beyond the scoped smoke; encrypted backup exactly-one-write and recovery; remaining Home/People/Checklist/Recurrence/RTL/Task Form/Report Center acceptance; signing custody, provenance, install/upgrade/recovery; noncanonical PR disposition; and final product-owner acceptance.

### Current decision

- Candidate `6e5183e98de20abcc33882b3c8dd5738359a72c5`: listed exact-SHA workflows **PASS**.
- Product acceptance: **NOT COMPLETE**.
- PR #3495: **OPEN / DRAFT / UNMERGED**.
- Main: **UNCHANGED**.
- Merge / Release: **BLOCKED / NO-GO**.
- No active experiment was cancelled or stopped in this checkpoint.

This checkpoint is a documentation-only commit and changes the branch HEAD. The exact-SHA evidence above remains bound to `6e5183e98de20abcc33882b3c8dd5738359a72c5`; it does not transfer to the documentation commit SHA. Required PR gates must complete on the new HEAD before that new HEAD can be called CI-green.


---

## P1-09 — Unified Persian date/time experience and true date-only storage — 2026-12-22

**Priority:** P1 / High  
**Owner:** Product Owner — Mobin  
**Scope:** all Arvin fields that display, select or edit dates/times.  
**Candidate:** `c3ff7c180658e752504a91515e30ab940fc8abdd` on `recovery-02/main-based-integration`.  
**Status:** IMPLEMENTED ON CANDIDATE — EXACT-SHA VERIFICATION PENDING.

### Implemented source areas
- Shared Jalali date/time flow with quick shortcuts, unified month/year panel, 24-hour two-ring clock, exact numeric entry, explicit no-time state, direct confirmation and cancel-without-mutation.
- Shared picker integration in Task Editor, Quick Capture, Calendar date navigation, Follow-up entry, recurrence and report/date filters; time-only fields remain time-only.
- Date-only labels now include the Persian weekday; the time dialog shows the selected date context.
- Task and TaskReminder JSON contracts now persist calendar date separately from optional clock time. Explicit 00:00 remains distinguishable from no-time.
- SQLite schema v10 adds `tasks.due_time`; v9→v10 migration normalizes SQL due fields and nested TaskReminder JSON transactionally, preserving legacy semantics and unknown payload fields.
- All-day Reminder delivery time is configurable in Settings (default 09:00), backed up/restored and used by alarm planning/delivery; changing it triggers rescheduling.
- Canonical overdue semantics are shared by Home, due scopes, grouping and Report Center: timed deadline after its exact moment; all-day deadline after its day ends; completed Task never overdue.

### Tests added or updated
- Jalali shortcut, selected-date, date/time context and no-time interaction tests.
- Task/TaskReminder serialization tests for date-only, timed values, explicit midnight, invalid clock values and legacy compatibility.
- File-backed SQLite v9→v10 migration test including nested reminders.
- Configurable all-day reminder planner, delivery, projection and settings tests.
- Timed/all-day/completed overdue boundary, Home grouping, due-scope, Home projection and Report Center color tests.

### Exact-SHA workflow state at this checkpoint
The following runs were created for candidate `c3ff7c180658e752504a91515e30ab940fc8abdd`; all were QUEUED at the last observation and therefore are not PASS evidence:
- Build: 51033088810
- Device Smoke: 51033088789
- COMMAND 20-E: 51033088877
- Calendar Provider: 51033089003
- Follow-up File Persistence: 51033088834
- Governance Validation: 51033088898
- All-test-files diagnostic: 51033080085
- Zero Dollar Environment Smoke: 51033080019

### Remaining acceptance boundary
- No PASS is claimed until the workflows finish on the exact final SHA.
- The fixed IranClock UTC+03:30 assumption must be validated on the target Android device; no arbitrary timezone-selection UI is part of this scope.
- PR #3495 remains OPEN / DRAFT / UNMERGED. Main remains unchanged. No merge, APK release or distribution is claimed.


---

## Exact-SHA verification handoff — 2026-12-22

- Unified date/time source implementation is contained in code candidate `c3ff7c180658e752504a91515e30ab940fc8abdd`.
- The four governance references were consolidated in documentation tree commit `e93d59c8a03b92c1c9efeb2e651b6cdf76d0fc10`.
- The Git-data checkpoint commit did not return new PR/Push workflow records at the first observation. The previous exact-code candidate runs remain queued and are not PASS evidence.
- The final branch HEAD created by this follow-on checkpoint commit must receive fresh exact-SHA validation. No result from `c3ff7c` or earlier SHA may be carried forward.
- Required gates: Build/Analyze/all six test shards and APK artifacts; Device Smoke; COMMAND 20-E; Calendar Provider; Follow-up File Persistence; Governance; all-test-files diagnostic; Zero Dollar environment smoke; and RTL/device review.
- Status remains **IMPLEMENTED — VERIFICATION PENDING**. PR #3495 remains OPEN / DRAFT / UNMERGED; Main remains unchanged; Merge/Release remain BLOCKED / NO-GO.

---

## Live execution checkpoint — 2026-12-22 — Task model / parser and date-picker compile defects

**Code candidate under validation:** `6c247c938f6a82c33ad270cb6794b26a07cc1046`  
**Canonical branch:** `recovery-02/main-based-integration`  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` (unchanged)  
**PR #3495:** OPEN / DRAFT / UNMERGED.

### Confirmed root causes from failed CI evidence on prior SHA

The completed Calendar Provider run [51042921796](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/51042921796) and Follow-up File Persistence run [51042921652](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/51042921652), both on prior code SHA `4628b70b4a03c88c7490d093117e9641d2f3bb24`, failed during Dart compilation. Their logs confirm two structural defects in `lib/models/task.dart`:

1. An orphaned tail of the date/time parser remained immediately after the canonical Task class. The first parser error was at line 542 (`Expected a declaration, but got ')'`); subsequent `DateTime isn't a type`, `DateTime.now/tryParse` and type-inference errors were cascading parser fallout, not dozens of independent defects.
2. A second, obsolete `TaskReminder` and `Task` implementation remained later in the same file. The compiler explicitly reported both classes already declared.

### Source corrections made

- Commit `8d4081d636557dd5e6112d9966d6941729647480`: removed the orphaned parser fragment and duplicate legacy model block while retaining the canonical Task, TaskReminder and FollowUp definitions.
- Commit `6c247c938f6a82c33ad270cb6794b26a07cc1046`: changed the Persian date picker's `DateTime` bounds from invalid `static const` declarations to `static final`; the technical date range remains 1600–9999.
- The changed files were fetched again from the canonical branch. Structural inspection confirms one canonical Task declaration, one TaskReminder declaration, one FollowUp declaration, no orphaned parser tail, and the date bounds are `static final`.

These are implemented source corrections. They are **not yet verified by a successful build or test on candidate SHA**.

### Exact-SHA evidence and current queue state

For candidate `6c247c938f6a82c33ad270cb6794b26a07cc1046`, GitHub reports the following runs:

| Gate | Run | State |
|---|---:|---|
| Build / Analyze | [51095622343](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/51095622343) | QUEUED |
| Device Smoke | [51095622574](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/51095622574) | QUEUED |
| COMMAND 20-E | [51095622442](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/51095622442) | QUEUED |
| Calendar Provider | [51095622498](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/51095622498) | QUEUED |
| Follow-up File Persistence | [51095622722](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/51095622722) | QUEUED |
| Governance Validation | [51095622512](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/51095622512) | QUEUED |
| All-test-files diagnostic | [51095600349](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/51095600349) | QUEUED |
| Zero Dollar Environment Smoke | [51095600350](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/51095600350) | QUEUED |

The latest observation also found unrelated scheduled runs on Main queued/pending (including [51105606924](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/51105606924), [51100584846](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/51100584846) and [51093372427](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/51093372427)). This is evidence that the queue delay is not limited to PR #3495; the available API view does not expose enough runner-administration detail to prove the precise infrastructure cause. No run was cancelled or stopped.

The older runs on `8d4081d...` and `4628b70...` remain historical evidence only. Their PASS/FAIL states do not establish acceptance for `6c247c...`.

### Checkpoint decision

- Root cause on prior SHA `4628b70...`: **CONFIRMED** — malformed top-level parser fragment and duplicate model declarations.
- Code corrections: **IMPLEMENTED** — commits `8d4081d...` and `6c247c...`.
- Structural source review: **VERIFIED**.
- Build and product tests on `6c247c...`: **PENDING — all eight runs queued**.
- Runner/queue root cause: **UNCONFIRMED**.
- Product acceptance: **NOT VERIFIED**.
- PR #3495: **OPEN / DRAFT / UNMERGED**.
- Main: **UNCHANGED**.
- Merge / Release: **BLOCKED / NO-GO**.

This checkpoint records the actual prior-SHA failures and the exact candidate's pending state. It is a documentation-only checkpoint commit, not product progress. Because it changes the branch HEAD, all new acceptance evidence must be tied to the resulting new HEAD; no result from `6c247c...` or any earlier SHA may be transferred to it. Preserve all existing queued and active runs.


---

## 2026-12-25 — DEC-026 / A-41 Task Detail architecture audit

**Canonical route:** PR #3495 / `recovery-02/main-based-integration`.  
**Audited source SHA:** `72dad99f6637e1dfa8243ea3cdee59d04af0cce7`.  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` (unchanged).

### Source findings
- `lib/task_detail_page.dart` already uses one RTL `ListView` column; the single-column skeleton is present.
- Existing content is grouped into separate floating cards: summary, checklist, latest FollowUp, FollowUp timeline and reminders. This is not yet the approved aligned Action Row composition.
- The AppBar currently exposes a general Edit action and More/Report; bottom actions expose Add Follow-up and Complete/Reopen. These capabilities must be preserved during redesign.
- FollowUp history entries already have individual edit controls; their touch constraints are currently smaller than the new 48dp standard and require review.
- Due date is displayed in the summary card; recurrence is not exposed as a contextual Action Row; reminders are displayed as a passive list. There are no contextual Quick Preset menus on these rows.
- Repository search found no Task attachment model/path (no TaskAttachment/attachmentPath match). A files row is therefore not safe to implement as a fake UI or parallel store.
- Existing TaskEditor already has date/time and recurrence foundations. Quick Capture and Task Editor have their own date shortcut menus; the new detail menus must reuse these contracts without nesting or duplicating a global picker menu.

### Exact-SHA CI observation (historical candidate, not A-41 evidence)
For SHA `72dad99f6637e1dfa8243ea3cdee59d04af0cce7`:
- Build run 51795731123: FAILURE.
- Device Smoke run 51795731103: FAILURE.
- COMMAND 20-E run 51795731119: CANCELLED.
- Follow-up File Persistence run 51795731098: SUCCESS.
- Governance Validation run 51795731104: SUCCESS.
- Calendar Provider Acceptance run 51795731264: SUCCESS.

These runs predate DEC-026 implementation and cannot satisfy A-41. Their failures must be inspected as part of the wider Arvin recovery; successful gates do not transfer to later SHAs.

### Decision
- DEC-026 is APPROVED / BINDING and A-41 is OPEN.
- Current UI is PARTIAL: single-column and floating surfaces exist; actionable rows and contextual presets remain to be implemented.
- Attachments are BLOCKED by absence of canonical Task attachment ownership.
- No code implementation or A-41 verification is claimed in this audit checkpoint.
- PR remains OPEN / DRAFT / UNMERGED; Main unchanged; release NO-GO pending exact-SHA product and technical acceptance.


---

## 2026-12-25 — DEC-027 / A-42 — اجرای استاندارد مادر رابط آروین

**Canonical route:** PR #3495 / `recovery-02/main-based-integration`.  
**Pre-change source HEAD:** `de2d86b552b54a86e3aa36b9e9c2cccd8e2583d3`.  
**Implementation source commit:** `337c0d29bf89ba7e671bc73066a990b47082c337`.  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` (unchanged).

### یافته‌های exact-SHA روی baseline
- Build run 51830917594: FAILURE در test-0، test-3 و test-4؛ Analyze و APKهای Debug/Release موفق بودند.
- test-0: `quick_capture_dialog_test.dart` پس از انتخاب میانبر هفته آینده، متن زمان‌بندی را در چند بخش رابط می‌دید؛ assertion باید به ردیف واقعی زمان‌بندی محدود شود، نه اینکه تعداد نمایش واقعی UI را نادیده بگیرد.
- test-3: دو آزمون تقویم به‌علت نبود کنترل «امروز» با کلید `calendar-today` شکست خوردند؛ کنترل قابل‌مشاهده باید به رابط برگردد.
- test-4: آزمون چرخه تکرار، متن وضعیت سطح Tracking را پس از بارگذاری مجدد پیدا نکرد؛ منبع نمایش باید با وضعیت Rule انتخاب‌شده و Persist‌شده هماهنگ شود.
- Device Smoke run 51830917517: Quick Capture در مرحله انتخاب سفارشی تاریخ/ساعت شکست خورد؛ آزمون به دنبال متن قدیمی `تاریخ و ساعت سفارشی` بود، درحالی‌که برچسب واقعی گزینه «تاریخ و ساعت را انتخاب کنید» است.
- COMMAND 20-E run 51830917618: جمع‌آوری شواهد کامل شد اما Overall برابر NO-GO بود؛ شکست Build مانع پذیرش نهایی شد. این نتیجه به‌تنهایی اثبات نقص مستقل SQLite نیست.
- Governance، Follow-up File Persistence و Calendar Provider روی همین baseline موفق بودند؛ این نتایج فقط متعلق به SHA بالا هستند.

### تغییرات اجرایی
- DEC-027 و سند مادر `PRODUCT_UI_DESIGN_STANDARD.md` ثبت شدند؛ A-42 به ماتریس پذیرش افزوده شد.
- صفحه مشخصات کار، Action Rowهای موعد، تکرار و یادآور را با منوی شناور زمینه‌ای، پیش‌تنظیمات فوری و مسیر سفارشی Editor دریافت می‌کند.
- Quick Update به `TaskEditApplyService`، `TaskStore`، زمان‌بندی اعلان و آشتی تقویم متصل شد؛ Store یا Picker موازی ساخته نشد.
- پیش‌تنظیم یادآور با شناسه و sequence مستقل ثبت می‌شود و ثبت زمان تکراری جلوگیری می‌شود.
- هدف لمسی ویرایش پیگیری در خط زمانی به ۴۸ dp ارتقا یافت.
- کنترل «امروز» تقویم با ساعت دیواری ایران بازگردانده شد.
- آزمون Quick Capture به ردیف واقعی محدود و برچسب Device Smoke با گزینه واقعی رابط هماهنگ شد.
- نمایش وضعیت Tracking از state همگام با Rule انتخاب‌شده استفاده می‌کند.
- تست‌های مستقل Action Row، موعد، تکرار، یادآور، جلوگیری از Duplicate، مسیر سفارشی و حداقل اندازه هدف اضافه شدند.

### وضعیت
- DEC-027: **APPROVED / BINDING**.
- A-42: **IMPLEMENTATION IN PROGRESS / NOT VERIFIED**.
- A-41: پیاده‌سازی اولیه روی source commit بالا انجام شده؛ پذیرش exact-SHA و Android هنوز pending است.
- PR #3495 مسیر یگانه است؛ Main دست‌نخورده می‌ماند. Merge/Release تا عبور همه Gateها **BLOCKED / NO-GO** است.


---

## CHECKPOINT — 2026-12-25 — DEC-027 / A-42 / Task Details

**Canonical branch:** `recovery-02/main-based-integration`  
**Latest implementation source SHA:** `5470f99228aa493f004354bf224f06c0c85bf37e`  
**Main SHA:** `45e4202b03a434459e4c021a04efa7e8396359db` — unchanged.  
**PR:** #3495 — OPEN / DRAFT / UNMERGED.

### Implemented source changes
1. `337c0d29bf89ba7e671bc73066a990b47082c337`: initial Task Detail operational rows, date/recurrence/reminder quick presets, canonical update callback, calendar Today restoration, test fixes and focused tests.
2. `5d7ce2d29bd444b9c4b1da671e723a0f1fbbb931`: Iran wall-clock preset, recurrence disable preserves rule metadata, duplicate protection includes unmigrated legacy reminder.
3. `259de978528486ac7ebc782262cdfb4223f1c3cb`: extracted reusable `ArvinActionRow`; Task Detail Floating surfaces and text use active theme.
4. `5470f99228aa493f004354bf224f06c0c85bf37e`: Task Detail taxonomy chips and semantic colors adapt to dark theme.

Quick Update is routed through `TaskEditApplyService`, Home's canonical save path and TaskStore; the existing reminder reschedule and calendar reconciliation paths are reused. No parallel persistence, picker or attachment model was introduced.

### Product audit snapshot
- Task Details: one-column base retained; Action Rows for due date, recurrence and reminders implemented; contextual presets and custom Editor path wired; target hit area ≥48 dp; dark surface, taxonomy and timeline tokens adapted.
- Task Editor: existing date/time quick shortcuts and custom picker retained; recurrence remains in its existing full editor.
- Calendar: multi-view layout is a justified calendar-specific exception; Today action restored.
- Settings: vertical settings list and theme selector exist; per-control preset coverage and touch sizing remain in A-42 audit.
- FollowUp Entry: vertical form and canonical Persian date/time pickers exist; separate date/time controls remain a candidate for contextual-row unification, with event-time semantics kept distinct from due-date semantics.
- Projects, categories, people, backup and reports: existing list/card structures remain; page-level RTL, dark-theme, target-size and panel-boundary audit is not yet complete.
- Attachments row intentionally omitted: no canonical Task attachment ownership/storage path is available; no fake control added.

### Exact-SHA verification state
For implementation SHA `5470f99228aa493f004354bf224f06c0c85bf37e`, latest observed PR workflow state:
- Build: QUEUED
- Device Smoke: QUEUED
- COMMAND 20-E: QUEUED
- Follow-up File Persistence: QUEUED
- Calendar Provider Acceptance: QUEUED
- Governance Validation: QUEUED

No PASS or VERIFIED claim is made for this SHA. Earlier runs on parent SHAs are not inherited. Keep all running/queued workflows intact; do not cancel them. After this Checkpoint commit, repeat required gates on the new exact HEAD.

### Release gate
**APPROVED:** DEC-027 as binding law.  
**IMPLEMENTED:** initial Task Details interaction and dark-theme slice.  
**VERIFIED:** NOT YET.  
**A-41 / A-42:** NOT ACCEPTED.  
**Merge / Release:** BLOCKED / NO-GO until full exact-SHA Build, Device Smoke, COMMAND 20-E, persistence, calendar, governance, visual and owner acceptance evidence passes.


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


---

## LIVE CHECKPOINT — 2026-12-27 — DEC-028 / A-43 — Home Task Card parity

**Canonical route:** PR #3495 / recovery-02/main-based-integration.  
**Baseline branch HEAD before this slice:** b0337bb9b549701970579fa206a7cfefeaec8b88.  
**Source implementation commit:** f39087cd76c781584c76ce405932485c49e05567.  
**Focused regression-test commit:** 03d17c8b4dce495dc38dd59057d1cfe1de62689b.  
**Main:** 45e4202b03a434459e4c021a04efa7e8396359db — unchanged.

### Source findings
- Arvin already had DEC-019's five ordered information rows and conditional omission of missing due/follow-up/next-action values. Existing tests also prove hidden metadata remains in the canonical Task and is available in Task Details.
- The current canonical Task model has no first-class Task type for medicine/call/meeting. FollowUp is a historical event attached to a Task, not a separate Task type. This slice therefore uses «عنوان کار» and does not infer a type from category, Project, notebookKind or FollowUp text.
- The prior due row used the same font size as other metadata and a larger calendar icon; overdue status appeared inline in due text rather than as a distinct top-layer status box.

### Implemented changes
- lib/main.dart: title now carries the compact «عنوان کار» label while preserving the original Task title value/key; due date/time sits immediately below with 10sp metadata and a 12dp calendar icon; main status icon is 18dp; overdue status is rendered as a compact red text/background badge in a top Stack layer. The existing due-dismiss action, Task tap, selection, swipe, and canonical save behavior remain.
- test/widgets/home_page_test.dart: regression assertions cover title label, compact icon/font sizes, top-layer overdue badge, dynamic omission of missing rows and preservation of Task Details data.
- No model, schema, SQLite, reminder, recurrence, FollowUp, migration or Backup/Restore changes were made.
- No early-consumption badge was added: Arvin has no canonical medicine-consumption event semantics in this Task model.

### Baseline exact-SHA evidence — prior to this slice; not acceptance evidence for the new code
For baseline SHA b0337bb9b549701970579fa206a7cfefeaec8b88:
- Analyze and Debug/Release APK jobs: SUCCESS.
- Test shards 1, 2, 3 and 5: SUCCESS.
- Test shard 0: FAILURE — arvin_date_time_picker_test.dart expected a selected date-time outcome but received cancelled; projects_launcher_test.dart also failed.
- Test shard 4: FAILURE — same date-time picker failure, projects_launcher_test.dart, and task_recurrence_page_test.dart expected two entries but received an empty list. These are pre-existing, unrelated to this card-only diff; their exact root causes remain to be diagnosed from the corresponding tests/logs.
- Device Smoke, Calendar Provider, Follow-up Persistence and Governance: SUCCESS on that baseline SHA.
- COMMAND 20-E: CANCELLED. No overall acceptance PASS exists for the baseline.

### Current decision
- DEC-028: APPROVED / BINDING.
- A-43 source: IMPLEMENTED.
- A-43 tests: ADDED; execution on the post-change exact SHA is PENDING.
- The baseline Build was red and COMMAND 20-E was cancelled; do not transfer any baseline PASS to the new SHA.
- Preserve all existing tests and workflow runs. Do not change unrelated date-time, Projects or Recurrence behavior as part of this bounded card slice.
- PR #3495 remains the only authorized route; Main remains unchanged. Merge/Release remain BLOCKED until all required technical and product gates pass on one exact SHA.


---

## LIVE CHECKPOINT — 2026-12-28 — DEC-029 / A-44 — State-Morphing Action Rows

**Canonical route:** PR #3495 / recovery-02/main-based-integration.  
**Baseline HEAD before this implementation slice:** 2a5c52a3d0702b4120ea6bf5e7244d3b9f0cc07d.  
**Source commits:** 07bd390fbfcb6570f37853bea45d17b268dc88ac (shared Action Row); 730ade47e7f1c21ac3e5a40771d07f25eed05267 and b8c1e4bee530282d62be5c1e5c1350460e827d88 (Task Details integration and interpolation/no-op corrections).  
**Focused test commit:** e060203590a5b58265ffd60293044f6fd9d79fd9.  
**Governance commits:** da07580b63eb9eac38ce99ce5a9a4d17b9c8415b (detail architecture); 2f5245d7a1b0f401d8dbc9a8e9435b1e10ee2c5b (DEC-029); 149863425b85352fa1d49d5afa1e4f5e23a8648c (A-44 matrix).  
**Current candidate at this checkpoint:** 149863425b85352fa1d49d5afa1e4f5e23a8648c.  
**Main:** 45e4202b03a434459e4c021a04efa7e8396359db — unchanged.

### Source changes
- lib/widgets/arvin_action_row.dart: one content slot now renders an action-first empty label or the active value in place; optional Jalali caption; semantic icon remains right in RTL; a 48dp clear affordance appears on the left only for a configured value with a clear callback. The row body still opens the existing anchored ArvinFloatingMenu.
- lib/task_detail_page.dart: due date, recurrence and reminders use the morphing row. Due value shows time with a Jalali date caption (or date-only value); recurrence is empty when inactive; reminders show count/next occurrence. Due clear resets dueDate and allDay. Recurrence clear disables the existing rule while retaining its configuration. Reminder quick presets edit the next reminder in place and preserve identity/sequence/other reminders; duplicate or unchanged selection is rejected without a write. Reminder clear removes canonical and legacy-visible reminders, sets migration version 1 to prevent legacy resurrection, and preserves nextReminderSequence.
- No new model, schema, picker, Store, scheduler or attachment capability was added. The existing Task quick-update callback persists through TaskStore save, alarm rescheduling and linked Calendar reconciliation.

### Focused regression coverage added
- Empty action labels and no duplicate visible field titles.
- Filled due value, active color, clear behavior and return to empty state.
- Next reminder edited in place with stable ID and other reminders retained; clear migration tombstone and monotonic sequence.
- Recurrence clear preserves frequency, interval, count and tracking level.
- RTL icon/value order adjusted to the new single-slot contract.
- Existing menu, preset, duplicate reminder, recurrence, dark theme and 48dp tests remain in the suite.

### Verification status
- Source changes and focused tests are **COMMITTED**.
- No local Flutter execution was available through the connected GitHub repository interface; no test result is claimed from source edits alone.
- Exact candidate SHA is 149863425b85352fa1d49d5afa1e4f5e23a8648c; Build/Analyze, all quality shards, Debug/Release, Device Smoke and applicable persistence/calendar/governance gates must be observed on this exact SHA.
- A-44 remains **IMPLEMENTED — NOT VERIFIED** until exact-SHA CI and real Android visual/interaction review pass.
- PR #3495 remains the only authorized integration route. Main is unchanged. Merge and Release remain **NO-GO** pending all existing P0/P1 acceptance gates and the new A-44 evidence.


### Follow-up implementation hardening — 2026-12-28

- Source hardening commit f7e6d5aa901f6b5e66ff7c371a978ef5f6bd533b localizes recurrence intervals through the existing Persian formatter.
- Focused test hardening commit ed345e22d52115dd26b85d069b4d51c80a0b1e20 adds RTL left/right placement and 48dp clear-target assertions, verifies reminder title/sequence/extensionData preservation, and adds a real legacy-reminder clear → Task JSON reopen tombstone regression.
- The current source candidate before this checkpoint update is ed345e22d52115dd26b85d069b4d51c80a0b1e20. Its Build (52295798426), Device Smoke (52295798406), COMMAND 20-E (52295798741), Calendar Provider (52295798767), Follow-up Persistence (52295798433), Governance (52295798506), all-test-files diagnostic (52295791780) and Zero Dollar (52295791667) runs were QUEUED at the last live observation; none is PASS.
- A-44 remains IMPLEMENTED — NOT VERIFIED. No merge, release or APK distribution is claimed.


## P1-10 — تکمیل چرخه‌عمر و اتصال رابط کاربری چک‌لیست‌های تکرارشونده — 2026-12-28

**Scope:** A-45 / DEC-030 — Arvin Task Checklist, Recurring Occurrence Checklist and Notebook Checklist.

### Live source audit findings (Main at audit time)
- Task model contains `checklist`, `checklistEnabled`, `checklistOccurrences` and `occurrenceHistory`; Notebook uses `NotebookItemKind.checklist`.
- `TaskRecurrenceRepository` contains `checklistForOccurrence` and `setChecklistForOccurrence`; focused repository tests prove independent tick state and persistence through TaskStore for the tested path.
- Correction from exact canonical-branch source trace (2026-12-28, HEAD `8b4d51474991fb9893aab572eca70968fd9485de`): production UI wiring DOES exist. `TaskDetailPage` exposes the occurrence selector and `_toggleChecklistItem` calls `onOccurrenceChecklistChanged`; `main.dart` wires that callback to `_occurrenceChecklistChangedFromDetail`, which calls `TaskRecurrenceRepository.setChecklistForOccurrence` and reloads canonical `TaskStore`. The earlier statement that no production UI call site existed was inaccurate and is superseded by this source trace. End-to-end widget/device acceptance is still not established.
- When an occurrence has no stored checklist snapshot, `checklistForOccurrence` currently returns the Task's current checklist template. The product contract requires proof that past occurrence snapshots are frozen before later template edits; otherwise a past occurrence first opened after a template edit could observe the newer template. Treat this as a lifecycle risk requiring a regression test/root-cause resolution, not as a verified user-facing failure.
- Notebook checklist has separate existing semantics and historical UI defect records #850/#1139; current behavior must be tested rather than inferred from the old report.

### Required correction / evidence
1. Trace and connect actual Task Details/recurrence UI actions to the canonical occurrence repository and TaskStore; no parallel persistence.
2. Define and test the exact snapshot-creation boundary so past occurrences never inherit later template edits.
3. Verify general Task checklist CRUD/reorder/toggle, recurring per-occurrence independence, recurrence stop/edit semantics, Notebook checkbox interaction, reopen and real Backup/Restore.
4. Preserve all valid assertions and existing data. Do not mark the checklist feature complete from repository-only tests.

**Status:** ROOT-CAUSE / INTEGRATION AUDIT REQUIRED; IMPLEMENTATION AND VERIFICATION NOT CLAIMED. PR #3495 remains the only authorized integration route. No new PR or parallel branch is created by this record.
