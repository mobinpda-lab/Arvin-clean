> **اعلان حاکمیتی — 2026-12-06:** این سند برای تاریخچه/شواهد حفظ شده است. مرجع فعال اکنون [../governance/DEFECT_REGISTER.md](../governance/DEFECT_REGISTER.md) است. در هر تعارض، Control Plane جدید اولویت دارد. این Snapshot دفتر عیب فعال نیست.

---

# REV10 — LIVE CONSOLIDATION BLOCKERS
**Checkpoint:** 2026-11-17  
**Canonical PR:** #3495 / `recovery-02/main-based-integration`  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db`

## P0 — Exact-SHA acceptance
- The latest pre-documentation candidate SHA was `e0cf66d68776e913ab7e9c5236e2b184a5fbb70c`.
- Build, Device Smoke, COMMAND 20-E and Follow-up File Persistence were queued on that SHA at the last poll. A prior Follow-up File Persistence PASS on `2256ba8f7da806249fa6516c7afcca386430308b` does not transfer to the newer SHA.
- No final acceptance, merge, or release is authorized until the required checks complete on one exact candidate SHA.

## P0 — M2M migration and repository integration
- The approved Center↔Project and Project↔Category M2M design remains a product decision, not an accepted implementation.
- PR #3384 and #3463 are stacked on non-Main branches ultimately rooted in the very large PR #3052 chain. Their Build failures and incomplete exact-SHA acceptance prohibit direct merge.
- Full sequential Main-schema v7→v20 migration, real Store integration, relationship parity, failure recovery, and production Backup/Restore are not proven.
- Do not enable destructive migration or modify real user databases.

## P1 — Complete PR and branch inventory
- Live branch inventory returned 1,439 branch names. No branch was deleted in this audit pass.
- Full per-branch unique-commit and PR-association review remains incomplete. Do not infer that an old branch is empty or useless from its age or name.
- PR inventory and state reconciliation remain in progress; only PR #3495 is the approved development route.

## P1 — REV10 UI/UX implementation
- Current approved Home contract uses five quick-filter dimensions, including Center. The four-mode Home grouping proposal in PR #1901 is superseded and must not be copied back.
- PR #3470 contains a broad typography/UI pass but its Build has multiple failing test shards, including interaction and data assertions. Do not merge wholesale.
- Complete the five-filter Home implementation, Center-aware selectors, RTL validation, and the approved Vazirmatn weight contract through targeted changes on PR #3495.

## P1 — Person Directory
- PersonDirectory persistence, backup, and report filtering have partial Main implementation.
- A complete standalone Person Directory management UI and its acceptance tests remain unverified.

## P1 — Legacy Follow-up compatibility
- Current approved Product Decisions retain legacy Task fields such as followUpEnabled, followUpDate, and reminderDate for compatibility; retirement is not approved.
- PRs #3356, #3364 and #3366 contain diagnostics/proposals from the #3052 dependency chain. Do not port their semantic changes without an explicit decision and Main-based migration proof.
- Preserve explicit values and key-presence semantics; do not synthesize or discard historical metadata without a tested compatibility contract.

## P1 — Historical regression lane
- PR #1901 remains open as a historical regression source and is still referenced by release acceptance.
- Its checklist model test has been recovered into PR #3495. Its four-mode Home proposal is superseded by REV10; most model/store/UI code is older than Main. Close only after exact canonical regression evidence and release-gate reconciliation.
- Issue #2102 remains an open release-acceptance gate.

## P2 — Fully transferred test PRs
- Contributions from PRs #3341, #3348 and #3365 are represented in PR #3495, including file-backed SQL tests, Calendar interaction coverage, stable navigation keys, and exact-head Device Smoke checkout.
- Close these source PRs only after Build and Device Smoke pass on the final canonical SHA.

## P2 — Documentation and automation
- Root AI-agent files and CODEOWNERS are now thin adapters/protections; the eight continuity documents remain the only active authority.
- The canonical branch has 9 workflows versus 23 on Main. Until PR #3495 is merged with owner approval, Main still has the old automation enabled.
- Historical release artifacts are preserved; no stale-release deletion is authorized.

---

## COMMAND 07-A.2.81 — active blocker reconciliation — 2026-11-14

- **P0 — Exact-SHA acceptance pending:** source SHA before this documentation sync was `444c8ae6dfe640ee47d254ccc08990fac47b5e5e`; this documentation commit changes HEAD. Poll the new live branch SHA and rerun all required workflows. Prior results are not transferable.
- **P0 — Historical parity correction pending verification:** production migration now preserves metadata identity for every Follow-up row; parity assertion maps legacy `date_time` to canonical `completed_at`. Commits: `9bd415e`, `435ee4e`.
- **P0 — Task FK fixture correction pending verification:** test now expects custom `custom_refs` plus the three v20 Task links. Commit: `aca9f44`.
- **P1 — Legacy test fixture corrections pending verification:** v15 Reminder and v11 Task Template fixtures now open at their legacy schema versions before creating historical tables. Commits: `8f73900`, `444c8ae`.
- **P0 — Inherited regression baseline:** Build run `43575749904` on exact PR base `310c0e20...` had 41 failing labels. The same 41 labels reappeared on `b3d6fc4`; five additional failures introduced by the SQLite test/migration wave were identified and corrected. The inherited 41 remain unresolved blockers and must not be hidden, skipped or weakened.
- **P0 — Device Smoke:** run `43589784304` was queued; none of the seven scenarios is accepted. A fresh seven-scenario run is required on the final candidate SHA.
- **P1 — Product Backup/Restore:** physical SQLite copy/restore test and production product backup integration are distinct acceptance levels. Product-level JSON-oriented path has not been migrated/accepted for v20.
- **P1 — PR documentation consolidation:** PR #3448 is divergent from PR #3463's base (2,418 ahead / 98 behind). The M2M ADR is byte-identical; seven overlapping canonical docs differ. Reconcile by content, not blind cherry-pick.
- **Governance:** Main remains read-only; no merge, release, deployment, branch deletion, NIRA change or history rewrite.

Historical run detail and exact job IDs are recorded in CURRENT_STATE.md and IMPLEMENTATION_LOG.md.


## 2026-11-14 — COMMAND 07-A.2.80-D active blockers

| ID | Priority | Status | Required action |
|---|---|---|---|
| SQLITE-80D-01 | P0 | BLOCKED | Run Build, Analyze, SQLite v20 acceptance, Follow-up Persistence, Snapshot and Device Smoke on the final exact PR #3463 SHA. |
| SQLITE-80D-02 | P0 | BLOCKED | Prove full v19 source/destination parity for Center, Project, Task, Tags, Person, Follow-up, Reminder, metadata, NULL/FALSE/TRUE and invalid/ambiguous references. |
| SQLITE-80D-03 | P0 | BLOCKED | Execute all seven failure-injection stages through real Drift beforeOpen; prove rollback or committed-marker recovery and retry idempotency. |
| SQLITE-80D-04 | P0 | BLOCKED | Execute physical SQLite backup from migrated v20 into a distinct file; reopen and verify schema, joins, entities, history and FK integrity. |
| SQLITE-80D-05 | P0 | BLOCKED | CenterStore.delete counts `projects.center_id`; ProjectStore still loads/saves one `centerId`, omits both join tables, and `DELETE FROM projects` conflicts with `center_projects` RESTRICT FKs; TaskStore does not write the new Task hierarchy columns; Category CRUD still uses `taxonomy_categories`/Task text. Replace these paths with canonical transactional M2M-aware repositories and parity tests. |
| SQLITE-80D-06 | P1 | NEEDS BASELINE COMPARISON | Two Notebook test failures appeared in Build on SHA 035721a. Notebook files were not part of PR #3463; compare exact base SHA before assigning ownership or changing unrelated code. |
| SQLITE-80D-07 | P1 | BLOCKED | Update Home, Calendar and Reports selectors/filters to query M2M relationships without assuming single parents. |
| SQLITE-80D-08 | P1 | BLOCKED | Search, Entity Management and production Backup/Restore do not yet prove preservation of both join relations; current product backup path is JSON-oriented. Keep D04 physical SQLite test separate from production backup integration. |

The superseded single-parent candidate implementation and its tests were removed from this execution branch and replaced with canonical M2M tests. This is architecture supersession, not permission to skip valid acceptance scenarios.

---

# REV8 Open Issues — current exact-head register

Snapshot: 2026-11-10
Working SHA before audit commit: 9846f10850031c63964fdc81ae0ab1cdb3028517
Release: BLOCKED — RELEASE: NO-GO

| ID | Severity | Status | Evidence / next action |
|---|---|---|---|
| REV8-001 | P0 | BLOCKED | Build 42795405617 failed 78 distinct test labels across six shards. Fix root causes; no test deletion/skip/weakening. |
| REV8-002 | P0 | BLOCKED | Device Smoke 42795405388 is PENDING; no physical-device acceptance. Complete all lanes on exact candidate SHA. |
| REV8-003 | P0 | BLOCKED | Four-state Reminder requirement lacks state names/transitions in TaskReminder. Obtain explicit Mobin definition before code. |
| REV8-004 | P0 | PARTIAL | Auto-Save approved (ARVIN-DEC-2026-11-10-001), but all-field/navigation durability acceptance is incomplete. |
| REV8-005 | P1 | BLOCKED | Home five-filter, OR/AND, sorting, Focus Today and Quick Capture failures; repair implementation and regression tests. |
| REV8-006 | P1 | PARTIAL | Notebook hard-delete/unlink preservation and first-save title behavior are not fully verified. |
| REV8-007 | P1 | PARTIAL | Template Deep Clone lacks proven due-date base and center/project/people assignment parity. |
| REV8-008 | P1 | PARTIAL | Recurrence/occurrence/checklist history exists but current tests fail and full persistence proof is incomplete. |
| REV8-009 | P1 | PARTIAL | Calendar Provider passed on current SHA; Device Smoke pending; physical acceptance missing. |
| REV8-010 | P1 | NOT VERIFIED | Backup/Restore and all Drift v16 migration paths not verified against a real historical DB/backup set. |
| REV8-011 | P1 | NOT VERIFIED | Local P2P/Cloud Sync end-to-end evidence not established. |
| REV8-012 | P1 | NEEDS REVIEW | 35 duplicate branch-head groups (109 refs); no deletion without explicit approval. |
| REV8-013 | P1 | NEEDS REVIEW | 99 open PRs not updated since 2026-11-01; review individually; no automatic closure. |
| REV8-014 | P1 | NEEDS REVIEW | NIRA Queue Scheduler failure 42777810609; error reporting fails on issue #162 (>2,500 comments), potentially masking dispatch error. |
| REV8-015 | P1 | NEEDS REVIEW | NIRA state-sync PR churn: 292 of 381 closed PRs share same title/branch; 289 unmerged. Repair idempotency in separate authorized technical wave. |
| REV8-016 | P2 | NEEDS REVIEW | Generic lib/core/storage/task_store.dart appears test-only; verify references before any code cleanup. |
| REV8-017 | P2 | NEEDS REVIEW | TaskDetailPage.onEdit callback is declared/passed but no page-body invocation found; verify before cleanup. |
| REV8-018 | P2 | NEEDS REVIEW | 226 docs outside canonical continuity were not fully link-checked; mark old docs historical and continue inventory. |
| REV8-019 | P2 | NEEDS REVIEW | Working branch is unprotected; only Main is protected in observed branch API. Review policy; do not alter ruleset without authorization. |

---

## Historical issue snapshot (preserved)

# Open Issues and Blockers
Snapshot: 1405/08/13 — 2026-11-04 12:53 Asia/Tehran. Recheck live GitHub before acting.

| Item | Status | Evidence / next action |
|---|---|---|
| Build / test evidence on current HEAD 33f9489 | VERIFIED | Run 41805555476 SUCCESS; Analyze and six shards pass. APK matrix skipped under Draft guard. |
| Calendar Provider on current HEAD | BLOCKED | Run 41805555462 failed to start Dart Development Service; zero tests executed. Diagnose runner/emulator/DDS startup, then rerun unchanged acceptance test on a new exact SHA. |
| Seven-lane Device Smoke on source baseline 33f9489 | BLOCKED | Run 41805555579 is now CANCELLED. Preparation, Boot, Navigation and Quick Capture succeeded; four acceptance lanes were cancelled. A fresh complete seven-lane run is required on the current candidate SHA. |
| Current-SHA Review APK | NOT VERIFIED | Run 41805393577 was cancelled on older SHA b85ed7b. Obtain a current-SHA review artifact only through the approved Draft workflow. |
| Quick Capture feedback acceptance | BLOCKED | Owner must decide one versus two visible feedback presentations. Preserve test and current behavior until then. |
| Full Report Center filter coverage on current HEAD | NOT VERIFIED | Earlier tests/screenshots passed on 9b52d43. Re-run on current candidate and capture a fresh screenshot; existing images do not prove every lower filter or combination. |
| Full hierarchy consistency across app | IN_PROGRESS | Hierarchy is approved; evidence currently proves only selected report controls, not every page/data path. |
| Calendar external-provider full lifecycle / physical-device acceptance | NOT VERIFIED | CI Provider CRUD on older SHA is not proof of full production calendar ownership or whole-calendar deletion behavior. Current HEAD Provider run did not execute tests. |
| Legacy schema/data migration safety | BLOCKED | Do not remove legacy fields or perform destructive DDL until real user DB contents, backup and a backward-compatible conversion plan are inspected. |
| Local P2P implementation and security | PROPOSED / NOT VERIFIED | No pairing/conflict implementation acceptance. QR/PIN, LWW and tombstones require security review and owner approval. |
| Local working tree status | NOT VERIFIED | GitHub API exposes committed branch state, not the operator's local uncommitted files. |

## Governance dependencies
- Governing product/release issues: #823 and #2102; confirm their live state before closing any gate.
- PR #3052 remains OPEN / DRAFT / UNMERGED.
- main must remain unchanged; no merge or release.


## 2026-11-04 — Task Details visual acceptance blocked
| Item | Status | Evidence / next action |
|---|---|---|
| Exact-HEAD Task Details source audit (940b22f4) | VERIFIED | TaskDetailPage, entry route and Task model re-read on current PR HEAD; see docs/audit/ARVIN_TASK_DETAILS_REFERENCE_COMPARISON_2026-11-04.md. |
| Two named UI screenshots | BLOCKED / NOT AVAILABLE | Current conversation file search returned no files; Library search did not find either filename. Reattach both images before visual comparison or design changes. |
| Task Details duplicate metadata cleanup | PROPOSED / NOT APPROVED | Code confirms repeated due date, priority, category/tags. Decide final grouping from reference image and owner approval; do not guess. |
| Assignee display | NOT SUPPORTED BY CURRENT TASK MODEL | Task.people is related people; no dedicated assignee field found. Do not infer assignment. |
| Task Details screenshot/golden acceptance | NOT VERIFIED | Add RTL screenshot/golden after reference viewport is available; retain existing widget assertions. |
| Build exact HEAD 940b22f4 | VERIFIED | Run 41819344155 SUCCESS; Analyze + six shards SUCCESS. |
| Device Smoke exact HEAD 940b22f4 | IN PROGRESS | Run 41819344258: Boot/Navigation success; Quick Capture/Calendar in progress; remaining three lanes queued at last poll. Require all seven terminal successes. |
| Calendar Provider exact HEAD 940b22f4 | IN PROGRESS | Run 41819344729 in progress at last poll. |
| Follow-up Persistence exact HEAD 940b22f4 | VERIFIED | Run 41819344361 SUCCESS. |
| Review APK exact HEAD 940b22f4 | VERIFIED — REVIEW ONLY | Artifact 13316861010; not a release APK. |


## Task Details reference implementation checkpoint — 2026-11-04
### Done (implementation; acceptance still pending)
- [x] Refactored Task Details layout into compact summary, independent description, ordered metadata, conditional template source and one due-date card.
- [x] Consolidated status and priority into the summary and removed P1–P4 code labels from this screen.
- [x] Preserved existing reminder, checklist, follow-up, recurrence, calendar, clone, report, edit, delete and complete/reopen entry points.
- [x] Increased scroll bottom inset for fixed bottom actions; related people remain distinct from assignee.
- [x] Added focused widget contracts for RTL order, due-date non-duplication, related people and bottom action visibility.
### Proposed / pending
- [ ] Generate and attach an actual screenshot of the revised Task Details page from a built app/emulator.
- [ ] Add a golden baseline only after a real reviewed rendering is generated; do not synthesize or claim a golden from the reference image.
### Blocked / NOT VERIFIED
- [ ] Pixel comparison against installed-app screenshot; installed-app image file is not available in the execution environment.
- [ ] Actual revised-page screenshot and visual acceptance by product owner.
- [ ] Final exact-SHA Build, all seven Device Smoke lanes, Calendar Provider, Follow-up Persistence and review APK results.
- [ ] Execution-time display: canonical Task model currently has no execution-time field; UI displays “زمان اجرا: ثبت نشده”. Do not infer it from createdAt.
- [ ] Independent assignee display: canonical Task model has no assignee/responsible field; Task.people must remain “افراد مرتبط”.


## 2026-11-04 — Exact-SHA CI failure and review APK evidence (a85145de7be4b0d23854e320885f665d50eb35cc)
- Build run 41823721080: FAILURE. Analyze failed at lib/task_detail_page.dart:1158:30 with unnecessary_string_interpolations. APK matrix was SKIPPED by the Draft guard.
- Test shards: test-4 SUCCESS; test-0, test-1, test-2, test-3 and test-5 FAILURE. Do not report the suite as passing.
- Task Details evidence from task_detail_master_screen_test.dart: PASS — clone action invokes canonical handler; title and multiline description save inline; summary/metadata/due date appear once in RTL order; related people are not presented as assignees and bottom content remains clear.
- Task Details failures: independent Reminder toggle could not find key task-detail-reminder-reminder-toggle-1 (line 83); ordinary-task smart visibility could not find task-detail-add-reminder (line 110); rich-section visibility could not find task-detail-independent-reminders (line 163). Related checklist failures: task_detail_checklist_flow_test could not find task-detail-checklist (line 29), and task_detail_checklist_crud_test could not find task-detail-add-checklist (line 72). These are real assertion/finder failures, not skipped tests.
- Related Task Details flow failures: add Follow-up key task-detail-add-followup absent (task_detail_followup_flow_test lines 58 and 193); existing FollowUp edit path raised StateError: No element in ensureVisible at line 252; Today action vertical-order assertion expected >520.5 but observed 478.0 (line 403; same 478.0 vs >520.5 in task_detail_due_date_action_test line 62).
- Calendar Provider run 41823721063: SUCCESS; artifact 13318164013.
- Draft Review APK run 41823721031: SUCCESS; artifact 13317704369, 38,206,200 bytes ZIP. Extracted review APK: 76,806,159 bytes, SHA-256 f3f3efdf74bff2b239f24145c69bbd98fbcf2ac0e2f3bb043e70c6f8d9dcea57. Manifest: applicationId com.example.arvin.staging, android_debuggable=false, v2/v3 signature verified, ephemeral test-only signing key, publishable=false, release_created=false. Review/install testing only; not a production/release APK.
- Device Smoke run 41823721013: still incomplete at last poll. Boot, Navigation, Quick Capture and Task Lifecycle SUCCESS; Reminder/Vazirmatn and Calendar Segmented View IN_PROGRESS; Follow-up Persistence QUEUED. No seven-lane PASS.
- No tests/assertions were modified, removed, weakened, skipped or bypassed during this audit. No timeout workaround was applied. PR #3052 remains OPEN / DRAFT / UNMERGED; main untouched; release remains BLOCKED — RELEASE: NO-GO.


## Remaining after Task Details regression repair attempt
- [ ] Exact-SHA Build must prove flutter analyze exit 0 and all six test shards successful.
- [ ] Exact-SHA Device Smoke must complete all seven lanes successfully; prior cancelled/partial results do not count.
- [ ] Exact-SHA Calendar Provider and Follow-up Persistence must be terminal SUCCESS.
- [ ] Actual revised Task Details screenshot and owner visual approval remain NOT VERIFIED; no pixel Golden claim without an actual rendering and approved baseline.
- [ ] Execution-time and independent-assignee model concepts remain unresolved; do not infer either from unrelated fields or Task.people.


## ممیزی زنده CI — ۱۴۰۵/۰۸/۱۳ (2026-11-04)

- SHA ممیزی: `3f849eefed2afe08c3d3662cf66d9c488388e737`؛ شاخه مجاز PR #3052.
- Build & Analyze [41852047631](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/41852047631): Analyze PASS و شش شارد test-0 تا test-5 همگی PASS؛ test-3 نیز PASS. فقط برای همین SHA معتبر است.
- Follow-up file-backed SQLite [41852047684](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/41852047684): PASS، شامل persistence و close/reopen diagnostic.
- Device Smoke [41852048093](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/41852048093): Preparation PASS؛ Boot و Navigation در حال اجرا؛ Quick Capture، Reminder/Vazirmatn، Follow-up Persistence، Calendar Segmented View و Task Lifecycle در صف. هفت سناریو تکمیل نشده؛ نتیجه نهایی NOT VERIFIED.
- Calendar Provider [41852047809](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/41852047809): اجرای instrumentation/provider acceptance در حال انجام؛ نتیجه NOT VERIFIED.
- Review APK [41852047701](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/41852047701): ساخت staging APK در حال انجام؛ Artifact هنوز موجود نیست، پس لینک دانلود/تأیید APK NOT VERIFIED.
- اصلاح test-3 در این SHA: scrollUntilVisible قبل از pumpAndSettle و assertion اجرا می‌شود؛ Finder و assertion حفظ شده و تست تضعیف نشده است.
- PR #3052 هنگام ممیزی OPEN / DRAFT / UNMERGED؛ main تغییر نکرد؛ Vazirmatn و فیلدهای canonical Task حفظ؛ Release: BLOCKED — RELEASE: NO-GO.
- این snapshot فقط وضعیت runهای SHA ممیزی‌شده را ثبت می‌کند؛ commit مستندات SHA تازه‌ای می‌سازد و PASSهای قبلی را به SHA تازه منتقل نمی‌کند.

## R6 — exact-SHA review APK and live smoke checkpoint (2026-11-04; source SHA: 1815ef72864f3e792661eee08cc932b29ff94c88)
- Review Staging APK run [41874160600](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/41874160600) completed SUCCESS on the exact source SHA. Artifact [13345822544](https://api.github.com/repos/mobinpda-lab/Arvin-clean/actions/artifacts/13345822544/zip), name `arvin-review-staging-apk-1815ef72864f3e792661eee08cc932b29ff94c88`, ZIP size 38,211,551 bytes, SHA-256 `0821c0b1749e5e852d68283eb5c4181bbb15877f9c701954f56e18db685a5ab1`, expires 2026-11-11 17:12:04 UTC. Direct ZIP: https://api.github.com/repos/mobinpda-lab/Arvin-clean/actions/artifacts/13345822544/zip
- Extracted APK: `Arvin-review-staging-1815ef72864f3e792661eee08cc932b29ff94c88.apk`, 76,822,515 bytes, SHA-256 `24295b19eea0300623167fbe400320a961feefbc3e6045e1015c43560a306e75`; application ID `com.example.arvin.staging`; `android_debuggable=false`; APK Signature v2/v3 verified. Signer certificate SHA-256 `f3c4ffe277b87daa789596ae3275fc8d9d59fc1d1236b83a7fa1190cb7a3d37b`. Ephemeral review-only test key; `publishable=false`, `release_created=false`. This artifact is for private review/install testing only, not production or release acceptance.
- Build #9553 run [41874160729](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/41874160729): Analyze and all six test shards (0–5) SUCCESS on the exact SHA. Draft-guarded ordinary APK matrix job was SKIPPED as expected; this is not the Review Staging APK job.
- Device Smoke #6800 run [41874160773](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/41874160773): matrix preparation SUCCESS. At the latest job-level poll: Boot IN_PROGRESS; Navigation IN_PROGRESS; Quick Capture QUEUED; Follow-up Persistence QUEUED; Task Lifecycle QUEUED; Calendar Segmented View QUEUED; Reminder/Vazirmatn QUEUED. Screenshot/evidence upload steps had not started. Seven-lane acceptance is NOT VERIFIED. The run-level API status was reported as queued while two lane jobs were already in progress; job-level states are recorded above.
- Calendar Provider Acceptance #1698 run [41874160623](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/41874160623): exact-SHA checkout and setup succeeded; real Provider instrumentation/acceptance step remained IN_PROGRESS; evidence publication pending. Final acceptance NOT VERIFIED.
- Repository cleanup audit on the same source SHA: complete recursive tree (790 entries, not truncated); no tracked APK/AAB, generated build/output/cache/temp directories, or safe deletion candidates found. No cleanup deletion or cleanup commit was made.
- PR #3052 remains OPEN / DRAFT / UNMERGED with head `1815ef72864f3e792661eee08cc932b29ff94c88`; branch is unchanged at this checkpoint. `main` remains `45e4202b03a434459e4c021a04efa7e8396359db`. No code changes, merge, release, or publication were made.
- **BLOCKED — RELEASE: NO-GO.** Physical tablet installation/behavior, seven-lane Device Smoke, Calendar Provider terminal result, and product-owner release acceptance remain separate gates. This evidence applies only to source SHA `1815ef72864f3e792661eee08cc932b29ff94c88`; any documentation commit creates a new HEAD and does not inherit these exact-SHA CI results.


## Backlog — تایپوگرافی برداری و بیلد پایدار (P0)
- [ ] حذف استثناهای serif/Naskh و هرگونه فونت ثانویه؛ تثبیت Vazirmatn به‌عنوان تنها فونت متنی.
- [ ] دریافت مرجع تصویری تأییدشده و ساخت SVG path-based بسم‌الله مطابق آن.
- [ ] ساخت SVG path-based دعای تفویض با نسخ اصیل و اعراب‌گذاری صحیح.
- [ ] افزودن semantics/accessibility labels و تست اندازه، تم روشن/تاریک و RTL.
- [ ] تست رندر در رزولوشن‌های گوشی و تبلت، overflow و عملکرد.
- [ ] رفع شکست‌های Analyze/Test/Visual از exact-head CI و اجرای مجدد همه تست‌ها بدون کاهش پوشش.
- [ ] اجرای Build APK و Device Smoke هفت‌مسیره روی یک SHA واحد و ثبت artifact/checksum.
- [ ] حفظ PR #3052 به‌صورت OPEN/DRAFT/UNMERGED؛ main بدون تغییر؛ Release NO-GO تا پذیرش نهایی.


## AIPOS v1.0 live blockers — 2026-11-05
- P0: approved calligraphy reference images not found in accessible records; both SVG files are absent. Exact matching artwork is BLOCKED pending reference.
- P0: replace the two sacred phrase Text widgets with path-only SVG assets and accessible single-announcement semantics; not yet verified.
- P1: Build/Analyze run 42090629467 pending; Analyze and full flutter test NOT VERIFIED.
- P1: Device Smoke run 42090629594 preparation passed; boot/navigation in progress, other lanes queued.
- P1: Calendar Provider 42090629465 in progress; Follow-up persistence 42090629520 success.
- P1: Draft Review APK 42090629583 in progress; artifact not yet verified.
- No test may be deleted, skipped, weakened or bypassed. Release remains BLOCKED — RELEASE: NO-GO.


## Live open items — ۱۴۰۵/۰۸/۱۵ — ۱۰:۰۱ (Asia/Tehran) / 2026-11-06
| Item | Status | Evidence / next action |
|---|---|---|
| Device Smoke Boot and Navigation lanes | BLOCKED / INCOMPLETE | Run `42169009238`: both jobs ended CANCELLED; inspect job logs/cancellation cause and obtain complete lane execution on a fresh exact SHA. Do not mark as skipped or passed. |
| Device Smoke Calendar Segmented View | IN_PROGRESS | Same run `42169009238`; wait for terminal result and inspect artifact. A still-running lane does not make the whole workflow complete. |
| Quick Capture empty-title feedback | IMPLEMENTED / VERIFICATION PENDING | Inline error + floating SnackBar exist; original test asserts both. Run is green for the Quick Capture Smoke lane, but retain as open until the focused test and full Smoke gate are confirmed on the final post-commit SHA. |
| Report completed Follow-ups placement | IMPLEMENTED | Separate top-level action absent; report type is in unified filter sheet; widget test asserts both. Fresh post-commit exact-SHA test evidence is still required. |
| Navigation test-driver timing/interruption | OPEN / ROOT CAUSE NOT VERIFIED | Inspect navigation lane logs, emulator readiness, driver waits and app transitions. Do not add artificial timeout, skip, retry masking, or weakened assertions. |
| Local working tree and local test run | NOT VERIFIED | Remote GitHub audit cannot report a workstation's uncommitted state or claim locally executed tests. |

All tests and assertions remain protected: no deletion, skip, weakening, or fabricated timeout is authorized.


## Device Smoke and canonical product gaps — 2026-11-06 (۱۴۰۵/۰۸/۱۵)

### Device Smoke run 42175115690
- **BLOCKED / INCOMPLETE:** exact checkout SHA `49401bd4fcfa5622282d0fd80ec607d12daf467a`.
- Preparation SUCCESS; Boot and Navigation IN_PROGRESS; Calendar Segmented View, Quick Capture, Task Lifecycle, Reminder/Vazirmatn and Follow-up Persistence QUEUED at the latest job-level poll.
- No final lane conclusions and no uploaded artifacts. Boot/Navigation log download returned 404; root cause and test outcome NOT VERIFIED.
- Next action: continue polling the same run; collect each lane's terminal conclusion and screenshot/artifact evidence. Do not cancel, rerun, skip, or mark incomplete lanes as PASS.

### Product deviations requiring a future implementation/verification slice
1. **Quick Capture:** remove the description field from the quick form while preserving description entry in the full form. Existing source still renders the description field; the quick-capture test currently asserts its presence.
2. **Reports filters:** implement the visible RTL five-filter row in the Reports page, in the canonical order Time → Center → Project → Category → Tag; no «همه» chip.
3. **Calendar triple date:** show Jalali, Gregorian and Hijri lunar dates according to the approved calendar specification.
4. **Calendar swipe/export:** retain period navigation only where intended; implement and verify the approved swipe-to-phone-calendar transfer behavior without duplicate events or data loss.
5. **Tafweez exact phrase:** align SVG semantics/accessible label and any visible text with exact owner wording «وَأُفَوِّضُ أَمْرِي إِلَى اللَّهِ»; inspect artwork/diacritics visually before acceptance.
6. **Physical-device typography:** verify Vazirmatn and both sacred SVGs on the target Android device in light/dark themes, RTL and supported text scales. Source configuration alone is insufficient.

- These are open findings from source/spec audit; they are not claimed as Device Smoke failures. Add focused tests and exact-SHA evidence after owner-approved implementation.
- Governance: PR #3052 OPEN / DRAFT / UNMERGED; main untouched; **BLOCKED — RELEASE: NO-GO**.


## Device Smoke subsequent poll — 2026-11-06 (۱۴۰۵/۰۸/۱۵)
- A later GitHub job poll supersedes the earlier QUEUED snapshot in this document. Run `42175115690` remains on exact SHA `49401bd4fcfa5622282d0fd80ec607d12daf467a`; run-level status is `in_progress`, conclusion null.
- Preparation: SUCCESS. Boot: IN_PROGRESS. Navigation: IN_PROGRESS. Reminder/Vazirmatn: CANCELLED. Task Lifecycle: CANCELLED. Calendar Segmented View: CANCELLED. Quick Capture: CANCELLED. Follow-up Persistence: CANCELLED.
- Thus 0/7 product lanes have a terminal PASS; 5/7 are CANCELLED and 2/7 remain IN_PROGRESS. This is an incomplete/blocked run, not a seven-scenario success. Cancelled jobs expose no step summaries in the available endpoint; root cause NOT VERIFIED.
- Artifact list remains empty. Boot and Navigation are still inside the canonical smoke execution step; screenshot uploads remain pending. No final screenshot or device proof is available.
- Do not cancel or retry the two active jobs solely to manufacture a green matrix. Wait for their terminal results, then investigate cancelled lanes from available workflow/job diagnostics. No acceptance claim is permitted meanwhile.
- The documentation branch HEAD has advanced to include this note; the run is still bound to the pre-documentation code SHA above. PR #3052 remains OPEN / DRAFT / UNMERGED; main remains `45e4202b03a434459e4c021a04efa7e8396359db`; release remains **BLOCKED — RELEASE: NO-GO**.


## Device Smoke terminal result — 2026-11-06 (۱۴۰۵/۰۸/۱۵)
- Final poll of run [42175115690](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/42175115690): `status=completed`, `conclusion=cancelled`, checkout SHA `49401bd4fcfa5622282d0fd80ec607d12daf467a`.
- Preparation job SUCCESS. All seven product lanes ended CANCELLED: Boot, Navigation, Calendar Segmented View, Quick Capture, Task Lifecycle, Reminder/Vazirmatn and Follow-up Persistence. Final acceptance: **0/7 PASS; 7/7 CANCELLED; Device Smoke FAILS THE COMPLETION GATE / NOT ACCEPTED**. Cancellation is not evidence that product behavior failed; it is evidence that the scenarios did not complete.
- Artifact endpoint returned an empty list; no screenshot/device evidence was uploaded. Job-step summaries for cancelled lanes were empty. Earlier log retrieval attempts returned 404; cancellation initiator/root cause is **NOT VERIFIED** from the available evidence.
- Do not relabel cancelled lanes as skipped/pass, and do not infer a device test failure from cancellation alone. A fresh authorized run is required after investigating why this run was cancelled; preserve all tests/assertions and do not add timeout/skip/retry masking.
- Run is pinned to code SHA `49401bd4fcfa5622282d0fd80ec607d12daf467a`. Continuity docs were subsequently synchronized on the authorized branch; those documentation commits do not retroactively change the run's checkout SHA or make its result apply to the new HEAD.
- PR #3052 remains OPEN / DRAFT / UNMERGED. Main remains `45e4202b03a434459e4c021a04efa7e8396359db`. Release remains **BLOCKED — RELEASE: NO-GO**.


---

## ابلاغ Master و وضعیت اجرایی — ARVIN-DIR-1405/08/16-02-MASTER
**ثبت: ۱۴۰۵/۰۸/۱۶ | شاخه مجاز PR #3052**

- PRODUCT FIRST: نقص محصول در کد محصول رفع می‌شود؛ هیچ آزمونی حذف، Skip یا تضعیف نمی‌شود. اصلاح Finder فقط برای قرارداد واقعاً منسوخ و با حفظ پوشش رفتاری مجاز است.
- فونت یگانه رابط: **Vazirmatn**؛ بررسی `pubspec.yaml`، `lib/theme/app_fonts.dart` و `lib/theme/font_registry.dart` فقط همین خانواده را نشان می‌دهد.
- تم روشن فیروزه‌ای: Primary `#078B91`، Header `#066F75`، Soft `#DDF7F5`، Background `#F0FAF9`، Border `#D9ECEA`. رنگ‌های خطا/اولویت و وضعیت برای معنای وضعیت حفظ می‌شوند.
- SVG بسم‌الله با عرض نمایشی `210dp` حفظ شده؛ آزمون عرض ۲۱۰dp اضافه شده است.
- ترتیب فیلترهای Home: زمان ← مرکز ← پروژه ← دسته ← برچسب؛ مرتب‌سازی جدا و پس از پنج فیلتر است؛ Wrap راست‌به‌چپ و بدون پیمایش افقی.
- «پیگیری‌های انجام‌شده» فقط از بخش «نوع گزارش» در پنل فیلترها انتخاب می‌شود؛ دکمهٔ بالای صفحه وجود ندارد و آزمون آن را کنترل می‌کند.
- Calendar: محتوای سلول ماه درون سلول مقیاس می‌شود و هدف لمس حداقل ۴۸dp حفظ می‌شود؛ ارتفاع اضافهٔ نمای هفتگی کاهش یافته است.
- Task Editor و Quick Capture برای ۳۶۰/۳۹۰/۴۱۲dp، کیبورد باز/بسته و متن بزرگ پوشش آزمون دارند؛ کنترل‌های اولویت Quick Add حداقل ۴۸dp هستند.
- ایجاد مرکز/دسته/برچسب در Quick Capture دیگر کنترل متن موقت را پیش از پایان انیمیشن Sheet آزاد نمی‌کند؛ Sheetها قابل پیمایش‌اند.
- کامیت‌های کد/آزمون: `9de8f221`, `7125e828`, `895c7ad`, `21606a9`, `9946f15`, `4a64d50`, `4f65800`.
- Build روی SHA قبلی `21606a9f3050337d57c0ada2ca4c14c2febe907f` به‌علت توکن تعریف‌نشدهٔ `ArvinTheme.primarySoft` در Analyze/Visual و شاردها شکست کامپایل داشت؛ Follow-up Persistence run `42339727992` نیز به همان علت شکست خورد. توکن مرکزی در commit `4a64d50` تعریف شد؛ نتایج SHA قدیمی به SHA جدید منتقل نمی‌شوند.
- آخرین کد/آزمون پیش از این ثبت: `4f65800612bd0cce95448f39eee67d683e0e6504`. اجرای اختصاصی این SHA هنوز در فهرست GitHub ظاهر نشده؛ هیچ PASS برای آن ادعا نمی‌شود.
- فایل مستقل Master در پیوست‌های این گفتگو یا جست‌وجوی Library پیدا نشد؛ این یادداشت بر متن ابلاغ‌شده در گفتگو متکی است، نه بر ادعای مطالعهٔ فایل پیوست‌نشده.
- PR #3052 باید OPEN / DRAFT / UNMERGED بماند؛ `main` بدون تغییر؛ Merge و انتشار ممنوع. Device Smoke و پذیرش نصب واقعی هنوز مانع‌اند.
- **BLOCKED — RELEASE: NO-GO** تا Build، تمام شاردها، Provider، Persistence، Device Smoke و پذیرش گوشی واقعی روی یک SHA واحد PASS شوند.


## پیوست اصلاحیه Master — ۱۴۰۵/۰۸/۱۶

- کامیت تکمیلی محصول پس از ثبت قبلی: `f255dfdf9e25a600886c5ff07b990f20c3fa6475`.
- سطح خالی کارت‌های فیلتر و لهجهٔ سربرگ پنل فیلتر نیز به توکن فیروزه‌ای/سطح خنثی مشترک منتقل شد؛ رنگ‌های برند غیر فیروزه‌ای در کنترل‌های فیلتر باقی نماند.
- آخرین کد پیش از این به‌روزرسانی اسناد: `f255dfdf9e25a600886c5ff07b990f20c3fa6475`. نتیجهٔ CI این SHA تا لحظهٔ ثبت این پیوست هنوز قابل تأیید نیست؛ PASS از SHAهای قبلی به آن منتقل نمی‌شود.
- PR #3052 OPEN / DRAFT / UNMERGED؛ main بدون تغییر؛ بدون Merge/انتشار؛ **BLOCKED — RELEASE: NO-GO**.


## 2026-11-07 — ادامه اصلاح تجربه کاربری تم و کنترل‌های زمان (شواهد پذیرش در انتظار)

**Source checkpoint before documentation sync:** `9e66820d161131b947bcc91cf333b3acf426a51c`  
**Branch:** `fix/recovery-calendar-device-smoke-2026-10-31` · **PR #3052:** OPEN / DRAFT / UNMERGED  
**Release:** BLOCKED — RELEASE: NO-GO

### تغییرات ثبت‌شده
- پالت انتخابی کاربر در `AppThemeManager` بدون تغییر باقی مانده است: گزینه ۸ و پیش‌فرض `#3A86EF`. توکن‌های پایهٔ فیروزه‌ای رابط (`#078B91`، `#066F75`، `#DDF7F5`) از رنگ انتخابی کاربر جدا شده‌اند؛ این کار پیش‌فرض پالت را تغییر نمی‌دهد و سطوح روشن/فیروزه‌ای را از accent انتخابی مستقل نگه می‌دارد. Source: `lib/core/theme/arvin_theme.dart`، commit `a58098c0a6a6afcc55ec194a751961fd1bad9848`.
- رنگ زندهٔ Theme به Home filter pill/card/chip و sheet، پوستهٔ Home، دکمهٔ افزودن، انتخاب‌گرهای taxonomy، Quick Capture، Task Details و کنترل‌های Report Center متصل شد. Source commits: `93d4cf75`, `a133fa8a`, `1e9db5fe`, `f7f3ceca`, `901078af`, `7932da2e`, `2261d28d`, `a2d54f27`, `fb47dfba`, `62b82598`, `89e7e914`, `01caa0d4`, `561a8b2e`, `dd968b25`, `9e66820d`.
- ترتیب پنج فیلتر Home در ردیف RTL از راست به چپ به زمان، مرکز، پروژه، دسته و برچسب تنظیم شد و کل ردیف کلید آزمون پایدار گرفت. Source: `lib/main.dart`, commit `dffefdd1bd0e32e1405f3c7a95fa405263eafd3d`.
- کنترل موعد Task Editor و Quick Capture از فهرست میانی انتخاب‌ها خارج شد: لمس کنترل مستقیماً تقویم شمسی را باز می‌کند و پس از تأیید تاریخ، ساعت‌گرد باز می‌شود. انتخاب «بدون ساعت» همچنان فقط داخل ساعت‌گرد است؛ لغو انتخاب ساعت، تاریخ نیمه‌کاره را ثبت نمی‌کند. Source commits: Task Editor `5650c5e152465c6df557739a130c42a887f5eb6d`، Quick Capture `65c319f2cf265dc4e6a06d88fa97ed18b0a5b198`.
- رنگ برند Task Details و Task Editor به Theme زنده متصل شد. Source commits: `6cff0d92`, `aff66d4e`.
- آزمون Home برای ردیف پنج‌فیلتر از انتظار Wrap قدیمی به قرارداد تک‌ردیفهٔ بدون پیمایش افقی در ۳۶۰/۳۹۰/۴۱۲dp و کیبورد باز تغییر کرد؛ حداقل عرض/ارتفاع ۴۸dp و نبود overflow بررسی می‌شود. Test commit: `ce0c68097d2bc183785c755aa5c6b2a27bb20e8f`؛ import test: `ed7a4c7f0735f1f703d5650819cdd4f4a272c069`.
- آزمون Theme filter به‌جای ActionChip قدیمی، رنگ زندهٔ Theme و هدف لمس ۴۸dp را برای کامپوننت واقعی می‌سنجد. Test commit: `d9b2df3ab6e5cdf5cb0588b8abc729ee5a2e6797`.
- آزمون‌های Task Editor و Quick Capture برای جریان تک‌لمسی تاریخ ← ساعت‌گرد و «بدون ساعت» به‌روزرسانی شدند؛ test commits: `8235c5142ff94205a484054caae62538ca6cda54` و `0ebf6790579caaec031ffed38324975b087b45e8`.

### وضعیت پذیرش و موارد باز
- Analyze روی SHA پیشین `8300e473a49c4e0b574cfd764ba31baf0ee472e3` PASS بود؛ هر شش Shard همان SHA FAIL بودند. این نتایج برای source checkpoint حاضر معتبر نیستند.
- Build/Review/Device Smoke برای source checkpoint حاضر در لحظهٔ ثبت هنوز نتیجهٔ نهایی نداشتند؛ اجرای بعدی پس از این ثبت اسناد باید روی SHA نهایی خوانده شود. هیچ PASS به این SHA منتقل نمی‌شود.
- رنگ زنده در تمام مصرف‌کننده‌های اختصاصی، Report Center و سایر فرم‌ها هنوز نیازمند ممیزی/آزمون کامل است؛ وضعیت را «اتصال بخش‌های نام‌برده‌شده انجام شده، پذیرش سراسری تأییدنشده» نگه دارید.
- آزمون‌های person-specific FollowUp/Report، category clear، Reminder All-Day، ردیف Home و چند تست Quick Capture/Task Editor در Run قبلی شکست داشتند؛ علت‌ها و اصلاحات باید با Run تازه بررسی شوند. تست‌های مربوط به زمان و تمام‌روز فقط روی SHA دقیق خودشان معتبرند.
- همگام‌سازی محلی P2P همچنان در حد طراحی/برنامه است؛ امنیت جفت‌سازی، لغو دسترسی، تعارض و انتقال دوسویه روی دو دستگاه اثبات نشده است. فاز ابری برنامهٔ آینده است.
- Device Smoke فیزیکی و تصویر نصب/تعامل روی Samsung SM-A528B/DS تأییدنشده است.

PR #3052 باید OPEN / DRAFT / UNMERGED بماند؛ main دست‌نخورده؛ بدون Merge یا انتشار؛ فونت Vazirmatn و قرارداد SVG عبارات مقدس حفظ شود. **BLOCKED — RELEASE: NO-GO**.


## 2026-11-07 — اصلاح اعتبارسنجی یادآور تمام‌روز در پیگیری
- در `lib/follow_up_entry_page.dart` اعتبارسنجی یادآور تمام‌روز از ساعت مصنوعی ۹ صبح به مقایسهٔ تاریخ تقویمی تغییر کرد؛ یادآور تمام‌روز برای امروز صرفاً به‌دلیل سپری‌شدن ساعت ۹ رد نمی‌شود. زمان‌دارها همچنان باید در آینده باشند.
- Source commit: `0e63449dd122065314c97f7d81f320dfccca3460`.
- آزمون مرتبط `test/follow_up_entry_page_test.dart` از قبل حالت تمام‌روز و ذخیرهٔ Reminder را پوشش می‌دهد؛ اجرای exact-SHA این اصلاح هنوز در انتظار نتیجه است. Run Build `42361252514`، Draft Review APK `42361252886`، Device Smoke `42361252423` و Persistence `42361252554` در زمان ثبت Pending/Queued هستند؛ هیچ‌کدام PASS محسوب نمی‌شوند.
- PR #3052 OPEN / DRAFT / UNMERGED؛ main بدون تغییر؛ **BLOCKED — RELEASE: NO-GO**.


# REV7.2 Live Issue Ledger — 2026-11-10 — exact SHA b789343c9699ca440d043d71d47db3dcdfafa57c

## Blocking status

| ID | Severity | Status | Evidence | Next action / dependency |
|---|---|---|---|---|
| ARV-REV72-001 | Critical | BLOCKED | Build 42763952581: six test shards fail (79 failures). | Diagnose each failing contract; preserve every test; rerun exact candidate SHA. |
| ARV-REV72-002 | Critical | BLOCKED | Device Smoke 42763952498: preparation PASS, Boot IN_PROGRESS, six lanes QUEUED. | Complete all seven lanes on one exact SHA and retain artifacts; physical-device acceptance separately. |
| ARV-REV72-003 | High | BLOCKED | TaskReminder model only has isEnabled/isAllDay. | Obtain explicit four-state names, transitions and persistence semantics from product owner before code. |
| ARV-REV72-004 | High | PARTIAL | Task Details field-specific saves exist; complete always-editable auto-save not verified; missing edit-toggle finder in test. | Align tests with approved decision without weakening; add full field/exit/reopen acceptance in authorized code mission. |
| ARV-REV72-005 | High | PARTIAL | TaskTemplate lacks dueDate; template creation/instantiation does not restore center/project assignment in reviewed path. | Define date-shift and taxonomy assignment semantics; implement only in later authorized code scope. |
| ARV-REV72-006 | High | NOT VERIFIED | Notebook same-ID conversion and soft trash exist; hard-delete/unlink preservation and first-save title behavior not proven. | Add lifecycle acceptance using canonical store and real reopen tests. |
| ARV-REV72-007 | High | PARTIAL | Shared filter has 48dp controls; Quick Capture test contract includes 40dp. | Enforce >=48dp and test 360/390/412dp in a later code mission. |
| ARV-REV72-008 | High | PARTIAL | Sort service helpers exist, but complete user-facing sort choices not proven. | Verify UI options for alphabetical/date/priority/oldest/newest/reverse. |
| ARV-REV72-009 | High | PARTIAL | G1 schema v16 and migration code present; actual user DB and backup not inspected. | Inspect real DB row counts and backup, build rollback/data-conversion plan before any destructive migration. |
| ARV-REV72-010 | High | NOT VERIFIED | NIRA L10 explicitly UNVERIFIED; latest Queue Scheduler run failed. | Repair scheduler, run registered-client E2E with failure/fencing/recovery and promotion evidence. |
| ARV-REV72-011 | Medium | PARTIAL | Report Center/PDF code exists; report and PDF tests fail in current shards. | Diagnose report projection/UI/PDF failures and reconcile output with canonical records. |
| ARV-REV72-012 | Medium | NOT VERIFIED | Internal/external Calendar separation exists; Provider workflow passed but full physical/calendar layer acceptance incomplete. | Complete seven-lane Device Smoke and physical-device calendar acceptance; verify prayer/tafweez isolation. |
| ARV-REV72-013 | Medium | BLOCKED | MASTER_GOVERNANCE.md was absent before this deployment; seven supporting docs stale. | Deploy and verify all eight canonical docs on authorized branch. |
| ARV-REV72-014 | Medium | NOT VERIFIED | Local working tree is not exposed by GitHub API. | Do not infer local clean state; inspect only if an actual local workspace becomes available. |

## Exact-SHA failed tests — Build run 42763952581

Counts: Shard 0 231 passed / 14 failed; Shard 1 195 / 5; Shard 2 299 / 25; Shard 3 148 / 12; Shard 4 240 / 11; Shard 5 182 / 12. Total 1,295 passed / 79 failed.

1. Shard 0 — test/task_detail_checklist_flow_test.dart — task detail displays checklist and toggles an item
2. Shard 0 — test/widgets/task_dialog_test.dart — creates a task with trimmed text and a unique tag
3. Shard 0 — test/widgets/home_page_test.dart — renders the current canonical HomePage shell
4. Shard 0 — test/quick_capture_dialog_test.dart — Quick Capture can create a center inline and immediately select it
5. Shard 0 — test/task_detail_due_date_action_test.dart — Task Details explicit today action aligns with Due Date and persists only the date change
6. Shard 0 — test/services/task_report_filter_test.dart — combined filters use AND semantics without mutating tasks
7. Shard 0 — test/device_feedback_home_regression_test.dart — Home keeps backup in the More menu instead of the header
8. Shard 0 — test/primary_bottom_navigation_test.dart — primary navigation exposes exactly five canonical destinations
9. Shard 0 — test/home/home_filter_contract_test.dart — Home keeps completed past tasks visible in a separate non-overdue group
10. Shard 0 — test/follow_up_office_page_test.dart — follow-up office exposes the shared five filter dimensions
11. Shard 0 — test/canonical_home_boundary_test.dart — Home owns canonical Task state without legacy ArvinTask projection
12. Shard 0 — test/task_people_page_test.dart — empty People UI adds and removes a local Person explicitly
13. Shard 0 — test/task_editor_category_project_integration_test.dart — new task saves typed category without an extra apply step
14. Shard 0 — test/home_today_about_test.dart — Today menu action shows only active canonical tasks due today
15. Shard 1 — test/widgets/home_page_test.dart — completed tasks remain visible in All and Completed filters
16. Shard 1 — test/quick_capture_dialog_test.dart — canonical capture keeps title-only path and optional choices
17. Shard 1 — test/quick_capture_dialog_test.dart — Quick Add scheduling uses the canonical circular date/time picker
18. Shard 1 — test/task_timeline_page_test.dart — renders canonical task history in chronological order
19. Shard 1 — test/calendar_explicit_export_contract_test.dart — normal Task save, capture, edit and completion contain no outbound sync
20. Shard 2 — test/settings_page_test.dart — settings exposes date, swipe, projects and canonical backup controls
21. Shard 2 — test/widgets/home_quick_capture_test.dart — Home primary add persists canonical task and preserves history
22. Shard 2 — test/quick_capture_dialog_test.dart — Quick Add opens an independent Persian reminder date/time picker
23. Shard 2 — test/quick_capture_dialog_test.dart — Quick Add shows the selected scheduling time and uses injected now
24. Shard 2 — test/follow_up_entry_page_test.dart — waiting FollowUp can add, select, reopen and remove a stable person
25. Shard 2 — test/home_last_follow_up_real_record_test.dart — Home shows last FollowUp only for a real record and does not create one
26. Shard 2 — test/task_contract_test.dart — due date stays independent from reminder and follow-up timestamps
27. Shard 2 — test/widget_test.dart — Home exposes the canonical workflow controls
28. Shard 2 — test/task_editor_dialog_test.dart — Back-style close prompts and can save Task edits without data loss
29. Shard 2 — test/release_critical_path_test.dart — critical capture to independent reminder path survives canonical persistence
30. Shard 2 — test/home/home_owner_reference_test.dart — Home follows the owner header, real summary values and Today navigation
31. Shard 2 — test/home/home_filter_boolean_logic_test.dart — Home filters combine OR within each dimension and AND across dimensions
32. Shard 2 — test/task_editor_due_date_preservation_test.dart — editing preserves canonical due date independently
33. Shard 2 — test/follow_up_office_page_test.dart — selects one of multiple tasks and persists only to that task
34. Shard 2 — test/task_detail_person_persistence_test.dart — Task Details Follow-up person selection persists through canonical Person and relation tables
35. Shard 2 — test/task_detail_master_screen_test.dart — Task Details presents canonical follow-up title, note and waiting-for-response state
36. Shard 2 — test/task_detail_master_screen_test.dart — Task Details persists checklist reorder and additions immediately without changing Follow-up history
37. Shard 2 — test/home_wave2_editor_wiring_guard_test.dart — Home add/edit stay wired to the canonical Wave 2 coordinator
38. Shard 2 — test/notebook_page_test.dart — editor tag picker replaces tags on the same canonical note
39. Shard 2 — test/canonical_home_boundary_test.dart — normal save, Quick Capture, edit and completion never export automatically
40. Shard 2 — test/task_detail_checklist_crud_test.dart — checklist add, inline edit and delete persist immediately and preserve legacy follow-up timestamps
41. Shard 2 — test/home_today_about_test.dart — Today menu action has a dedicated empty state
42. Shard 2 — test/quick_capture_project_create_test.dart — Quick Add offers Project create-new and selects the created project
43. Shard 2 — test/report_center_page_test.dart — Report Center exposes center and searchable task controls
44. Shard 2 — test/home_stat_filters_test.dart — category checkbox selection applies OR only after confirmation
45. Shard 3 — test/widgets/home_page_test.dart — RTL Move-to-Today does not dismiss and None is a no-op
46. Shard 3 — test/widgets/home_page_test.dart — Home five filters stay in one RTL row without horizontal scrolling at phone widths and with keyboard
47. Shard 3 — test/widgets/home_page_test.dart — Home Past time filter excludes today and prioritizes incomplete tasks
48. Shard 3 — test/quick_capture_dialog_test.dart — Quick Add reminder presets match the product contract
49. Shard 3 — test/quick_capture_dialog_test.dart — Quick Add custom recurrence exposes every canonical time unit
50. Shard 3 — test/services/task_migration_writer_test.dart — Home projection persists explicitly supplied canonical Follow-up history
51. Shard 3 — test/device_feedback_home_regression_test.dart — normal-height Home keeps empty groups and floating add action
52. Shard 3 — test/task_editor_dialog_test.dart — task editor recurrence uses RollBox and preserves interval
53. Shard 3 — test/home/home_filter_contract_test.dart — Home task card expands in place with real FollowUp history and preserves details route
54. Shard 3 — test/follow_up_office_page_test.dart — legacy Next Follow-up dates never create an automatic due filter
55. Shard 3 — test/task_detail_master_screen_test.dart — Smart visibility keeps an ordinary Task detail compact
56. Shard 3 — test/home_stat_filters_test.dart — tag choices are OR within Tags and AND with Category
57. Shard 4 — test/widgets/home_page_test.dart — overdue active task uses red text while card and icons stay neutral
58. Shard 4 — test/g6_swipe_rtl_acceptance_test.dart — configured left and right swipes open Follow-up form and write only after save
59. Shard 4 — test/task_editor_dialog_test.dart — Task editor saves a real all-day deadline from inside the clock dialog
60. Shard 4 — test/work_agenda_pdf_renderer_test.dart — existing PDF renderer builds grouped Work Agenda bytes
61. Shard 4 — test/unified_item_migration_test.dart — Unified Task JSON preserves reminder and recurrence fields
62. Shard 4 — test/task_detail_master_screen_test.dart — Smart visibility shows rich sections only when canonical data exists
63. Shard 4 — test/task_detail_master_screen_test.dart — Task Details presents summary, metadata and due date once in RTL order
64. Shard 4 — test/issue_1891_lane_d_rollbox_test.dart — issue 1891 tag roll box supports multi-select with apply/cancel
65. Shard 4 — test/home_today_about_test.dart — About menu action opens the built-in Arvin about dialog
66. Shard 4 — test/calendar_page_test.dart — prayer cards use mosque icon and subdued unregistered status
67. Shard 4 — test/home_stat_filters_test.dart — time checkbox selections use OR without a numeric badge
68. Shard 5 — test/widgets/home_page_test.dart — Home separates calendar today from selected focus and persists toggle removal
69. Shard 5 — test/widgets/home_page_test.dart — Focus Today is reachable from drawer More and global funnel with one result set
70. Shard 5 — test/quick_capture_dialog_test.dart — timed-to-all-day clears a relative reminder and all-day-to-timed preserves custom reminder
71. Shard 5 — test/widget_test.dart — HomePage shows the empty-state message after loading
72. Shard 5 — test/task_editor_dialog_test.dart — Task editor cancelling the circular clock does not commit a partial date
73. Shard 5 — test/follow_up_office_page_test.dart — asks the user to create a task when the list is empty
74. Shard 5 — test/task_detail_master_screen_test.dart — Task Details does not present related people as assignees and keeps bottom content clear
75. Shard 5 — test/notebook_page_test.dart — Notebook selectors use canonical Task taxonomy, including unused-by-Notebook entries
76. Shard 5 — test/canonical_calendar_launcher_test.dart — repeat occurrence actions resolve back to the canonical Task
77. Shard 5 — test/report_center_page_test.dart — Report Center quick presets apply from a dedicated bottom sheet
78. Shard 5 — test/home_stat_filters_test.dart — calendar Today includes due-today and overdue open work, not Focus-only future work
79. Shard 5 — test/home_stat_filters_test.dart — time filter calendar Today excludes completed tasks and keeps overdue open work

## Failure symptom classification (root cause not established)

- Home/navigation/filter: missing keys/text, expected five HomeFilterPill widgets but found four, missing groups or changed count, Focus Today/Calendar Today expectation mismatches.
- Quick Capture/editor: missing or duplicate finders, picker/recurrence control expectations, date/time values null or different, all-day transition assertions.
- Task Details/checklist/people: missing checklist/detail/people widgets, missing edit-toggle key, wrong visibility/metadata expectations, date or persistence mismatches.
- Follow-up/Notebook/Reports: missing last Follow-up/waiting labels, filter dimension mismatch, person persistence/empty-state assertions, Notebook taxonomy/tag picker, report preset and PDF failures.
- Data/migration: due-date or recurrence preservation mismatches, migration writer expectations.
- Visual/geometry: color expectation differs from actual; some geometry expectation mismatch.
- Runtime: RangeError (end) observed in multiple shards with end index -1; originating source scan/path and root cause need investigation.

These classifications describe logs only. Do not declare a shared root cause until a reproducible failing test and source path prove it. Do not remove, skip, bypass or weaken any test.

## Other current evidence

- Analyze, Visual structural smoke, Debug APK, Release APK build and Staging APK audit succeeded on exact SHA b789343c9699ca440d043d71d47db3dcdfafa57c; these do not override shard failures.
- Follow-up Persistence run 42763952346 SUCCESS.
- Calendar Provider Acceptance run 42763952813 SUCCESS.
- Device Smoke run 42763952498 remains incomplete at last poll; no full seven-lane or physical-device pass.
- NIRA main SHA 7a27ee63b65d343e45c5786f782f2567611722dc: Main Closure run 42777826931 SUCCESS; Queue Scheduler run 42777810609 FAILURE. NIRA README explicitly keeps L10 UNVERIFIED.

## Owner decisions still required

- Four Reminder state names, transitions, terminal behavior, snooze/re-enable semantics and persistence contract.
- Any new change to the active Blue brand primary or to the historical sample shadow interpretation.
- Any additional semantics for Inbox beyond storing unclassified work without forced taxonomy.


## WAVE 4 REV8 — remaining blockers (2026-11-10)

1. G1 legacy Follow-up, Person and relation migrations still need full source/target field, null/empty, order and conflict parity.
2. Task and Project preference migrations are improved but are not yet one atomic transaction with every schema/store migration.
3. Task and Project legacy envelopes remain; template JSON columns remain; other SharedPreferences owners remain.
4. Settings, Calendar integration, Prayer Completion, Notification State and remote Sync need complete persistence ownership inventory and SQL migration.
5. Backup/Restore does not yet prove Center, both template families, Notification State, Prayer Completion, migration markers and all operational state.
6. Occurrence/Recurrence relational tests and all existing tests require exact-SHA CI PASS; Device Smoke is not yet verified.
7. Four Reminder state names/transitions and snooze/re-enable semantics still require Mobin's explicit decision.

Do not retire legacy sources until parity, round-trip, backup/restore, rollback, independent tests and owner acceptance all pass.

## COMMAND 07-A.2.82 — open P0 blockers and forensic register

### A. 41 inherited Build failures
Baseline: exact PR #3463 base SHA 310c0e20e3447c488c1e1c102c38bea5040708ca, Build run 43575749904; six test shards failed. This proves inheritance relative to PR #3463, not that the tests are harmless or obsolete. For each row below, classification remains INHERITED / ROOT CAUSE NOT YET ADJUDICATED unless the observed assertion is described; do not skip, delete or weaken tests. Exact stack traces remain in the cited Job logs.

**Shard test-1 — Job 132389472941 (2 failures)**
1. notebook_page_test.dart:242 — انتظار عنوان تازه، مقدار واقعی عنوان مشتق؛ تعارض مقدار نمایشی/ذخیره‌شده هنوز تعیین تکلیف نشده.
2. notebook_page_test.dart:362 — firstWhere بدون نتیجه برای دسته؛ ریشه در داده یا انتخابگر Notebook هنوز تعیین نشده.

**Shard test-2 — Job 132389473079 (13 failures)**
3. settings_page_test.dart:36 — متن «انتخاب تم و رنگ اصلی برنامه» پیدا نشد؛ احتمال تعارض متن آزمون با تنظیمات فعلی.
4. widgets/home_quick_capture_test.dart:81 — متن «تماس با علی» پس از ثبت پیدا نشد؛ مسیر ثبت/نمایش داده باید بررسی شود.
5. quick_capture_dialog_test.dart:769 — انتظار دو نمایش زمان ۱۴:۳۵، فقط یک مورد پیدا شد.
6. home_last_follow_up_real_record_test.dart:50 — انتظار تاریخ 2026-10-30 09:00، مقدار واقعی null؛ نقص احتمالی خواندن/نمایش آخرین پیگیری.
7. widget_test.dart:45 — کنترل «پروژه‌ها» پیدا نشد؛ باید با ساختار مصوب Home تطبیق شود.
8. task_editor_dialog_test.dart:329 — هدف لمس مورد انتظار در ویرایش‌گر پیدا نشد.
9. home/home_owner_reference_test.dart:64 — متن «کار واقعی ب» پیدا نشد؛ داده نمونه/نمایش Home بررسی نشده.
10. home/home_filter_contract_test.dart:384 — کلید task-card-follow-up-accordion-real پیدا نشد.
11. task_detail_person_persistence_test.dart:80 — dragUntilVisible با Iterable.single شکست خورد؛ هدف پیمایش/نمایش انتخاب شخص پیدا نشد.
12. notebook_page_test.dart:536 — هدف لمس انتخابگر برچسب پیدا نشد.
13. home_today_about_test.dart:65 — هدف لمس منوی Today پیدا نشد.
14. report_center_page_test.dart:428 — dragUntilVisible با Iterable.single شکست خورد؛ کنترل گزارش مورد انتظار پیدا نشد.
15. home_stat_filters_test.dart:229 — برچسب «دسته» در محدوده فیلتر پیدا نشد.

**Shard test-0 — Job 132389473086 (4 failures)**
16. widgets/task_dialog_test.dart:43 — showKeyboard با Iterable.single شکست خورد؛ finder فیلد ورودی یکتا نیست یا کنترل مورد انتظار وجود ندارد.
17. device_feedback_home_regression_test.dart:26 — آیکون U+0EEB6 پیدا نشد؛ احتمال تغییر آیکون/جایگاه پشتیبان.
18. home/home_filter_contract_test.dart:171 — انتظار اندازه 94.93 با تلورانس 4، مقدار واقعی 41.71؛ اختلاف واقعی در اندازه/چیدمان.
19. home_today_about_test.dart:53 — هدف لمس Today پیدا نشد.

**Shard test-5 — Job 132389473118 (10 failures)**
20. widgets/home_page_test.dart:1025 — هدف لمس ورود به Focus Today پیدا نشد.
21. widgets/home_page_test.dart:1059 — آزمون انتظار نداشت «آخرین پیگیری» نمایش داده شود، اما یک مورد پیدا کرد.
22. quick_capture_dialog_test.dart:1370 — انتظار زمان ۱۴:۲۰، هیچ موردی پیدا نشد.
23. widget_test.dart:99 — متن «پروژه‌ها» در حالت خالی Home پیدا نشد.
24. task_editor_dialog_test.dart:808 — هدف لمس لغو ساعت دایره‌ای پیدا نشد.
25. home/home_filter_contract_test.dart:485 — کلید home-group-today به‌عنوان ancestor پیدا نشد.
26. task_detail_master_screen_test.dart:962 — TypeError در آزمون عدم نمایش افراد مرتبط به‌عنوان مسئول؛ نوع/داده ورودی باید از stack کامل بازبینی شود.
27. notebook_page_test.dart:1046 — انتظار ['مهم']، نتیجه واقعی []؛ اتصال دسته/برچسب Notebook به فهرست اصلی نقص احتمالی دارد.
28. canonical_calendar_launcher_test.dart — آزمون تبدیل رخداد تکرارشونده به Task اصلی شکست خورد؛ جزئیات stack در لاگ همان Job باید بازبینی شود.
29. report_center_page_test.dart:687 — انتظار یک «این هفته»، دو مورد پیدا شد.

**Shard test-4 — Job 132389473179 (7 failures)**
30. widgets/home_page_test.dart:771 — رنگ مورد انتظار #3A86EF، مقدار واقعی #4169A1؛ احتمال تعارض رنگ قدیمی آزمون با رنگ فعلی برند.
31. g6_swipe_rtl_acceptance_test.dart:193 — انتظار false، مقدار واقعی true؛ احتمال ثبت زودهنگام پیگیری پیش از تأیید کاربر، نقص رفتاری مهم.
32. task_editor_dialog_test.dart:701 — هدف لمس ثبت مهلت تمام‌روز در گفت‌وگوی ساعت پیدا نشد.
33. task_detail_master_screen_test.dart:811 — کلید task_detail_template_source_card پیدا نشد.
34. issue_1891_lane_d_rollbox_test.dart:54 — متن «1 برچسب» پیدا نشد.
35. home_today_about_test.dart:82 — لمس گزینه درباره برنامه به hit-test معتبر نرسید.
36. calendar_page_test.dart:729 — Iterable.single برای کارت نماز شکست خورد؛ تعداد/وجود ویجت مورد انتظار باید از لاگ کامل تعیین شود.

**Shard test-3 — Job 132389473234 (5 failures)**
37. widgets/home_page_test.dart:531 — کلید none در انتخاب انتقال به امروز پیدا نشد.
38. widgets/home_page_test.dart:662 — متن «کار الف» در ردیف پنج فیلتر RTL پیدا نشد.
39. quick_capture_dialog_test.dart:847 — واحد تکرار «هر ۵ دقیقه» پیدا نشد.
40. device_feedback_home_regression_test.dart:111 — گروه «آینده» پیدا نشد.
41. task_editor_dialog_test.dart:518 — گزینه «هفتگی» در RollBox تکرار پیدا نشد.

The next investigation must compare each assertion to the approved current product/UI contract and inspect the referenced production widget/service. Missing finder results are not automatically test bugs; the null last-Follow-up result, early swipe write, missing Notebook taxonomy and incorrect grouping remain possible production defects. The current candidate's Build is pending; do not claim these 41 still reproduce until its shards finish.

### تطبیق ۲۴ آزمون تاریخی حذف‌شده با پوشش فعلی
دو فایل تاریخی پیش از حذف بازیابی و بررسی شدند: ۱۳ آزمون در آزمون schema نامزد و ۱۱ آزمون در آزمون تشخیصی SQLite.

| رفتار تاریخی | پوشش فعلی / تصمیم |
|---|---|
| ساختار واقعی G1 و ثبت ابهام‌ها | آزمون مهاجرت v19 و نگهداری شواهد استثناها در g1_many_to_many_hierarchy_migration_test. |
| حالت‌های NULL و پیوندهای اختیاری Task | ماتریس پیوندهای اختیاری مستقل Center/Project/Category و Task مستقل در g1_m2m_hierarchy_acceptance_test. |
| رد پیوند ناسازگار و مقصد ناموجود | آزمون جدید insert/update guard به‌همراه آزمون رد FK. |
| اجباری بودن مالک یگانه Project/Category | منسوخ‌شده به‌علت تصمیم M2M؛ آزمون‌های cardinality چندپیوندی جایگزین آن‌اند. |
| نصب idempotent و پنج چرخه بازگشایی | آزمون idempotency در g1_drift_schema_test و Snapshot پنج چرخه واقعی. |
| حفظ هویت Tag/Person/Follow-up | برابری تاریخی D03 و بازیابی فیزیکی D04. |
| پیوندهای جزئی/کامل و پاک‌کردن پیوندها | آزمون اختیاری بودن Task، بازگشایی عادی و حذف edge بدون حذف endpoint. |
| Trigger به‌روزرسانی Task برای پیوند ناسازگار | آزمون جدید commit 3cb6ddc41adbe20e8f4395b0018a9256af60e1aa؛ مسیر insert و update. |
| جلوگیری از تغییر مالک یگانه Project/Category | منسوخ‌شده؛ در M2M مفهوم مالک یگانه وجود ندارد. رفتار صحیح جدید، حذف edge بدون حذف endpoint است و آزموده شده. |
| توقف مهاجرت، rollback و retry | تزریق هفت مرحله شکست در D05. |
| کپی فیزیکی SQLite و بازیابی مستقل | آزمون فایل مستقل D04. |
| نصب Index و Trigger | آزمون sqlite_master در commit 1cb51888651550cd80b2901923291af441110498. |
| محدودیت حذف Center/Category متصل | آزمون endpoint deletion در commit 3cb6ddc41adbe20e8f4395b0018a9256af60e1aa؛ محدودیت مستقیم Task→Category در commit 26c8d6e449a2204edd95728e739dd07983263eb6. |
| ماتریس ۹ حالت اختیاری و Tag | ماتریس فعلی Task مستقل، پیوندهای تک‌گانه/ترکیبی و Tag-only/multi-Tag. |
| پاک‌کردن همه پیوندها و حفظ NULL پس از بازگشایی | آزمون پیوندهای اختیاری و بازگشایی. |
| ناسازگاری Center/Project | آزمون جدید guard در insert/update. |
| ناسازگاری Project/Category | آزمون جدید guard در insert/update. |
| Center/Category بدون مسیر معتبر Project | آزمون جدید guard در insert/update. |
| تغییر مالک Project و جابه‌جایی Category | منسوخ‌شده؛ edgeهای M2M جایگزین مالک یگانه‌اند. |
| حذف Center/Project/Category دارای وابستگی | آزمون endpoint deletion؛ Category هم از طریق edge و هم FK مستقیم Task بررسی می‌شود. |
| nullable FKها و یکپارچگی تمیز | ماتریس پیوندهای اختیاری، FK check در D01/D04 و integrity check بازیابی فیزیکی. |

نتیجه تطبیق: برای تمام رفتارهای معتبر، آزمون جایگزین مشخص شده یا رفتار قدیمی صریحاً به‌علت تصمیم M2M منسوخ شده است. چهار رفتار صرفاً تک‌والدی تکرار نمی‌شوند، چون با مدل مصوب تناقض دارند. این تطبیق نوشته شده، اما اجرای exact-SHA روی candidate جاری هنوز لازم است.

### Canonical repository integration — P0, read-only inventory
- CenterStore reads/writes centers, but safe deletion counts only legacy projects.center_id, not center_projects.
- ProjectStore retains one centerId, uses projects.center_id and project_items, and save clears/recreates Projects. It neither reads nor writes center_projects / project_categories; its delete path conflicts with M2M ON DELETE RESTRICT edges.
- TaskStore still loads category names from taxonomy_categories and stores Task category text/legacy JSON; its new Task insert path does not persist canonical tasks.center_id/project_id/category_id assignments end-to-end.
- TagStore delegates to TaskStore; Tags use tags / task_tags. CanonicalNotebookRepository also delegates to TaskStore/ProjectStore, so it inherits those ownership boundaries.
- Project selector and Home filters still consume single-parent ProjectPlan/Task models. Calendar, Reports and Search consume existing Task projections/services rather than joining canonical M2M tables consistently.
- Product BackupService and ArvinBackupManager remain JSON/SharedPreferences-oriented; D04 is a physical SQLite test, not a production physical-backup workflow.
- Broad integration remains blocked until D01–D05 are accepted on one SHA. Preserve projects.center_id, project_items, taxonomy_categories, legacy payloads and IDs until all consumers are migrated and parity is proven.

### Vazirmatn typography — P0 verification gap
- Font assets present: Vazirmatn Light 300 (122,920 bytes; blob 2dfd5c35ed4c26f7ce9f3ba753f11d9a38356c42), Regular 400 (122,752; 64e4a8189557a17b63fd7a77794207483e592972), Medium 500 (122,656; 1e08dd54d90a4879451ef0f80fe0d8068fb7462f), SemiBold 600 (122,920; 6b3842aca6055c8258404b1758133b81c961a13f), Bold 700 (123,036; efa9b095da01d299310bdcae293e24e657fe6da9); OFL license present.
- pubspec maps 300/400/500/600/700. ThemeData maps body 400, primary title 700, secondary title 600, labels 500. AppFonts and FontRegistry identify Vazirmatn as official; System Default remains optional.
- Custom screen code contains w800/w900 requests beyond the declared family maximum. Review/normalize these call sites to approved 700 heading weight unless a documented exception exists.
- PDF renderer explicitly loads Regular and Bold and the test checks embedded FontFile2, ToUnicode and FontDescriptor. Current-candidate PDF and actual screen rendering remain unverified while Build/Device Smoke are pending. Bundling is not proof of visual shaping/rendering.

### Exact-SHA CI boundary
Current candidate 26c8d6e449a2204edd95728e739dd07983263eb6: SQLite run 43597689187 QUEUED; Snapshot 43597689287 QUEUED; Device Smoke 43597689185 QUEUED; Follow-up 43597689251 QUEUED; Build 43597689254 PENDING; Production Loop 43597689184 PENDING; Orchestrator 43597689232 QUEUED; PR Wakeup 43597689214 QUEUED; Draft APK 43597689198 SKIPPED. No current-SHA PASS or artifact.


## LIVE CONSOLIDATION BLOCKERS — 2026-11-17

- **P0 — v7→v19 migration:** the Main schema is v7; candidate v19 code is not a complete sequential migration ledger and depends on absent runtime codecs/stores/models. BLOCKED.
- **P0 — v19→v20 migration:** the M2M candidate is stacked on #3384, not Main; current candidate migration tests are not the required Main-derived file-backed acceptance. BLOCKED.
- **P0 — consumer parity:** CenterStore, ProjectStore, TaskStore, Category/Tag and Backup/Restore must all consume the approved relationship graph without parallel persistence or data loss. NOT ACCEPTED.
- **P0 — Backup/Restore:** full relational identity, metadata, join edges, orphan/duplicate handling, rollback and independent restore/reopen parity remain unproven. NOT ACCEPTED.
- **P1 — COMMAND 20-E harness:** the 90-second process-observation timeout caused a false negative before Flutter completed build/install. A polling correction is committed at `0f62bfeb45836bb3b3f1cdc64780b2c05b1a1cc4`; its exact-SHA CI run was still in progress at last observation.
- **P1 — UI/UX and typography:** review #3470 and all product UI/UX PR contributions; ensure the canonical branch reflects approved Vazirmatn and REV10 design decisions without duplicate design systems. NOT ACCEPTED.
- **P1 — repository cleanup:** 1,439 branch refs and 121 open PRs were inventoried; full closed-unmerged PR and branch-to-commit reconciliation remains incomplete. No destructive cleanup yet.
- **P1 — workflow security/duplication:** inventory all workflow definitions, permissions, third-party action pinning, triggers, and redundant automation before retiring anything.
- **NIRA boundary:** no runtime dependency has been established; maintain repository independence and verify any proposed shared tooling separately.


## COMMAND 103-R — owner-locked governance

- **Issue #3653 — P0:** enforce ARVIN-DEC-OWNER-001, REV10 canonical baseline and Primary Blue `#4169A1`; exact-SHA governance CI and full test evidence pending.
- **Issue #3646 — P0:** four-action Task reminder window remains NOT ACCEPTED; see issue for foreground/background/closed-app, reboot and device requirements.
- **Issue #3619 — P1:** independent SQLite Database A→B restore, repeat restore and rollback proof remains an independent acceptance gate.
- **Repository rules:** Branch Protection, Rulesets, required checks and bypass restrictions are UNVERIFIED until directly inspected through an authoritative GitHub settings endpoint.

## Final reconciliation blocker update — 2026-11-27
- Last reviewed: 1405/09/06 — 2026-11-27 (Asia/Tehran). Reviewed base SHA: 5c8530d53632cffad778baf436d0e35c5eed08dc. Main SHA: 45e4202b03a434459e4c021a04efa7e8396359db.
- Product status: NOT ACCEPTED. Release: NO-GO.
- P0: Issue #3646 — independent four-action Reminder window; open and NOT ACCEPTED.
- P0/data: Main v7 to canonical v9 requires explicit, file-backed v7→v8→v9 migration proof; current v9 migration declares source 8 and target 9, while the preceding installer stage is implicit.
- P0/data: unknown Task/Follow-up/Reminder fields and explicit NULL must survive SQL save/load and Backup/Restore. PR #3639 documents an observed nested Follow-up field loss.
- P1: Issue #3619 independent SQLite A→B restore, repeated restore and rollback; distinct second backup file is covered by PR #3634 but exact acceptance remains pending.
- P0/product: Home must expose all five owner filters in order Time, Center, Project, Category, Tag; PR #3622's four-filter change is superseded.
- CI: d3a82... Build, all six shards, Calendar Device Smoke and COMMAND 20-E failed. Do not transfer old run results to newer SHA.
- Historical sources and full status are in audit/final-reconciliation/TEST_ACCEPTANCE_MATRIX.md and CONFLICT_REGISTER.md.
- Next: source-backed root-cause fixes and exact-SHA reruns on PR #3495; no test weakening or production data operations.


## 2026-11-27 — implementation and verification update
- Last reviewed: 1405/09/06. Reviewed base SHA: a05c74496f390038afb424e4cf7d53b4427ba648. Product: NOT ACCEPTED; Release: NO-GO.
- Home Center filter has been implemented on PR #3495, including multi-select OR, unassigned Center, five cards and a widget test. Verification is PENDING; no Arvin Build run exists for this exact SHA at last poll.
- Remaining Home gap: Project and Category remain single-select; full OR semantics across all dimensions remain open.
- P0: v7→v9 explicit migration and file-backed data preservation remain unaccepted.
- P0: Issue #3646 Reminder four-action window remains unaccepted.
- P0: independent SQLite A→B backup/restore and unknown-field preservation remain unaccepted.
- CI: run 45915055641 is Zero Dollar Environment Smoke, PENDING; it is not Analyze/Build/test-shard acceptance. d3a82... failures remain historical.
- Next: execute the Home widget test on the exact head, verify CenterStore migration on disposable v7 fixtures, then continue root-cause fixes. No production DB access.


## FINAL-UNIFICATION LIVE SNAPSHOT — 2026-11-27

**Snapshot source SHA:** `c76c9023d3959ec344bfd693e4f3b62685329eee` (before the subsequent audit-document-only commits).  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` — read-only.  
**Canonical route:** PR #3495, OPEN / DRAFT / UNMERGED; branch `recovery-02/main-based-integration`; audit-document update parent `8f86407272a32a46b252ce8b53c21c3caff6a5f3`. At snapshot source SHA, PR had 698 commits, 356 changed files, 86,650 additions and 2,634 deletions; 698 ahead / 0 behind.

**Product baseline:** REV10 + latest owner directive; Flutter package `1.0.1+2`; Main schema v7; canonical branch schema v9; Primary Blue `#4169A1`; Vazirmatn; Home dimensions Time / Center / Project / Category / Tag; OR within dimension, AND across dimensions; Center↔Project and Project↔Category M2M.

**Exact-SHA evidence on snapshot source SHA only:**
- Governance Validation `45915411571`: SUCCESS.
- Flutter Analyze, Debug APK and Release APK jobs: SUCCESS.
- Device Smoke `45915411489`: SUCCESS, 7/7 lanes.
- Follow-up File Persistence `45915411504`: SUCCESS.
- Build `45915411506`: overall IN_PROGRESS at inspection; six test shards FAILED, 1,140 passed / 32 failed; trace JSONL evidence job still running.
- COMMAND 20-E `45915411562`: IN_PROGRESS; storage-persistence passed, complete-evidence pending.

Shard totals: test-0 272/6 failed; test-1 173/4; test-2 199/5; test-3 128/4; test-4 153/7; test-5 215/6. Observed failure families: Home/Center initialization timeouts, Backup/Restore timeouts, `Reentrant call to runAsync() denied`, RTL swipe `pumpAndSettle timed out`, and passphrase expected `memory-only-secret` but actual null. These failures have not yet been root-cause-resolved; no tests were weakened or removed.

Issue #3646 / COMMAND 97-R remains OPEN / NOT ACCEPTED. Stop, Follow-up, Snooze and Complete semantics are defined in the Issue, but the dedicated four-action UI and device acceptance are not proven.

**Acceptance:** NOT ACCEPTED. **Release:** NO-GO. These results are tied to the stated source SHA and do not transfer to later commits. The following audit-document commits do not constitute a product fix or acceptance. Main remains unchanged; no merge, release, deployment, branch deletion, PR closure, force push or production-data migration was performed.


## 2026-11-28 — live superseding evidence for existing P0 data records (no new defect IDs)

This checkpoint updates the existing ARC-DATA-001, DB-RESTORE-001, ARC-M2M-001 and SQLITE-80D-05 records. It does not create parallel issues.

- Candidate SHA: a420c89f06c598ed17b9def38efebd9108618c90; PR #3495 OPEN / DRAFT / UNMERGED; Main remains read-only at 45e4202b03a434459e4c021a04efa7e8396359db.
- ARC-DATA-001: commit fff59f6b3c5bad6746e271ef42d2c505cce1b368 removes TaskStore's direct DELETE/INSERT of project_items; ProjectStore is the sole writer. TaskStore now defers FK checks during its transactional full rewrite so unchanged Task identities can be reinserted; omission of a referenced Task must fail COMMIT and roll back. A file-backed trigger-guarded test covers ownership and rollback. Status: IMPLEMENTED / exact-SHA regression pending.
- DB-RESTORE-001: commits a48488ff89ec01d880548d267b66389c28c13d00 and a420c89f06c598ed17b9def38efebd9108618c90 replace collection-wide Project deletion/recreation with in-place upserts for matching IDs. Omitted itemIds preserves existing Task membership. Projects absent from the incoming snapshot are deleted only after checking project_items, center_projects and project_categories; any edge blocks the operation and transaction rollback preserves the prior graph. File-backed regression test seeds both M2M edges, verifies metadata/membership preservation, then verifies deletion rejection and FK integrity. Status: IMPLEMENTED / exact-SHA regression pending.
- ARC-M2M-001: CenterStore has CRUD for center_projects. In the inspected branch service inventory, no canonical project_categories CRUD/read service was found; migration creates the table, but that is not a product capability. Keep this item PARTIAL; complete caller inventory before adding an owner.
- Current-SHA workflow evidence at checkpoint: Build 46116776194 running; COMMAND 20-E 46116776165 running; Device Smoke 46116776170 running; Follow-up File Persistence 46116776176 SUCCESS; Governance 46116776167 SUCCESS. No acceptance inference from pending runs.
- Previous Device Smoke 46115088811 passed 7/7 on parent SHA fff59f6...; it is not current-candidate proof.
- No production database was accessed or modified. No tests were removed, disabled, weakened or had timeouts increased. Product acceptance remains NOT ACCEPTED; release remains NO-GO.

Next: poll all current-SHA jobs; inspect the targeted graph restore and TaskStore ownership test results; then continue the existing M2M consumer-parity blocker without adding a duplicate persistence owner.


## 2026-11-28 — superseding CI/test-fixture evidence (existing records only)

This entry updates the existing ACC-CI-001, ACC-DEVICE-001, ARC-DATA-001 and DB-RESTORE-001 records; no parallel defect IDs are introduced.

- Current candidate: `c51411fcb2019ad733c6fdcf700d94bfdee17a13`; PR #3495 OPEN / DRAFT / UNMERGED; Main remains read-only.
- Parent SHA `9a37b282...` Build run `46117138055` failed all six quality shards. The logs establish fixture/runner defects in fake-frame waiting and NativeDatabase setup; they do not establish a production SQLite deadlock. The separate RTL swipe settle failure remains unresolved.
- Six test-only commits correct the waits, explicit executor open, and Home Restore runner. Status: COMMITTED / NOT VERIFIED pending exact-SHA CI.
- Device Smoke 7/7, Governance and Follow-up persistence passed on `9a37b282...` only. COMMAND 20-E storage-persistence passed, but complete-evidence remained IN_PROGRESS at last poll. None is current-HEAD evidence.
- No current-SHA workflow run was returned for `c51411f...`. Do not mark ACC-CI-001 or ACC-DEVICE-001 green. Next: obtain exact-SHA Build, targeted tests and full COMMAND 20-E evidence; then continue existing M2M and D01–D05 blockers.


## Superseding evidence poll — 2026-11-28 — prior code SHA 9a37b282bf2b2ef8218357c357b4927606efd349

- COMMAND 20-E run `46117137975` is now COMPLETED / FAILURE. Evidence collection itself is COMPLETED; overall verdict is NO-GO because the exact-SHA Build gate is not successful.
- COMMAND 20-E storage-persistence job `140893371704` SUCCESS. Its ProjectStore file-persistence, Calendar process-restart parity, and cleanup verification gates all report PASS.
- Device Smoke run `46117138005` SUCCESS across all seven scenarios. Follow-up File Persistence `46117138064` SUCCESS. Governance Validation `46117137988` SUCCESS.
- Build run `46117138055` has Analyze SUCCESS and Debug/Release APK jobs SUCCESS, but all six quality shards FAILED; its trace JSONL evidence job was CANCELLED and the workflow conclusion is CANCELLED. These are all evidence for SHA `9a37b282...` only.
- This poll supersedes the earlier note that COMMAND 20-E complete-evidence was still in progress. It does not alter the status of the later test-only candidate `c51411f...` or the current docs-inclusive branch tip; neither has current-SHA workflow evidence.

## 2026-11-28 — MASTER EXECUTION 178-R / encrypted Backup trace gap (#3671)

- Existing defect: Issue #3671. Failing candidate: `7241842aced02eb6ee24ccaaf89af5c0b6d897fa`; Build run `45025576717`, quality/test-0 job `137217755005`. `test/backup_page_encryption_ux_test.dart — encrypted backup requires matching non-empty confirmation` timed out after 10 minutes. The log contains 198 passed / 1 failed in that shard and no stack identifying the awaited stage.
- The run's artifacts were inspected: only Debug and Release APK artifacts existed; no per-shard Backup JSONL artifact was available. Device Smoke `45025576857`, Governance `45025576757`, and Follow-up File Persistence `45025576722` succeeded on that older SHA. COMMAND 20-E `45025576789` failed its complete-evidence gate although storage-persistence succeeded. None of these results transfers to later SHAs.
- Source inspection found the existing privacy-safe trace facade already wraps the Backup page and its stages (`backup.page`, password request/confirmation, store loads, manager write, busy reset and completion callback). The Build workflow only ran the independent trace contract lane; it did not attach the JSONL writer to the six quality shards. Thus the failing encrypted Backup test could not produce its own downloadable trace.
- Implemented on the canonical branch:
  - `c8a420de7e265c2f5421a6df243a39115688e1a7`: exception messages are now omitted from JSONL (exception type remains), preventing arbitrary exception text from leaking passphrases, personal content, paths or database details.
  - `5612b7942640a7872d0bdd51bd5809756bcaa918`: trace regression asserts exception messages are null.
  - `04264807bdbf43e4b92d322b89df8dd6afa1f058`: each Build test shard gets its own JSONL sink and, under `always()`, records SHA/run/lane/outcome metadata and uploads its trace directory even when the test command fails. No synthetic JSONL is created.
- No Backup product behavior, encryption, persistence, assertions, test selection or timeout was changed. No tests were executed in this environment; no Flutter/Dart SDK or workflow-dispatch action is available. Commit workflow lookup for `0426480...` returned no associated run at poll time.
- Status: TRACE COLLECTION IMPLEMENTED / NOT VERIFIED; ROOT CAUSE NOT VERIFIED; encrypted Backup acceptance NOT ACCEPTED.
- Next: obtain exact-head Build on the final docs-inclusive SHA; download `arvin-test-trace-test-0-<run_id>`; find the first START without END; only then repair the actual blocked stage. Preserve invalid-password no-write, exactly-one-write success, exception recovery and busy-state release tests.


## Issue #3671 — live evidence addendum (2026-11-28, SHA 59c29195)

- Current canonical HEAD: `59c29195e715b4095ed82191ae35891bfe51eafd`; PR #3495 remains OPEN / DRAFT / UNMERGED.
- Build `46137910356`: Analyze PASS; Debug/Release APK verification PASS; shard 5 FAILURE (154 passed / 7 failed); shards 0–4 CANCELLED; trace JSONL job CANCELLED. Device Smoke `46137910386` and Follow-up Persistence `46137910349` PASS. COMMAND 20-E `46137910377` collected evidence but returned NO-GO.
- Two Backup UX tests timed out: legacy backup preserves local Projects; passphrase remains operation-scoped. The Center↔Project store test and TaskStorageLock native-I/O test also timed out. Two Home RTL swipe tests failed at `pumpAndSettle`; Home card layout test timed out.
- The logs show cleanup runner phases reaching completion, but do not identify the first blocked product/queue stage. Root cause remains NOT VERIFIED. Do not infer an encryption defect or change production Backup semantics from these timeouts.
- Current HEAD does not configure per-shard `ARVIN_TRACE_OUTPUT` or always-upload a test-5 trace artifact; the Build artifact list contains only APKs and the separate aggregate trace artifact. The earlier per-shard trace implementation at `0426480...` is not active in current `build.yml`.
- Next evidence action: restore privacy-safe per-shard trace output/upload on the same Build test shard, reproduce test-5, then repair the first proven incomplete operation. Keep existing assertions, six-shard selection, 10-minute test timeout and 20-second operation watchdog unchanged.
- Status: ROOT CAUSE NOT VERIFIED; BACKUP ACCEPTANCE NOT ACCEPTED; NO-GO.


---

## LIVE SOURCE RECONCILIATION — 2026-11-30 — AUD-2026-11-30-001

The older snapshots above are historical. Current canonical branch is PR #3495 / `recovery-02/main-based-integration`; code SHA audited: `6be012daa2415af1a8c2d263999a1dcb27d3fe8c`. Main is read-only at `45e4202b03a434459e4c021a04efa7e8396359db`.

### Corrected implementation facts
- Center model, CenterStore, Center Management and Center↔Project edge operations exist.
- ProjectCategoryStore and ProjectStore.upsertWithCategories exist; TaskStore persists optional Center/Project/Category links and validates graph compatibility.
- Task Editor exposes Center selection; Quick Capture does not; Task Detail does not show the linked Center.
- ProjectStore still hydrates Task membership from legacy `project_items`; complete canonical graph hydration and consumer parity are not accepted.
- Home filter enum contains Center, but the filter-sheet comment still specifies four dimensions and HomeFilterMembership has no Center matcher. End-to-end fifth filter remains open.
- Notebook page/repository, Person Directory page and Report Center page exist. Notebook uses the canonical Category catalog; Report filters currently include Project/Category/Tag/Person but not Center.
- No runtime Template implementation/store/page was found under `lib/` on this candidate.
- Calendar Provider workflow and seven-scenario Device Smoke succeeded on code SHA 6be012d; real-phone acceptance and two-destination migration remain separate.
- Production backup uses the existing encrypted portable JSON service. Independent SQLite A→B restore, repeated restore, rollback and full M2M parity remain unproven.

### Current exact-SHA workflow snapshot — code SHA 6be012d
- Build 46387904004: IN PROGRESS (Analyze + Debug/Release APK succeeded; six test shards and trace evidence pending).
- Device Smoke 46387904112: SUCCESS (7 scenarios).
- Calendar Provider 46387903952: SUCCESS.
- Follow-up Persistence 46387903819: SUCCESS.
- COMMAND 20-E 46387903802: storage-persistence SUCCESS; complete-evidence IN PROGRESS.
- Governance 46387903875: SUCCESS.
- Zero Dollar Environment Smoke 46387894169: environment verification FAILURE; not classified as product failure.

### Active work — reuse these existing Issues
- P0 CI/data safety: #2102, #3458, #3641.
- P0 M2M/Center/Home/ontology: #3550, #2580.
- P0 independent backup and encrypted timeout: #3619, #3671.
- P0 installed-device regression: #1901.
- P1 Reminder window: #3646.
- P1 Repeat/Checklist architecture: #2254.
- P1 Report Center: #2385.
- Product-wide Calendar acceptance: #516 and #2102.

The detailed ordered queue, IDs AUD-CI-001 through AUD-RELEASE-001, evidence boundaries and non-duplication rules are in `MASTER_EXECUTION_REGISTRY.md` (registration commit `df3c60a4d68ad839cdee90b9c966c57131ccc181`). Do not create parallel Issues or duplicate stores.

PR #3463 is non-canonical (base is a non-Main feature branch); its changes must not be counted as accepted on PR #3495. Product acceptance remains NOT ACCEPTED; Release remains NO-GO.


---

## LIVE SUPERSEDING BLOCKERS — 2026-12-01 — code SHA \`acb9263140c648910de5106d6db1e377e8161802\`

Older entries above are historical where their source claims conflict with this update.

### Corrected source facts (do not duplicate implementation)
- Project creation duplication in #3458 is superseded: Wave2 delegates to TaskProjectAssignmentService.
- Quick Capture Center selector, Task Detail Center display, Home five filters and Next Action primary navigation exist in current source.
- Report Center Center filters exist.
- Reminder Window/four actions exist; actual notification-origin OS launch and physical-device lifecycle acceptance remain open.
- Project↔Category writer alias/recursive dispatch was corrected in \`acb926...\`; exact-SHA regression proof pending.
- Main v7 → canonical branch v9 migration remains NOT ACCEPTED.
- Release variant still uses debug signing; official signer/keystore and release artifact acceptance remain BLOCKED.

### Current exact-SHA gate state
See the superseding exact-SHA record in \`CURRENT_STATE.md\` and \`MASTER_EXECUTION_REGISTRY.md\`: Build, Device Smoke, Calendar Provider and COMMAND 20-E are not complete on \`acb926...\`. Governance and Follow-up Persistence succeeded only for their named gates. No aggregate PASS.

### Remaining work owners — existing Issues only
- **P0:** exact-SHA Build/Device/COMMAND 20-E and release gate #2102; sequential v7→v9 migration/data parity #3458/#3641; M2M and ontology #3458/#3550/#2580; independent physical A→B backup/restore and rollback #3619; encrypted backup trace/completion #3671; historical regression reconciliation #1901; official APK signer.
- **P1:** Center lifecycle/physical RTL #3550; Reminder OS-origin/lifecycle #3646; Calendar two-destination/physical acceptance #516; Repeat/Checklist #2254; Report Center #2385; Notebook/People taxonomy and persistence #2580/#1901; missing runtime Templates (REV10 TEMPLATE-001); app-wide RTL/Vazirmatn/accessibility.
- **P1 governance:** reconcile PR #3495's 1,092 commits ahead / 0 behind and metadata 420 changed files (+97,440/−3,001) with the compare endpoint's 300 returned file entries; audit unique commits and historical PR/branch dependencies before merge/cleanup.

The stable action IDs AUD-CI-001 through AUD-REPO-001 and exact closure criteria are in \`MASTER_EXECUTION_REGISTRY.md\`. Continue existing Issues; do not create duplicate Issues, stores, services or PRs. Main remains read-only; product acceptance NOT ACCEPTED; release NO-GO.


---

## LIVE ISSUE STATUS — 2026-12-02 — async regression checkpoint 983d8d4

This is a live status addendum to the existing Issue owners; it creates no new Issue and supersedes older 'current' labels above where they conflict.

- Canonical code SHA: '983d8d411a39e25e2ded69e4072e3806c47269ff', PR #3495 / 'recovery-02/main-based-integration'. Main '45e4202b03a434459e4c021a04efa7e8396359db' remains read-only.
- Build #46840054841 FAILED: Analyze + Debug/Release APK SUCCESS; trace JSONL job FAILURE; quality shards cancelled. Center/Home/Backup regression suites returned non-zero. Exact first Center failure: 2-minute timeout in 'creates, searches, edits and sorts Centers'; subsequent Guarded function conflict reports pending pump from waitForRealAsync. Backup reports repeated Guarded function conflicts. Root cause NOT ISOLATED.
- Device Smoke #46840054884 SUCCESS 8/8; Calendar Provider #46840054739 SUCCESS; Follow-up File Persistence #46840054633 SUCCESS; Governance #46840054810 SUCCESS.
- COMMAND 20-E #46840054722: storage-persistence SUCCESS, complete-evidence FAILURE, overall NO-GO.
- Existing owners remain: #2102 (Build/release), #3458/#3641 (migration/data parity), #3550/#2580 (M2M/Center/taxonomy), #3619 (independent backup/restore), #3671 (encrypted Backup/trace), #1901 (historical regression), #3646 (Reminder), #516 (Calendar), #2254 (Repeat/Checklist), #2385 (Reports). Do not open duplicates.
- Next bounded action: isolate TaskStorageLock caller-Zone completion and waitForRealAsync pending pump; inspect Home and Backup first failure separately. Preserve all assertions, timeout values, test selection, data paths and production semantics.
- Runtime Templates remain missing and require an approved contract before implementation. Official release signing remains blocked by debug signing configuration.
- Product acceptance NOT ACCEPTED; Release NO-GO. No Main write, merge, release, deployment, production-data operation, force-push, history rewrite or test weakening.


## LIVE RECONCILIATION — 2026-12-03

### Home five-filter status correction
The old 2026-11-17/19 wording “complete the five-filter Home implementation / Center is absent” is superseded as a current source-status statement. Candidate `cd90754f81bece22ed9e95a70368fe5f63e09ee7` contains all five Home filters, including Center selection/search/chip/no-Center/apply/clear and actual Task-projection filtering. Current widget-test source covers the key Center and OR/AND interactions. Remaining issue is exact-SHA execution and device/visual acceptance; do not create a duplicate Center implementation issue.

### Exact candidate gates
- Build run `47136655555`: Analyze SUCCESS (`144360534849`); test-1 IN_PROGRESS (`144360534975`); other test shards and APK jobs queued at last poll.
- Device Smoke `47136655748`, COMMAND 20-E `47136655738`, Calendar Provider `47136655765`, Governance `47136655763`, Follow-up Persistence `47136655441`: no terminal PASS observed at this checkpoint.
- Official release signing remains blocked until protected signing secrets are configured and the exact certificate verification succeeds.
- Issue #2102 and PR #1901 remain open; full compare-range review and full migration/backup restore parity remain open.
