# ARVIN — Canonical Governance Control Plane
**Effective:** 2026-12-06 | **Owner:** Mobin | **Repository:** mobinpda-lab/Arvin-clean

## تنها مسیر مجاز
- Canonical Development: `recovery-02/main-based-integration`
- تنها PR رسمی برای ادغام در Main: [#3495](https://github.com/mobinpda-lab/Arvin-clean/pull/3495)
- مجوز مالک برای تکمیل مستقل توسعه، مدیریت PR، Merge و Release در DEC-018 ثبت شده است؛ بااین‌حال Main تا عبور از گیت‌های فنی/محصولی و پذیرش exact-SHA دست‌نخورده می‌ماند.
- آخرین نامزد دارای CI کامل سبز پیش از Checkpoint مستنداتی 2026-12-19: `adb178dc765cd00e7c20cdb59cc3eb441cd0d706`. Commit مستندات HEAD را تغییر می‌دهد؛ تمام گیت‌های فنی لازم باید روی SHA جدید دوباره اجرا شوند.
- هیچ PR موازی، شاخه جایگزین، زنجیره stacked یا مسیر انتشار دوم مجاز نیست.

## هفت مرجع فعال و یکتا
| وظیفه | تنها مرجع |
|---|---|
| فهرست حاکمیت و ادامه کار | `docs/governance/README.md` |
| معماری رسمی | `docs/governance/ARCHITECTURE.md` |
| Decision Log | `docs/governance/DECISION_LOG.md` |
| Defect Register | `docs/governance/DEFECT_REGISTER.md` |
| Release Pipeline | `docs/governance/RELEASE_PIPELINE.md` |
| ماتریس پذیرش واحد | `docs/governance/ACCEPTANCE_MATRIX.md` |
| استاندارد مادر طراحی و تعامل | `docs/governance/PRODUCT_UI_DESIGN_STANDARD.md` |

اسناد، Issueها، ADRها، PRها و گزارش‌های قدیمی فقط شواهد تاریخی/جزئی‌اند و مرجع موازی محسوب نمی‌شوند. در تعارض، این Control Plane و تصمیم جدید مالک محصول اولویت دارند.

## ترتیب اعتبار
۱) آخرین تصمیم صریح مبین؛ ۲) این Control Plane و Decision Log؛ ۳) Architecture؛ ۴) کد و Schema واقعی؛ ۵) تست و CI روی SHA دقیق؛ ۶) Defect Register و Acceptance Matrix؛ ۷) گزارش‌های تاریخی.

تصمیم مصوب، پیاده‌سازی‌شده و تأییدشده سه وضعیت جدا هستند. سبز بودن یک تست منفرد یا اجرای قدیمی، پذیرش محصول نیست.

## وضعیت PRها و شاخه‌های دیگر
در ممیزی زنده GitHub در ۱۴۰۵/۰۹/۱۵ برابر با 2026-12-06، تعداد ۱۴۴ PR باز دیده شد؛ فقط #3495 مجاز است و ۱۴۳ مورد دیگر قرنطینه و فاقد مجوز توسعه/ادغام‌اند. نمونه زنجیره‌ها: #3609–#3639، #3556–#3575، #3356/#3364/#3366/#3384/#3463، #3052 و #1901. [فهرست زنده PRهای باز](https://github.com/mobinpda-lab/Arvin-clean/pulls?q=is%3Aopen).

هیچ تغییری روی شاخه‌های دیگر انجام نشود. ابتدا کامیت‌های منحصربه‌فرد، تست‌ها، تصمیم‌ها و مستندات آن‌ها ممیزی و موارد مفید فقط به #3495 منتقل شوند؛ سپس PRهای غیررسمی بسته شوند. حذف شاخه فقط بعد از ممیزی کامل تاریخچه مجاز است. شمارش قدیمی ۱٬۴۳۹ شاخه، آمار تاریخی است و شمارش تازه شاخه‌ها هنوز تکمیل نشده است.

## تصمیم و اجرای خط زمانی کار و پروژه — 2026-12-26
- عنوان رسمی صفحه تاریخچه هر Task: **خط زمانی کار**؛ همان FollowUpهای canonical همان Task.
- عنوان رسمی نمای تجمیعی هر Project: **خط زمانی پروژه**؛ فقط FollowUpهای واقعی Taskهای وابسته که در زمان ثبت صریحاً به همان Project منتسب شده‌اند.
- انتساب رویداد با `projectIdAtEvent` در `FollowUp.extensionData/extension_json` ذخیره می‌شود؛ بدون جدول، EventStore یا تاریخچه موازی.
- جابه‌جایی Task بین Projectها رویدادهای قبلی را منتقل نمی‌کند. رکوردهای قدیمی فاقد snapshot در خط زمانی کار می‌مانند و در خط زمانی پروژه با انتساب حدسی نمایش داده نمی‌شوند.
- Due Date، Reminder، Alarm، Recurrence/Occurrence و Next Action برنامه‌ریزی‌شده رویداد تاریخی نیستند.
- رویداد مستقل Project، خط زمانی Center/Global و Global Activity Feed در این برش اجرا نمی‌شوند؛ رویداد مستقل Project همچنان نیازمند تصمیم جداگانه است.
- مسیر اجرا فقط PR #3495 / شاخه `recovery-02/main-based-integration` است. وضعیت پیاده‌سازی تا پیش از CI exact-SHA: COMMITTED / NOT VERIFIED.

## اولویت بالای فعال — DEC-022 / Issue #3877
- تصمیم قطعی مالک: **خط زمانی کار = سوابق پیگیری همان کار**؛ هر Task یک تاریخچه canonical از FollowUpهای خودش دارد.
- یک مثال: کار «تعمیر کولر» یک Task است؛ تماس، مراجعه، سفارش قطعه و تعمیر، چهار FollowUp همان Task هستند؛ هیچ پیگیری به‌تنهایی Task جدید نیست.
- «آخرین پیگیری» خلاصه آخرین رکورد همان تاریخچه است. Due Date، Reminder، Recurrence/Occurrence و برنامه بعدی، رویداد تاریخی نیستند.
- Issue اجرایی P1: [#3877](https://github.com/mobinpda-lab/Arvin-clean/issues/3877). مسیر اجرا فقط PR #3495 / `recovery-02/main-based-integration` است.
- وضعیت فعلی از ممیزی منبع: تصمیم ثبت شده؛ کد هنوز کاملاً منطبق نیست؛ پذیرش و تست exact-SHA انجام نشده است.

## قفل‌های ایمنی
- مجوز مستقل توسعه، مدیریت PR، Merge و Release در DEC-018 ثبت شده است؛ Merge/Release فقط پس از عبور همه گیت‌های فنی و پذیرش روی SHA واحد مجاز است. عملیات تخریبی روی دیتابیس واقعی همچنان نیازمند حفاظت و کنترل مستقل است.
- تضعیف Assertion، حذف تست معتبر، افزایش Timeout برای پنهان‌کردن Hang، جعل Migration یا ادعای PASS بدون SHA دقیق ممنوع.
- NIRA پروژه/مخزن جداست و در این مأموریت تغییر نمی‌کند.
- وضعیت انتشار: **BLOCKED / NO-GO** تا بسته‌شدن همه گیت‌های P0/P1 و تأیید مالک.

## روش ادامه در هر گفت‌وگو یا حساب
ابتدا این هفت سند را بخوان؛ سپس HEAD زنده #3495، SHA شاخه Main، PRها، Issueها و CI را از GitHub دوباره دریافت کن. فقط در شاخه Canonical ادامه بده. نتیجه و شواهد را در همین مراجع یکتا ثبت کن. حافظه ChatGPT مرجع پروژه نیست؛ GitHub مرجع پایدار است.


## Live checkpoint — 2026-12-15
- Code candidate before this documentation update: 9635f451bf45bef4a22b0058f818a51e31baf839.
- Main: 45e4202b03a434459e4c021a04efa7e8396359db.
- PR #3495: OPEN / DRAFT / UNMERGED. Main remains unchanged.
- Candidate source change from e422cef: reload the canonical Task from TaskStore before opening Task Details, plus compact Home-card spacing. The reminder-display fix remains unverified.
- Later commits through 9635f45 are test-harness refinements only: Home Details navigation is exercised through the full card surface on a direct HomePage fixture; calendar period navigation uses a real tap on the visible keyed IconButton and verifies the next-week occurrence. These tests have not yet completed on the current exact SHA.
- Exact-SHA runs for 9635f45: Push Build 49473574392 and PR Build 49473581359 QUEUED; Push/PR Governance 49473574353 QUEUED / 49473581373 SUCCESS; Follow-up Persistence 49473574397 / 49473581375 QUEUED; COMMAND 20-E 49473574305 / 49473581365 QUEUED; Device Smoke 49473574427 / 49473581334 QUEUED; Calendar Provider 49473581450 QUEUED; Zero Dollar 49473574344 PENDING; all-test-files diagnostic 49473574332 PENDING.
- Previous-SHA evidence is diagnostic only and cannot satisfy the current exact-SHA gate. Some earlier workflow/provider runs were reported CANCELLED; this agent did not issue cancellation requests.
- Release remains BLOCKED / NO-GO. Do not merge, sign, distribute or deploy until all required gates pass on one final SHA and product/device acceptance is complete.


## معماری موضوع و خط زمانی — 2026-12-15
- DEC-021 تصمیم قبلی DEC-020 را در انتخاب معماری تکمیل می‌کند: Project موجود، ظرف canonical مدیریت موضوعات است؛ Subject موازی ساخته نمی‌شود.
- Center↔Project همچنان M2M و مطابق DEC-005 است.
- خط زمانی پروژه/مرکز/آروین projection از داده canonical است؛ Report Center مالک تاریخچه نیست.
- انتساب تاریخی Follow-up هنگام جابه‌جایی Task، رویداد مستقل Project، تفکیک رویداد واقعی از برنامه آینده و deduplication هنوز گیت طراحی‌اند.
- جزئیات و وضعیت این تصمیم در DECISION_LOG، ARCHITECTURE، ACCEPTANCE_MATRIX و DEFECT_REGISTER ثبت شده است.


## Live continuation — 2026-12-16

- Canonical PR: #3495, branch `recovery-02/main-based-integration`; Main remains read-only and unchanged.
- At inspected SHA `ce86d252c4f9daf753d7ee5c0b3d015fd5cafd87`, the independent diagnostic completed all 289 test files individually: 289 PASS, zero failures/timeouts/infrastructure errors. The combined Build Shard 4 nevertheless timed out after 30 minutes; no specific product-code defect is proven.
- Build attempt 2 retries only the failed Shard 4 job; COMMAND 20-E attempt 2 retries only the cancelled complete-evidence job. Both were IN_PROGRESS at the checkpoint update and must be preserved.
- CI harness correction: Shard 4 now runs each general test file in a separate Flutter process while retaining Flutter's native six-shard selection, complete test inventory, assertions, retry wrapper and trace extraction. The separate Task Reminder Window suite remains covered.
- The correction requires fresh exact-SHA CI. Do not transfer prior-SHA PASS results. Continue to preserve all active experiments.
- Release remains **BLOCKED / NO-GO**. No merge, signing, distribution, deployment or Main write is authorized by a green partial gate.


## Live root-cause checkpoint — 2026-12-19

- Last fully green exact-SHA candidate before this documentation update: `adb178dc765cd00e7c20cdb59cc3eb441cd0d706`.
- PR Build 50199798345: SUCCESS; Analyze, all six shards, Debug/Release APK, async runner and trace evidence passed.
- Device Smoke 50199798326, Calendar Provider 50199798319 attempt 2, COMMAND 20-E 50199798488, Follow-up Persistence 50199798369, Governance 50199798365 and Zero Dollar 50199790156: SUCCESS.
- The previous Calendar-in-progress checkpoint on Issue #3877 is stale; attempt 2 is complete and successful.
- CI is no longer the main blocker for this candidate. Product/data acceptance remains open across migration/M2M, Backup/Restore/encryption, reminders, People, Home filters, Checklist/Recurrence, RTL/device UX, Task Form, Report Center and release provenance.
- Recent scheduled orchestrator/task-queue successes reference Main SHA `45e4202b03a434459e4c021a04efa7e8396359db`, not the PR candidate; do not count them as candidate validation.
- PR #3495 remains OPEN / DRAFT / UNMERGED; Main unchanged; release NO-GO. See the latest appended section in DEFECT_REGISTER for the operational sequence and exact run IDs.


## Live continuation checkpoint — 2026-12-19 — workflow and evidence root causes

- Exact candidate `a94473fb9c58b9d1d3e156c7366b1e282deb8549`: PR Build, Device Smoke, Calendar Provider, COMMAND 20-E, Follow-up Persistence and Governance all SUCCESS. COMMAND 20-E final artifact 17272867633 records Overall PASS.
- Migration audit correction: explicit Main v7→v8 marker-based migration exists and is followed by v8→v9; physical fixture rollback/retry/reopen tests passed. The v7→v20 path remains unsupported.
- Backup A→B now PASS on this exact SHA: independent DB A/B, two physical backup files, repeated restore, B close/reopen, full Task JSON/relationship checks, FK/integrity and injected rollback passed.
- Root cause of redundant work: Push and PR both ran the same candidate workflows. Root cause of false recovery failures: Dispatcher missed active PR runs because it depended on `pull_requests` payload, then used Main's stale workflow definition and compiled the retired `command50_occurrence_forensic_test.dart` (missing `occurrence_sql_codec.dart`). Five shards failed for that harness reason while candidate PR Build passed all six.
- Root cause of the stuck duplicate Build: `apk` matrix job had no job-level timeout. A 45-minute timeout is now applied to future runs; current run 50398464232 is preserved.
- Workflow event policy is being consolidated: candidate PR events validate candidate SHA once; push events are retained for Main; Recovery dispatch uses candidate branch workflow and exact head-SHA active-run detection.
- Do not interpret workflow_dispatch `head_sha=Main` alone as proof that the tested source is Main; inspect `display_title`, `target_sha`, checkout assertion and workflow definition.
- New HEAD from this checkpoint requires fresh exact-SHA validation. No active run is cancelled. PR #3495 remains open/draft/unmerged; Main unchanged; release NO-GO.


## 2026-12-19 — contract-test correction on workflow consolidation

Build 50403792229 found two stale assertions in `test/ci_concurrency_contract_test.dart`: one expected duplicate candidate Push triggers, the other expected Recovery Dispatcher to use Main's stale workflow definition. The source change is correct; the contract test is being updated to assert Main-only push + PR-only candidate validation and exact-head recovery using the candidate branch. This is a governance-test alignment correction, not an app-code regression. Fresh SHA validation is required after the correction.


## Current continuation — 2026-12-19 — HEAD cd69b652

- Current canonical branch HEAD: `cd69b6528973483f8f8f54b477504f3a930b98d7`.
- Parent candidate `50a43c89`: Calendar Provider, Follow-up Persistence, Governance, COMMAND 49-R and COMMAND 50-R passed. Build Analyze/Debug/Release/Async/Trace passed, but shards 0 and 2 failed only the stale CI concurrency contract assertions; shard 4 was still active at last observation. Device Smoke had Home, Quick Capture, SQL Persistence and SQL Migration passed; People and Backup/Restore active; Calendar and Reminder queued. COMMAND 20-E storage persistence passed while evidence collection remained active.
- Corrective test-only changes align the concurrency contract with the no-duplicate PR route and exact-head dispatcher behavior; no product tests were removed.
- Parent and legacy runs remain untouched. No run cancelled, stopped, replaced or force-rerun.
- New HEAD has no confirmed fresh Actions run yet; exact-SHA acceptance is pending. Main unchanged; PR #3495 remains OPEN/DRAFT/UNMERGED; merge/release NO-GO.


## 2026-12-19 — checkpoint after CI contract correction

- Exact candidate code commit: `729f0a81464e6b90b3e673fe35bb272163737261`.
- Confirmed root cause in parent Build run `50405823962`: one failing test, stale assertions for dispatcher configuration. The checklist-flow test passed; its hit-test diagnostic was not a failing test.
- Updated only the two stale dispatcher assertions; application source and product behavior unchanged.
- New candidate has no confirmed Actions run in the immediate post-commit query; exact-SHA Build/Device Smoke/COMMAND 20-E evidence remains pending. Parent runs continue untouched and are not cancelled.
- PR #3495 remains open/draft/unmerged; Main unchanged; no merge or release authorized by incomplete evidence.


## 2026-12-19 — exact-candidate validation completed

Code candidate `729f0a81464e6b90b3e673fe35bb272163737261` is now green across Build/Quality, all six shards, Analyze, Debug and unsigned Release APK, async-runner, Trace, all eight Device Smoke scenarios, COMMAND 20-E final evidence, Calendar Provider, Follow-up SQLite persistence and Governance. COMMAND 20-E log explicitly records evidence collection COMPLETED and overall PASS. APK/evidence artifact digests and run links are recorded in ACCEPTANCE_MATRIX.md and DEFECT_REGISTER.md.

The stale dispatcher assertions are fixed; no product test was deleted. Remaining product acceptance P0/P1 work remains open. This documentation-only checkpoint advances HEAD, so its own required CI must run; results from 729f0a8 are not silently transferred. Main unchanged; PR #3495 remains OPEN/DRAFT/UNMERGED; no run cancelled/stopped; merge/release NO-GO.


## نامزد اجرایی جاری — 2026-12-25
- کد جاری: `5470f99228aa493f004354bf224f06c0c85bf37e`.
- تصمیم مادر طراحی: DEC-027؛ سند `PRODUCT_UI_DESIGN_STANDARD.md`.
- A-42: APPROVED / IMPLEMENTATION IN PROGRESS / NOT VERIFIED.
- این SHA نامزد اجرایی است، نه نسخه انتشار. تمام گیت‌های exact-SHA باید روی HEAD نهایی پس از Checkpoint دوباره اجرا شوند.


## ادامه کار زنده — 2026-12-28 — DEC-029 / A-44

- مسیر واحد همچنان PR #3495 و شاخه recovery-02/main-based-integration است؛ هیچ شاخه یا PR موازی ساخته نشده است.
- DEC-029 الگوی State-Morphing Action Rows را تصویب و در TASK_DETAIL_INTERACTION_ARCHITECTURE.md ثبت کرده است.
- A-44 در ACCEPTANCE_MATRIX.md افزوده شده است.
- پیاده‌سازی فعلی در Action Row مشترک و صفحه Task Details انجام شده؛ تست‌های چرخه خالی/پر/پاک‌سازی، ویرایش یادآور بعدی و حفظ metadata تکرار اضافه شده‌اند.
- Checkpoint تفصیلی در انتهای DEFECT_REGISTER.md قرار دارد.
- وضعیت پیاده‌سازی: COMMITTED. وضعیت تأیید: NOT VERIFIED تا اجرای CI دقیق SHA و بازبینی واقعی Android.
- قبل از ادامه، HEAD زنده شاخه و وضعیت اجرای workflowها را دوباره از GitHub بخوان؛ PASS هیچ SHA قبلی به نامزد جدید منتقل نمی‌شود.
- Main تغییر نکرده است؛ Merge/Release همچنان NO-GO تا پذیرش همه گیت‌های P0/P1.
