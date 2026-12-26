# HANDOFF — 2026-11-28

> **SUPERSEDED HANDOFF — 2026-12-16:** This 2026-11-28 checkpoint is historical evidence, not the live next-action source. Read `docs/AI_HANDOFF_CURRENT_FA.md` and `docs/governance/README.md`, then fetch current GitHub state. Current high-priority owner decision: DEC-022 (Task Timeline = Follow-up History), tracked by Issue #3877 on PR #3495. The current code audit found the timeline service still mixes Task timestamps/reminder with FollowUps; do not claim completion until the code and exact-SHA tests are corrected.

- Repository: mobinpda-lab/Arvin-clean
- Branch: recovery-02/main-based-integration
- Candidate SHA at checkpoint: c51411fcb2019ad733c6fdcf700d94bfdee17a13
- Main: 45e4202b03a434459e4c021a04efa7e8396359db (read-only)
- PR #3495: OPEN / DRAFT / UNMERGED.
- Product acceptance: NOT ACCEPTED. Release: NO-GO.

## Verified source changes (verification still pending unless stated)
1. fff59f6b3c5bad6746e271ef42d2c505cce1b368: ProjectStore is sole writer of project_items; TaskStore's full Task rewrite no longer mutates the join table; deferred FK validation protects referenced Task identities. Trigger-guarded file-backed test added.
2. a48488ff89ec01d880548d267b66389c28c13d00: Project restore upserts matching Project IDs in place and guards deletion against Task/Center/Category edges; file-backed graph test added.
3. a420c89f06c598ed17b9def38efebd9108618c90: canonical insert helper reused for new Projects; deletion-block message generalized.

## Current exact-SHA workflows
- Build: 46116776194 — in progress.
- COMMAND 20-E: 46116776165 — storage-persistence in progress.
- Device Smoke: 46116776170 — in progress.
- Follow-up File Persistence: 46116776176 — SUCCESS.
- Governance Validation: 46116776167 — SUCCESS.
- Parent fff59f6... Device Smoke 46115088811 completed 7/7, but is not evidence for this SHA.

## Next actions — one lane, no duplication
1. Poll all current-SHA runs. Inspect exact failed/passed jobs and the two new ProjectStore regression assertions. Do not infer PASS from queued/in-progress or parent-SHA runs.
2. Resolve the async runner root cause from completed exact-SHA logs; keep timeouts and assertions intact.
3. Continue ARC-M2M-001: inventory every Project/Category consumer and find the single missing/approved project_categories owner before implementation. CenterStore already owns center_projects; do not create duplicate Center storage.
4. Continue D01–D05 data preservation and physical backup/restore acceptance on disposable file-backed databases; never experiment destructively on user DBs.
5. Update this handoff and registry after each meaningful commit; all final gates must match one exact SHA.

## Protected boundaries
- No writes to Main; no merge/release/deployment.
- No production database mutation, branch deletion, history rewrite or force push.
- No duplicate store/repository/registry/test inventory.
- Preserve IDs, unknown metadata, graph edges, reminders, follow-up history and backups.


## Live continuation checkpoint — 2026-11-28 — candidate c51411fcb2019ad733c6fdcf700d94bfdee17a13

- Main remains `45e4202b03a434459e4c021a04efa7e8396359db` (read-only).
- Canonical branch `recovery-02/main-based-integration`; PR #3495 remains OPEN / DRAFT / UNMERGED.
- Code candidate SHA before the documentation-only continuity commits: `c51411fcb2019ad733c6fdcf700d94bfdee17a13`.
- Six test-only commits were added on the authorized branch:
  - `f0100e423158e69f59ecb14a76c626300355187a` — real-clock bounded wait helper in `test/support/flutter_async_cleanup.dart`.
  - `39ac4139c1882f83a5a98045e90db1ca8baa2a3f` — Home widget test waits use the shared helper.
  - `d3ef28f99ca723323a15432cb987f18fdf5e7f86` — Center widget test waits use the shared helper.
  - `bd53ec261e8d3eb6d65af5f3d04fc2fc3270e48c` — Backup widget test waits use the shared helper.
  - `d4b4cdf4dc96f2226dc0d171737e478105b6725d` — TaskStorageLock test uses the shared wait and explicitly opens each NativeDatabase executor before SQL.
  - `c51411fcb2019ad733c6fdcf700d94bfdee17a13` — Home restore widget test installs the native async runner and resets it after DB teardown.
- No production source, schema, user data, assertions, test selection or timeout limit was changed. The 20-second wait is now based on a Zone.root wall-clock timer rather than 1,200 rapidly simulated frames.

### Evidence and limits
- Prior exact-SHA Build on `9a37b282bf2b2ef8218357c357b4927606efd349`, run `46117138055`: Analyze and Debug/Release APK jobs SUCCESS; all six quality shards FAILURE; trace JSONL evidence CANCELLED. The failing logs show Home/Center/Backup native work completing after the old FakeAsync frame-loop timeout, a missing `ensureOpen()` in the TaskStorageLock native test, and Home Restore running without the test Runner.
- One separate RTL swipe `pumpAndSettle` failure remains unclassified and must not be hidden by the helper repair.
- On the same prior SHA: Device Smoke `46117138005` SUCCESS (7/7); Governance `46117137988` SUCCESS; Follow-up File Persistence `46117138064` SUCCESS. COMMAND 20-E `46117137975`: storage-persistence SUCCESS; complete-evidence was still IN_PROGRESS at the last poll.
- For current SHA `c51411f...`, the commit-workflow query returned no associated runs. Therefore the new test changes are COMMITTED / NOT VERIFIED; no current-SHA Build, test, lint or device PASS is claimed.
- No local Flutter/Dart SDK is installed in this execution environment, and no workflow-dispatch action is exposed here. GitHub file writes succeeded, but they do not provide a test result.

### Remaining P0 / next execution
1. Obtain Build and targeted test evidence on exact SHA `c51411f...`; inspect whether the real-clock helper resolves the six-shard failure family without regressions.
2. Diagnose the independent RTL swipe `pumpAndSettle` failure.
3. Re-poll COMMAND 20-E and complete its evidence gate on a single final SHA.
4. Continue ARC-M2M-001 caller inventory for Project↔Category; do not create a duplicate Store before confirming no existing owner.
5. Continue D01–D05 migration, backup, restore and rollback acceptance on disposable file-backed databases only.

Product acceptance remains NOT ACCEPTED. Release remains NO-GO. No Main write, merge, release, deployment, destructive production DB operation, branch deletion, history rewrite or force push was performed.


## Superseding evidence poll — 2026-11-28 — prior code SHA 9a37b282bf2b2ef8218357c357b4927606efd349

- COMMAND 20-E run `46117137975` is now COMPLETED / FAILURE. Evidence collection itself is COMPLETED; overall verdict is NO-GO because the exact-SHA Build gate is not successful.
- COMMAND 20-E storage-persistence job `140893371704` SUCCESS. Its ProjectStore file-persistence, Calendar process-restart parity, and cleanup verification gates all report PASS.
- Device Smoke run `46117138005` SUCCESS across all seven scenarios. Follow-up File Persistence `46117138064` SUCCESS. Governance Validation `46117137988` SUCCESS.
- Build run `46117138055` has Analyze SUCCESS and Debug/Release APK jobs SUCCESS, but all six quality shards FAILED; its trace JSONL evidence job was CANCELLED and the workflow conclusion is CANCELLED. These are all evidence for SHA `9a37b282...` only.
- This poll supersedes the earlier note that COMMAND 20-E complete-evidence was still in progress. It does not alter the status of the later test-only candidate `c51411f...` or the current docs-inclusive branch tip; neither has current-SHA workflow evidence.

## Live continuation — 2026-11-28 — encrypted Backup trace remediation

- Canonical route: PR #3495 / `recovery-02/main-based-integration`; Main remains read-only at `45e4202b03a434459e4c021a04efa7e8396359db`.
- Latest code commit in this batch: `04264807bdbf43e4b92d322b89df8dd6afa1f058`. Trace privacy/test commits immediately before it: `c8a420de7e265c2f5421a6df243a39115688e1a7`, `5612b7942640a7872d0bdd51bd5809756bcaa918`.
- Existing Issue #3671 is the active P0. Its older candidate `7241842aced02eb6ee24ccaaf89af5c0b6d897fa` failed Build run `45025576717`: encrypted Backup confirmation test timed out after 10 minutes; the shard log reported 198 passed / 1 failed. The run had no per-shard trace artifact (only Debug/Release APK artifacts).
- Implemented: per-shard JSONL tracing in Build test jobs; exact-SHA/run/lane/outcome metadata; artifact upload with `always()`; exception messages removed from trace events while retaining exception type. No Backup behavior, test assertion, timeout or data path changed.
- Verification: NOT VERIFIED. No associated workflow run was returned for code SHA `0426480...` at poll time; no local Flutter/Dart SDK or workflow-dispatch action is available here. The older Device Smoke/Governance/Follow-up successes and COMMAND 20-E failure remain scoped to the older candidate.
- Root cause of Backup timeout: NOT VERIFIED. Do not change Backup internals until a trace artifact identifies the first START without END.
- Next exact action: obtain Build on the final docs-inclusive head; download `arvin-test-trace-test-0-<run_id>`; inspect operation sequence and correlation; repair only the first proven blocked stage; rerun encrypted Backup, negative-passphrase no-write, exactly-one-write, exception recovery, busy-state release and all six shards.
- Product acceptance: NOT ACCEPTED. Release: NO-GO. No Main write, merge, release, deployment or production database operation.


## Handoff — 2026-11-28 — continue from live HEAD 59c29195

- Use PR #3495 only; branch `recovery-02/main-based-integration`; Main `45e4202b03a434459e4c021a04efa7e8396359db` is read-only.
- Last verified HEAD: `59c29195e715b4095ed82191ae35891bfe51eafd`.
- Exact-SHA evidence: Governance `46137910354` PASS; Follow-up persistence `46137910349` PASS; Device Smoke `46137910386` PASS (7 scenarios); Build `46137910356` CANCELLED with shard 5 FAILURE (154 passed / 7 failed) and shards 0–4 cancelled; COMMAND 20-E `46137910377` NO-GO although ProjectStore, Calendar restart and cleanup gates passed.
- Active P0 remains Issue #3671. Current Build does not emit per-shard JSONL for test-5; restore this diagnostic path first, with no passphrase or user-data logging. Then isolate the FakeAsync/RealAsync completion handoff; handle Home pumpAndSettle failures independently.
- Do not raise timeouts, weaken assertions, delete tests, alter Backup semantics, or create a parallel trace framework. Do not call product acceptance complete from APK or Device Smoke alone.
- Next exact action: restore per-shard trace capture on the authorized branch, run the affected shard and full Build, inspect operation START/END/ERROR by correlation ID, then implement only a proven fix and rerun all required gates on the same SHA.
- No code changes or commits were made in the preceding forensic pass. Release remains NO-GO; no merge, release, deployment or production DB operation is authorized.


## Superseding forensic checkpoint — 2026-11-28 — exact SHA 59c29195

- Exact-SHA runs: Build `46137910356` (workflow conclusion CANCELLED; quality shard test-5 FAILED with 154 passed / 7 failed; shards 0–4 cancelled); COMMAND 20-E `46137910377` (NO-GO); Device Smoke `46137910386` SUCCESS (7 scenarios); Governance `46137910354` SUCCESS; Follow-up File Persistence `46137910349` SUCCESS.
- COMMAND 20-E storage-persistence job succeeded, including ProjectStore file persistence, Calendar SharedPreferences fresh-process restart parity and cleanup. Its complete-evidence gate returned NO-GO because the exact-SHA Build gate was not successful. Do not relabel this as a Calendar persistence failure.
- Build test-5 has seven failures: two Home RTL interaction tests fail at `pumpAndSettle` (Home test lines 511 and 569); five timeout failures affect Backup legacy-restore preservation, Backup operation-scoped passphrase, Center management, TaskStorageLock native I/O, and Home card text growth. Preserve all assertions and existing timeouts.
- The trace artifact `arvin-trace-59c29195e715b4095ed82191ae35891bfe51eafd-46137910356` exists and matches this SHA/run. It contains a two-record JSONL trace for `test.file_sink`, a generic trace test log, and `center.log`; it does NOT contain per-operation Backup/Center/Home traces for the failing tests. Thus the older wording “no trace artifact exists” is superseded: an artifact exists, but it does not capture the failing product/test operations.
- In `center.log`, the TaskStorageLock helper emits every phase through `fake_async_cleanup_complete` before the affected widget tests time out. The cleanup handoff itself is therefore not established as the current root cause for those cases. Do not repeat or broaden the helper repair without new evidence. The exact blocking await after the helper remains NOT VERIFIED.
- The two RTL failures are independently classified as `pumpAndSettle timed out`; they are not proof of storage failure. Diagnose the live animation/interaction path without replacing assertions or hiding animations.
- Next safe action: add/restore privacy-safe per-test JSONL trace capture to the existing Build test-shard evidence path (no second trace framework; never log passphrases, user content or database rows), then obtain a new exact-SHA Build. Identify the first unmatched START/END for Backup and Center before changing product code. Diagnose Home RTL interaction separately. Keep test selection and timeout limits unchanged.
- Product/data blockers remain: one canonical SQLite schema/migration/executor/store path; full Main v7 historical migration and relationship parity; Center↔Project and Project↔Category single-owner integration; independent-file Backup/Restore/rollback; remaining product UI/feature acceptance. These are not cleared by APK or Device Smoke.
- No product source, schema, user database, assertions or test timeout was changed in this forensic pass. Main remains read-only; PR #3495 remains the only development route and must remain OPEN / DRAFT / UNMERGED. Release remains NO-GO.


## Architecture consolidation checkpoint — 2026-11-28

- The approved target is now recorded at the top of `docs/architecture/DATABASE_SCHEMA_DESIGN.md` and `docs/architecture/DATABASE_RELATIONSHIP_CONTRACT.md`; the former conflicting working-draft content is retained below as historical reference.
- Architecture documentation commits: `544db18b779860d9c8a1b068bbd6528f5b64f4f0` (single owner-approved SQLite target) and `343b0eb4514acfa8683d6419033db4227e3bc6a2` (relationship ownership reconciliation). Both documents were read back from the authorized branch and their new sections verified.
- Owner-approved semantics carried forward: one local SQLite source of truth; Center↔Project M2M; Project↔Category M2M; Task→Center/Project/Category independently optional 0..1; Task↔Tag M2M; no ProjectExecution aggregate; Task due date, TaskReminder, recurrence and Follow-up remain separate.
- Exact source gaps established at branch schema v9: CenterStore owns `center_projects`; ProjectStore still reads/writes `project_items`; TaskStore still owns `taxonomy_categories`; `categories` and `project_categories` exist from v8→v9 migration but have no accepted single CategoryStore/runtime owner. Task also stores nullable `project_id` and `category_id`, so `project_items` and `taxonomy_categories` are competing legacy representations that require lossless reconciliation. Do not delete either table or silently choose among conflicting IDs.
- The canonical target maps `tasks.project_id` as the Task→Project 0..1 assignment, `categories` as the sole Category identity/catalog, and `project_categories` as the sole Project↔Category relation. A single CategoryStore is the intended owner for Category rows and Project↔Category edges; it is not yet implemented/accepted. Existing `project_items` remains migration evidence until every edge is reconciled and independent-file backup/restore, rollback and retry pass.
- The only explicit hierarchy migration inspected is v8→v9; the complete Main v7→current ordered migration ledger and full historical parity remain NOT ACCEPTED. The design docs do not claim code completion.
- On exact docs-inclusive SHA `343b0eb4514acfa8683d6419033db4227e3bc6a2`, the following workflows were observed in progress/pending at the last poll: Governance `46142889010`, Follow-up Persistence `46142889041`, Device Smoke `46142889028`, Build `46142889050`, COMMAND 20-E `46142889004`. Poll these exact runs; do not transfer prior SHA results.
- No product source, schema, production database, test assertion or timeout was changed by these architecture documentation commits. Next implementation lane is the single Category ownership and Project relationship reconciliation, preceded by exact source/consumer inventory and file-backed migration tests. Do not create a second repository or parallel store.


## Exact-SHA evidence checkpoint — 2026-11-28 12:14 UTC — SHA `f6f3f7df2f10882e2f99d7d96b737ec000ff219c`

- COMMAND 20-E run `46142938311`: `storage-persistence` SUCCESS; `complete-evidence` FAILURE / `EVIDENCE_COLLECTION_STATUS=INCOMPLETE` / `COMMAND_20E_OVERALL=NO-GO`. Its downloaded phase artifact verifies exact checkout SHA and three scoped gates: ProjectStore file persistence PASS; Calendar SharedPreferences process-restart PASS (8 links × 4 fields = 32 comparisons across independent processes); cleanup PASS. These do not constitute full backup/restore acceptance.
- Follow-up file-backed SQLite run `46142938331`: SUCCESS.
- Governance run `46142938335`: SUCCESS.
- Build run `46142938299`: CANCELLED; Analyze job SUCCESS, but all six test shards and Debug/Release APK jobs CANCELLED. Partial logs show at least one real test failure before cancellation: `test/backup_page_encryption_ux_test.dart` → `cancelling encrypted backup performs no write`, line 240, finder `backup_passphrase_cancel` absent. Three additional observed `pumpAndSettle timed out` failures in shard 3: `follow_up_office_page_test.dart` / legacy Next Follow-up due filter, `g6_swipe_rtl_acceptance_test.dart` / RTL physical left swipe, and `home_settings_integration_test.dart` / Home More opens Settings. Because jobs were cancelled, this is a partial failure inventory, not a complete test result.
- Device Smoke run `46142938341`: CANCELLED; only scenario preparation succeeded. No device scenario PASS is claimed for this SHA.
- Trace artifacts exist for test shards 0–5, including shard 1; this supersedes the earlier statement that no per-test artifacts existed. The downloaded shard-1 JSONL shows TaskStore/ProjectStore schema installation and load complete successfully before the later test failure. The test's cancellation dialog key exists in the inspected BackupPage source, but the actual reason it was absent at tap time is not yet proven. Do not add the key again or change the assertion; trace the directory-load / backup-entry decision and widget state first.
- The trace evidence and build log are partial because the workflow was cancelled. Do not describe all six shards as failed; their final conclusions are CANCELLED. Do not describe the three pumpAndSettle cases as root-caused.
- Historical migration report `docs/history/command-42-r/MAIN_V7_TO_V20_MIGRATION_REPORT.md` remains BLOCKED: v19 installer not executed against the physical Main-v7 fixture; v20 accepts only v19; no post-migration parity snapshot exists. `docs/history/command-49-r/V19_BACKUP_RESTORE_REPORT.md` remains BLOCKED at non-empty Occurrence parity; controlled failure, physical restore and post-restore reopen were not reached.
- Owner ADR `ADR-2026-11-14-CENTER-PROJECT-CATEGORY-M2M.md` authorizes the two M2M cardinalities and safety constraints, but does **not** designate which Store class owns Project↔Category. Do not state that a specific CategoryStore is owner-approved. Select exactly one runtime owner only after auditing all current consumers and the existing ProjectStore/TaskStore write paths; document it as an implementation decision, not an owner decision.
- The schema source inspected at the canonical branch is `G1DriftSchema.version = 9`. The historical v20 migration source exists on another historical PR lineage, but it is not the accepted schema implementation on this branch. Do not call current schema v20.
- No production source, user database, schema or test was changed by the above evidence review. The architecture addenda remain design/target documentation, not implementation acceptance. Main stays read-only; PR #3495 stays OPEN / DRAFT / UNMERGED; release NO-GO.

### Next single-lane execution order
1. Use the current exact branch HEAD and trace artifacts to finish first-failure attribution for Backup cancel and the three pumpAndSettle tests. Do not repeat async-runner changes or increase timeouts without proof.
2. Complete one-source inventory of ProjectStore, TaskStore, CenterStore, all consumers, Backup/Restore and migration paths; designate one owner per relation and remove competing writes only after file-backed compatibility tests exist.
3. Reconcile the Main-v7→v19 installer dependency closure, then execute exact v7 fixture→v19→v20 using the actual Dart/Flutter migration code on independent physical files. Capture IDs, row/value parity, unknown JSON keys, NULLs, relation pairs, rollback/retry, backup/restore and Android SQLite behavior.
4. Implement one minimal code slice at a time; keep all assertions and timeouts intact; run full exact-SHA acceptance before advancing to another product slice.


## Exact-SHA continuation addendum — 2026-11-28 — source SHA 1b73d77866b5ba4d106158f4125e94b2cd698937

- Live HEAD at audit start: `1b73d77866b5ba4d106158f4125e94b2cd698937`; Main remains `45e4202b03a434459e4c021a04efa7e8396359db`, read-only. PR #3495 remains the sole development route, OPEN / DRAFT / UNMERGED.
- Build run `46144104659`: Analyze SUCCESS; Debug APK SUCCESS; Release APK SUCCESS; all six quality shards FAILED. Exact shard totals: test-0 182 passed / 23 failed; test-1 160 / 19; test-2 243 / 36; test-3 117 / 16; test-4 202 / 20; test-5 141 / 21. Do not classify all failures as one root cause.
- Device Smoke run `46144104754`: all seven scenarios SUCCESS (quick-capture, calendar, SQL persistence, SQL migration, Home, People, backup-restore).
- COMMAND 20-E run `46144104636`: storage-persistence SUCCESS; complete-evidence was still IN_PROGRESS at the last poll. Follow-up Persistence `46144104691` SUCCESS; Governance `46144104638` SUCCESS.
- Per-shard trace artifacts were downloaded for shards 0, 2 and 5. Parsed events were balanced (each START had an END or ERROR terminal in those artifacts); the observed ERROR events were explicit TaskStorageLock failures/expected error paths. These artifacts do not prove the absence of all async hangs; they do not establish a missing terminal operation as the cause of the many widget-test timeouts. Keep Async/Widget failures separately classified until exact failing test state is reproduced.
- Confirmed migration contract mismatch in `test/services/g1_drift_schema_v7_migration_test.dart`: the file-backed v7 fixture has Task.category='شخصی' and an unambiguous legacy Category catalog row. The migration code correctly maps this independent direct Task→Category assignment to category_id while not creating a Project↔Category edge. The test currently expects category_id NULL, contradicting the approved Task→Category optional relationship and the migration's explicit semantics. Correct only this assertion: compare category_id with the stable Category ID for legacy_name='شخصی'; separately assert project_categories remains empty. Do not change migration behavior or infer M2M edges.
- Other failure-injection tests in `g1_drift_schema_test.dart` and `g1_rev10_hierarchy_v9_file_migration_test.dart` also report injected StateError despite expectLater; their matcher/trace propagation behavior remains a separate unresolved test issue and must not be silently reclassified as success.
- No product source/schema, production database, user data, timeout or assertion has been changed in this audit. The single approved next code slice is the test-contract correction above, followed by exact-SHA CI. Product acceptance remains NOT ACCEPTED; release NO-GO.


## Implementation checkpoint — 2026-11-28 — commit d7066e187b6f588b8c88c5b358a8ef5ea853e355

- Changed only `test/services/g1_drift_schema_v7_migration_test.dart`.
- Corrected the v7 migration acceptance assertion to match the canonical graph contract: a legacy Task category maps to its stable direct `tasks.category_id` identity; this does not imply a `project_categories` edge. The test now asserts both the preserved direct Category ID and an empty Project↔Category join table.
- No migration implementation, schema, user data, production source, timeout, test selection or assertion strength was weakened. The old assertion was inconsistent with the approved Task→Category optional relation and with the migration code already in place.
- This is a test-contract correction only. No local Flutter/Dart SDK is available in this environment; the change is COMMITTED / NOT YET VERIFIED. All CI evidence from source SHA `1b73d77866b5ba4d106158f4125e94b2cd698937` is historical and does not transfer.
- Next: finish this docs-inclusive checkpoint, poll the exact new HEAD Build, all six quality shards, COMMAND 20-E, Device Smoke, Follow-up Persistence and Governance. Keep the separate failure-injection test errors and UI/Async timeouts open; do not infer they are fixed by this assertion correction.


## Live continuation checkpoint — 2026-11-29 — REV10 / REV10.1

- Canonical route: PR #3495, branch `recovery-02/main-based-integration`, OPEN / DRAFT / UNMERGED. Main remains read-only at `45e4202b03a434459e4c021a04efa7e8396359db`. No merge, release or deployment.
- Starting candidate before this documentation reconciliation: `0b6bc8af9ae6cab721d4282af4ae986e86c32a0b`. Diagnostic-only Calendar instrumentation is present in `integration_test/calendar_card_interaction_test.dart`; it does not constitute a Calendar fix.
- Exact-SHA runs at the starting candidate: Build `46279802509` (Debug APK SUCCESS; quality shards 2, 3, 4, 0 IN_PROGRESS; shards 1 and 5 QUEUED; Analyze and Release APK QUEUED); Device Smoke `46279802507` (Quick Capture SUCCESS; Home, Calendar, SQL migration, SQL persistence, People and Backup/Restore QUEUED); COMMAND 20-E `46279802489` (storage-persistence SUCCESS; complete-evidence QUEUED); Governance `46279802504` SUCCESS; Follow-up File Persistence `46279802462` SUCCESS. All these workflow results belong only to the starting candidate and do not transfer to later documentation commits.
- The live PR description still reports #3495 as OPEN / DRAFT / UNMERGED and current HEAD `0b6bc8af...`; re-fetch after this handoff commit and re-run exact-SHA checks.

### REV10.1 source reconciliation
- `lib/task_detail_page.dart` contains Task detail and canonical Follow-up flow, but the inspected current source has no Quick Preset/field-specific preset implementation. The required three-pattern UX is therefore not verified.
- `lib/follow_up_reminder_notification_service.dart` posts a high-importance notification with Task ID payload; `lib/services/follow_up_reminder_delivery_service.dart` projects canonical TaskReminder candidates. Issue #3646's latest recorded audit found no dedicated four-action UI/controller or validated overlay flow. Reuse these foundations; do not add parallel storage or scheduler.
- Product decisions from REV10.1 have been added to `PRODUCT_DECISIONS.md`; this records the owner's decision, not implementation acceptance.

### Highest-priority open work — reuse existing Issues
1. **P0 exact-head regression recovery:** finish Build six shards and Device Smoke on the current SHA; inspect Calendar diagnostic logs for the first actual rendered-list/finder failure. Preserve all assertions and timeouts. If the evidence identifies a production defect, fix it; if it proves a test interaction defect, correct only that test contract without weakening acceptance.
2. **P0 data preservation / Task envelope — #3641:** exact file-backed round-trip for omitted vs explicit NULL/empty values, unknown nested metadata, stable IDs and Reminder identity; SQLite integrity/FK checks on the exact SHA.
3. **P0 independent physical backup/restore — #3619:** real backup from disposable SQLite A and restore to separate SQLite B; verify IDs, relations, catalogs, NULLs, integrity/FKs, repeated-restore idempotency and injected-write rollback. Current integration test `test/integration_task_reminders_migration_backup_test.dart` uses `NativeDatabase.memory()` and same-store restore; it does not satisfy independent A→B acceptance.
4. **P0 schema and relation ownership — #3458 / #3550:** reconcile actual Main-v7 to canonical branch schema path (current branch previously recorded as v9), establish a sequential auditable migration and one write owner for each relationship. Complete Center domain/store/management and Center↔Project + Project↔Category M2M runtime consumers while preserving optional direct Task links. No destructive migration until file-backed parity/rollback passes.
5. **P0 Reminder engine and Floating Reminder — #3646:** implement the four ordered actions over canonical Task/Reminder/Follow-up identities, same-Reminder snooze, duplicate prevention, completion semantics, Android permission/background/reboot fallbacks and real-device acceptance.
6. **P1 Task Details REV10.1:** one-column composition, actionable field rows, contextual field-specific presets, custom selection and independent field writes; preserve Auto-Save, no lost update and process-restart persistence.
7. **P1 Home / entity management:** finish the five official filters (Time, Center, Project, Category, Tag), OR within dimensions / AND across dimensions, multi-select Project and Category, canonical CRUD/archive/restore/dependency-safe management for Center, Project, Category, Tag and Person.
8. **P1 Calendar — #2685 plus current smoke:** complete current Calendar interaction diagnostic and prove tap/long-press semantics, reminder-only behavior, four views/date systems and provider boundaries; physical device evidence remains separate.
9. **P1 Repeat — #2254 / #2605:** occurrence-level completion/checklist/history/progress, immutable past history and boundary correctness, using the existing Task recurrence model.
10. **P1 Notebook / Templates:** independent Note persistence/search/filter/backup; Template scope and deep-clone isolation, checklist reset, Person/Reminder/Recurrence rules.
11. **P1 Reports / PDF — #2385:** extend existing report projection/selection/renderer; complete cross-center aggregation and real Persian RTL PDF/print/share rendering.
12. **P1 design/device acceptance:** Vazirmatn registration and 300/400/500/600/700 typography, brand/card/navigation tokens, 48dp targets, accessibility and seven Device Smoke scenarios on recorded Android hardware/OS.
13. **P1 repository/governance closure:** audit unique commits/open PRs/branches and worker workflow; preserve history; review NIRA independently without modifying it. Main protection and exact-SHA acceptance remain to be evidenced.

### Execution rules
- One canonical route only: PR #3495. Do not create parallel feature PRs or duplicate issues; attach work to the existing issue owners above.
- Main read-only. No merge, release, deployment, production-user DB mutation, destructive deletion or history rewrite.
- Continue independent safe work while unrelated CI lanes run. Do not wait idly for CI; never claim PASS from queued/running or stale-SHA evidence.
- No test weakening, timeout inflation, skipped tests or synthetic production data. Every code result must identify exact SHA, focused tests and remaining risk.


---

## HANDOFF — live audit 2026-11-30 — do not restart from stale PR #3463

**Canonical path:** PR #3495 / `recovery-02/main-based-integration` only. Main `45e4202b03a434459e4c021a04efa7e8396359db` remains read-only. PR #3495 was OPEN / DRAFT / UNMERGED at the audit. Code SHA inspected: `6be012daa2415af1a8c2d263999a1dcb27d3fe8c`. Registry update commit: `df3c60a4d68ad839cdee90b9c966c57131ccc181`.

### First actions for the next session
1. Fetch live PR #3495 HEAD and Main HEAD; do not assume the recorded SHA is still current.
2. Poll Build run 46387904004 and COMMAND 20-E run 46387903802; inspect every failed shard/log and finish complete-evidence. Device Smoke 46387904112, Calendar Provider 46387903952, Follow-up Persistence 46387903819 and Governance 46387903875 succeeded on code SHA 6be012d only.
3. Continue the highest-risk product lane: ordered historical migration + M2M repository/backup parity, using disposable file-backed databases only. Existing work owners: #3458, #3550, #3619, #3671.
4. Wire the real Home Center filter and complete Center UX in Quick Capture and Task Detail; reuse current CenterStore/TaskStore. Do not create another store.
5. Continue only through existing owner Issues: taxonomy #2580, four-action Reminder #3646, Report Center #2385, Repeat/Checklist #2254, regression #1901 and release gate #2102.
6. Templates have no runtime implementation found in the canonical branch; register/define their acceptance before implementation. Do not invent a second storage model.
7. Append new evidence to the existing Master Execution Registry and update this handoff after a meaningful code/test result.

### Important source corrections
CenterStore, Center Management, ProjectCategoryStore, Person Directory, Notebook and Report Center already exist; do not recreate them. ProjectStore still hydrates Task membership from legacy `project_items`; Project/Center/Category relation reads, UI consumers and backup restore are not yet accepted end-to-end. Quick Capture lacks Center selection; Task Detail lacks Center presentation; Report filters lack Center; Home Center enum alone is not proof of a working filter.

PR #3463 is based on a non-Main feature branch and is not the authorized development route. Its commits are not accepted as PR #3495 delivery evidence.

No Main write, merge, release, deployment, production database operation, branch deletion, force-push, history rewrite or test weakening. Product acceptance NOT ACCEPTED; Release NO-GO.


---

## Superseding handoff — 2026-12-01 — current code SHA \`acb9263140c648910de5106d6db1e377e8161802\`

Re-fetch the live PR/branch head before acting. Main remains \`45e4202b03a434459e4c021a04efa7e8396359db\`; PR #3495 remains OPEN / DRAFT / UNMERGED.

### First actions for the next session
1. Read \`README.md\`, \`MASTER_GOVERNANCE.md\`, \`PRODUCT_DECISIONS.md\`, \`CURRENT_STATE.md\`, \`OPEN_ISSUES.md\`, \`ROADMAP.md\`, \`IMPLEMENTATION_LOG.md\`, this file, and \`MASTER_EXECUTION_REGISTRY.md\`. The Registry is the anti-forgetting index; use existing AUD IDs.
2. Fetch the live PR #3495 HEAD and Main HEAD. Do not assume \`acb926...\` remains current after the documentation checkpoint commit.
3. Poll current exact-SHA runs: Build \`46722326965\`, Device Smoke \`46722327268\`, Calendar Provider \`46722327262\`, Follow-up Persistence \`46722326936\`, COMMAND 20-E \`46722327000\`, Governance \`46722326998\`. If HEAD has advanced, these are historical.
4. Inspect each Build shard and trace independently. Previous SHA \`3632a277...\` Analyze failure was the unused SQL-writer import, fixed by \`acb926...\`; its Release failure was Maven HTTP 429. Do not conflate infrastructure failure with product test failure.
5. Continue P0 migration/relationship/backup gates through #3458, #3550, #3619, #3641 and #3671. The restore-order and rollback commits exist, but independent physical A→B restore and complete rollback acceptance are still open.
6. Continue Reminder #3646, Calendar #516, Report Center #2385, ontology #2580, Repeat/Checklist #2254, historical regression #1901 and release gate #2102. Do not create parallel Issues.
7. Do not recreate already-present Center selectors, Task Detail Center display, five Home filter controls, Next Action navigation, Report Center Center filters, Reminder Window or Project creation coordinator. Their end-to-end acceptance remains separate.
8. Treat Templates as a genuine missing runtime capability. Reconcile owner-approved contract before implementation.
9. Fix release signing before any official release candidate: current Gradle release variant uses the debug signing config.
10. Audit the unusually large PR scope (1,092 commits ahead; PR metadata 420 changed files) and historical unique commits before considering merge/cleanup.

### Exact-SHA status at this handoff
- Governance and Follow-up file persistence succeeded on \`acb926...\`.
- Build Analyze succeeded; all six shards and both APK jobs plus trace were in progress at last poll.
- Device Smoke preparation passed; Home and Quick Capture were running; other lanes were queued.
- Calendar Provider and COMMAND 20-E were running.
- No aggregate Build, Device Smoke, COMMAND 20-E, product acceptance or release PASS is claimed.

Product acceptance remains NOT ACCEPTED. Release remains NO-GO. Main remains read-only. No merge, release, deployment, destructive user-data operation, branch deletion or history rewrite.


---

## Superseding live checkpoint — 2026-12-02 — exact HEAD 983d8d411a39e25e2ded69e4072e3806c47269ff

- Live canonical branch tip re-fetched from GitHub: '983d8d411a39e25e2ded69e4072e3806c47269ff' (2026-12-02 08:18:10 UTC commit: 'test(async): verify caller-zone completion and queue drain').
- Canonical PR: #3495 / 'recovery-02/main-based-integration', OPEN / DRAFT / UNMERGED. Main remains '45e4202b03a434459e4c021a04efa7e8396359db', read-only.

### Exact-SHA evidence for 983d8d4
- Build run '46840054841': FAILURE. Analyze SUCCESS; Debug APK SUCCESS; Release APK SUCCESS. Trace JSONL evidence job FAILED because Center, Home and Backup widget regression suites returned non-zero. Trace artifact exists and its JSONL format validation passed. Do not mark the six quality shards as passed: they were cancelled after the trace gate failed.
- Root-cause evidence: Center test 'creates, searches, edits and sorts Centers' timed out at 2 minutes. Trace shows two native runner callbacks completed, but the operation did not return to the test's next stage ('project_seeded' was not emitted). A subsequent 'Guarded function conflict' reports a 'WidgetTester.pump' still pending from 'waitForRealAsync' line 55 when the test framework attempted another pump after timeout. Backup suite reports the same Guarded function conflict in multiple tests. Treat the Guarded conflict as a secondary symptom until the unresolved pending-pump/completion path is isolated.
- Device Smoke run '46840054884': SUCCESS, all eight scenarios: Home, Quick Capture, SQL persistence, SQL migration, Backup/Restore, People, Calendar and Reminder Window.
- Calendar Provider run '46840054739': SUCCESS.
- Follow-up File Persistence run '46840054633': SUCCESS.
- Governance Validation run '46840054810': SUCCESS.
- COMMAND 20-E run '46840054722': overall NO-GO. Storage-persistence phase SUCCESS; complete-evidence failed because aggregate regression evidence was not PASS. Artifact collection completed; do not call the phase PASS the overall command PASS.

### Highest-priority next action — one async-test root-cause slice
1. Reproduce the Center ProjectStore.save / TaskStorageLock path and inspect why waitForRealAsync remains inside its first tester.pump after the runner reports work_complete; determine whether the unresolved completion is from nested store initialization, caller-Zone completion, or an outstanding guarded test API. Use the existing trace writer and preserve all current assertions/timeouts.
2. Inspect Home and Backup logs for the first failure in each suite; do not batch-fix secondary Guarded conflicts without a proven shared cause.
3. Review the new test in 'test/support/flutter_async_cleanup_test.dart' added by '983d8d4': its second test directly awaits TaskStorageLock.synchronized while using a FakeAsync test binding, unlike the first test which uses waitForRealAsync. Verify whether the direct await is valid in this binding; if not, correct the test harness rather than changing production semantics.
4. After the smallest evidence-backed correction, run focused tests and all exact-SHA Build, Device Smoke and COMMAND 20-E gates on the new head. No PASS transfers from '983d8d4' to a later SHA.
5. Keep the independent P0 gates active: Main-v7→canonical-v9 sequential file-backed migration; Center↔Project and Project↔Category ownership/read/write parity; independent SQLite A→B backup/restore with rollback; release signing. Do not divert into new features before resolving this blocker.

### Safety / product status
- This checkpoint is an evidence/handoff update only; no production schema, production data or Main change was made.
- Product acceptance: NOT ACCEPTED. Release: NO-GO.
- No merge, release, deployment, production-user database operation, branch deletion, force-push, history rewrite, test weakening, timeout inflation or skipped test.
- Continue using existing AUD IDs and Issues; do not create duplicate registries, stores, repositories or issue queues.


---

## Product Owner authorization addendum — 2026-12-02

The Product Owner explicitly authorized the assistant to take the actions necessary to complete Arvin, including merge and release. Treat this as explicit authorization for those actions when technically and operationally safe; do not ask for the same permission again.

This authorization does not waive product/data acceptance gates: no merge or release while exact-SHA Build, Device Smoke, COMMAND 20-E, migration/data-preservation, independent backup/restore, release-signing, historical regression and PR-scope reconciliation remain incomplete. No test weakening, timeout inflation, fabricated evidence, destructive production-data operation or unsafe history rewrite. Current status remains NO-GO, so no merge/release was performed in this checkpoint.


---

## Superseding execution checkpoint — 2026-12-02 — test SHA b1fc1df997b22adfb7928c23b06cf139712cd3bb

- Canonical PR #3495 / branch 'recovery-02/main-based-integration'; protected Main remains '45e4202b03a434459e4c021a04efa7e8396359db'.
- Exact latest commit verified: 'b1fc1df997b22adfb7928c23b06cf139712cd3bb', message 'test(async): pump FakeAsync while verifying queued lock completion'. Diff is limited to 'test/support/flutter_async_cleanup_test.dart'.
- Proven test-harness defect corrected: the second test awaited TaskStorageLock.synchronized directly from a testWidgets FakeAsync Zone, whereas the first test used waitForRealAsync. The direct await cannot advance FakeAsync to deliver the caller-zone completion. Both first and second queued operations now use the same pump + real-Zone-yield handshake with independent 2-second operation watchdogs. Assertions 42/43 and queue-drain intent remain; no assertion removed, no timeout enlarged, no production code changed.
- This is a source-level correction; focused execution and exact-SHA CI have NOT yet been observed. fetch_commit_workflow_runs for this SHA returned no PR-triggered run at the time of this checkpoint. Do not claim test or Build PASS.
- The previous Center regression (2-minute timeout before 'project_seeded') remains NOT ROOT-CAUSED. The helper correction addresses the newly added direct-await regression test only; it is not evidence that Center/Home/Backup all pass.
- Prior 983d8d4 evidence remains historical for that SHA only: Build 46840054841 FAILURE; Device Smoke 46840054884 SUCCESS 8/8; Calendar Provider 46840054739 SUCCESS; Follow-up persistence 46840054633 SUCCESS; Governance 46840054810 SUCCESS; COMMAND 20-E 46840054722 overall NO-GO.
- Next: obtain/run focused 'flutter test test/support/flutter_async_cleanup_test.dart' and 'flutter test test/center_management_page_test.dart' on this exact head; then recover current Build/Device Smoke/Calendar/Follow-up/Governance/COMMAND 20-E workflows. If CI has not started, use the repository's supported manual exact-SHA dispatch path only after identifying the actual workflow and input; do not invent a dispatch route.
- Keep P0 gates unchanged: file-backed sequential v7→v9 migration, Center↔Project and Project↔Category ownership parity, independent SQLite A→B backup/restore/rollback, official signing, historical regression and PR-scope reconciliation.
- Product acceptance NOT ACCEPTED; Release NO-GO. No Main write, merge, release, deployment, production data operation, force-push, history rewrite, test weakening or timeout inflation.


---

## Superseding handoff — 2026-12-03 — code head b024b7a

Canonical route remains PR #3495 / `recovery-02/main-based-integration`; Main `45e4202b03a434459e4c021a04efa7e8396359db` remains protected and unchanged. PR #3495 is OPEN / DRAFT / UNMERGED.

### Live exact-SHA evidence for code head `b024b7a0952b2e478568d6ae00f3fb9baaf92401`

- Device Smoke `46964603954`: SUCCESS, 7/7 selected scenarios (Home, Quick Capture, SQL persistence, SQL migration, Backup/Restore, People, Calendar).
- Calendar Provider `46964604092`: SUCCESS.
- Follow-up File Persistence `46964603984`: SUCCESS.
- Governance `46964604072`: SUCCESS.
- Build `46964603992`: attempt 1 was CANCELLED; Analyze and both APK build jobs succeeded, all six test shards/trace aggregation were cancelled after long-running timeouts. Attempt 2 is still IN_PROGRESS at last poll: Analyze + Debug/Release APK succeeded, test-0 is IN_PROGRESS, test-1..5 and trace aggregation are CANCELLED. No aggregate Build PASS.
- COMMAND 20-E `46964603959`: complete-evidence FAILURE because Build regression summary was NO-GO. The actual storage phase passed: ProjectStore file-backed persistence/close/reopen/integrity/FK/relationship checks, Calendar links persisted across independent Android processes for 8 records and 32 field assertions, and cleanup passed. This is not a full COMMAND 20-E PASS and not independent Backup/Restore acceptance.

### Async regression evidence

Build attempt-1 logs show repeated 10-minute timeouts across Backup and Center suites and `pumpAndSettle timed out` in Home, Follow-up and Notebook. The recorded Center reproduction still fails before `project_seeded`. The current helper calls `tester.runAsync` for storage work while `waitForRealAsync` awaits without pumping FakeAsync. This is a focused hypothesis to reproduce, not yet a proven production defect. Keep Center/Home/Backup first failures separate until trace evidence proves a shared cause.

### Highest-priority next action

1. Poll Build attempt 2 and retrieve test-0 logs/trace when available.
2. Execute focused `test/support/flutter_async_cleanup_test.dart` and `test/center_management_page_test.dart` on a fresh exact SHA.
3. Isolate caller-Zone completion / pending-pump behavior before touching production TaskStorageLock semantics.
4. Inspect Home and Backup first failures separately; preserve all assertions and timeouts.
5. Continue P0 gates: sequential Main-v7→branch-v9 migration, Center↔Project and Project↔Category M2M parity, independent Backup→fresh Restore→rollback, official signing, Reminder OS lifecycle, and PR/history reconciliation.

Runtime Templates remain MISSING. Project/Category Home multi-select remains an acceptance gap. Reminder OS-origin and physical-device lifecycle acceptance remain open. Release variant debug signing remains BLOCKED.

**Product acceptance NOT ACCEPTED; Release NO-GO.** No Main write, merge, release, deployment, production database operation, force-push, history rewrite, test weakening, timeout inflation or destructive cleanup. Do not open duplicate Issues/PRs or create duplicate stores/repositories.


---

## Superseding handoff — 2026-12-03 — live canonical HEAD f1855a1

- Use PR #3495 / `recovery-02/main-based-integration` only. PR is OPEN / DRAFT / UNMERGED.
- Live HEAD at checkpoint: `f1855a1c0ebeacbcd948e326d5237752a6b42d53`.
- Main remains `45e4202b03a434459e4c021a04efa7e8396359db`, read-only.

### Exact-head evidence
- Device Smoke `46976282136`: SUCCESS, all seven product lanes: Home, Quick Capture, SQL Migration, SQL Persistence, Backup/Restore, People, Reminder Window, Calendar.
- Calendar Provider `46976282032`: SUCCESS.
- Follow-up Persistence `46976282010`: SUCCESS.
- Governance `46976282036`: SUCCESS.
- Build `46976282103`: CANCELLED; Analyze + Debug/Release APK SUCCESS; six test shards + trace CANCELLED.
- COMMAND 20-E `46976282004`: CANCELLED; storage-persistence SUCCESS; complete-evidence CANCELLED.
- GitHub rejected job reruns (403: containing run already running); do not claim a retry.

### Highest-priority action
The real Main-v7 SQLite fixture and v7→v9 regression tests already exist in source:
- `test/services/g1_drift_schema_real_main_v7_fixture_test.dart`
- `test/services/g1_drift_schema_v7_migration_test.dart`

Do not create a second migration implementation or duplicate test. Trigger exact-SHA Build and inspect these tests' actual result. The current Build was cancelled before providing proof. Historical v7→v19 installer evidence is a separate historical route and must not be conflated with canonical v7→v9 runtime acceptance.

### Follow-on P0 queue
1. Exact-SHA Build six shards + trace and COMMAND 20-E complete-evidence.
2. File-backed Main-v7→canonical-v9 fixture acceptance, including rollback/retry/reopen and original data parity.
3. M2M relationship consumers and independent SQLite A→B backup/restore/rollback.
4. Official Release signing (currently debug signing).
5. Reminder OS-origin/device lifecycle, Home Project/Category multi-select, missing Runtime Templates, historical PR/commit reconciliation.

Keep all assertions/timeouts intact. No Main write, merge, release, deployment, production DB operation, branch deletion or history rewrite. Product acceptance NOT ACCEPTED; Release NO-GO.


---

## Handoff — output-connected ARVIN COMPLETE plan — 2026-12-03

Start from `docs/project-continuity/ARVIN_COMPLETE_OUTPUT_MAP.md`. It is the authoritative map from each completion workstream to its concrete code/docs output, existing GitHub Actions workflow, expected evidence artifact, and acceptance gate.

Do not re-create the plan in another issue or duplicate its requirements. Poll active exact-SHA workflows first; then use the first failed/cancelled gate to choose the next root-cause fix. Do not start overlapping duplicate runs while the existing run is active. Reuse the physical Main-v7 fixture and existing v7→v9 tests. Preserve Main read-only and keep release NO-GO until official signing and all product/data gates pass.


## LIVE HANDOFF — 2026-12-03 — candidate cd90754f81bece22ed9e95a70368fe5f63e09ee7

- Canonical PR #3495 / `recovery-02/main-based-integration`; Main `45e4202b03a434459e4c021a04efa7e8396359db` read-only.
- PR at checkpoint start: OPEN / DRAFT / UNMERGED; 1,195 commits ahead, 440 changed files. Documentation sync changes HEAD; refetch exact SHA and rerun workflows before any further claim.
- Home correction: five filters are implemented in `lib/main.dart`, including Center state, search, active chip, no-Center option, apply/clear and visible Task predicate. Test source covers multi-Center OR, multi-Tag OR, Center+Tag AND, clearing and search. Historical docs stating Center absent are stale. HomeGroupingService has five time groups. Do not duplicate implementation; wait for exact-SHA test outcomes.
- Exact candidate Build `47136655555`: Analyze SUCCESS job `144360534849`; test-1 IN_PROGRESS job `144360534975`; other shards/APK jobs queued. Device Smoke `47136655748`, COMMAND 20-E `47136655738`, Calendar Provider `47136655765`, Governance `47136655763`, Follow-up Persistence `47136655441` non-terminal/no PASS.
- Release signing source is fail-closed and certificate-pinned. Owner must configure the five named repository Actions Secrets; never send keystore/passwords in chat. No production signing acceptance yet.
- Next: poll existing exact-SHA runs (do not duplicate); fix only proven failures; rerun all gates after documentation HEAD moves; continue complete v7→v20 migration and independent restore proof; review all 1,195 commits/440 files; resolve #2102 and #1901 before merge/release.
- Product acceptance NOT ACCEPTED; Release NO-GO. No Main write, merge, deployment, destructive DB action, force push or history rewrite.


---

## SUPERSEDING LIVE HANDOFF — 2026-12-03 — TaskStorageLock test-runner deadlock

### Canonical refs
- PR #3495 / branch `recovery-02/main-based-integration`; Main `45e4202b03a434459e4c021a04efa7e8396359db` remains read-only.
- Code HEAD before this handoff update: `88a81ab4a88991e0160a96f6357326706a9416d8`.
- PR remains OPEN / DRAFT / UNMERGED. No merge, release, deployment or production database operation.

### Confirmed failure evidence — Build run `47161775804`
- Exact tested SHA: `d1754d43c03bf8c4f583835b252dccf094d1e081`.
- Test-4: `Backup page restores Projects and rolls back taxonomy after a late restore failure` timed out at the 10-minute Flutter test limit.
- Test-3: Center Management timed out at 10 minutes. Trace shows `project_store.schema_install` START/END (65 ms), then `task_store.load` START with no terminal event. Home's load-completion watchdog also expired at 20 seconds.
- The failing widget tests install the test-only `TaskStorageLock.setWorkRunnerForTesting` adapter. Production uses `_runInCallerZone`; the observed mutual wait was in the Flutter FakeAsync / WidgetTester.runAsync test adapter, not proof of a production SQLite lock wait.

### Root cause and committed correction
- The test adapter incremented `_activeFlutterAsyncRunners` before waiting for `_fakeAsyncPumpInProgress` to clear. A widget continuation could then wait for the storage Runner while the Runner waited for that same pump to unwind.
- Commit `4a64b619257200ae914ac62b46481b94179eea5e` moves the active-runner increment after the pump handoff. Test-harness coordination only; production lock semantics, assertions and timeouts are unchanged.
- Commit `88a81ab4a88991e0160a96f6357326706a9416d8` changes test-only diagnostic output from `print` to `debugPrint` for analyzer/lint cleanliness. No product behavior change.

### Exact-SHA workflows at code HEAD `88a81ab...`
- Build `47185536644`: QUEUED (six shards, Analyze, trace and Debug/Release APK not terminal).
- Device Smoke `47185536643`: QUEUED.
- COMMAND 20-E `47185536724`: QUEUED.
- Follow-up File Persistence `47185536706`: QUEUED.
- Calendar Provider `47185536619`: QUEUED.
- Governance `47179212227`: SUCCESS on exact code SHA `4a64b619...`; it is docs/code-governance evidence only and not a Build or product gate.
- The earlier `4a64b619...` workflow attempts were cancelled after the subsequent lint-only commit advanced HEAD. They are superseded attempts, not product failures.

### Source audit — reuse existing implementations
- The canonical branch imports and runs `G1OccurrenceMirrorV1Migration`; Task JSON envelope remains authoritative and SQL occurrence/checklist tables are additive mirrors. PR #3736 is CLOSED / UNMERGED; do not reopen or blindly merge it.
- `test/services/g1_drift_schema_real_main_v7_fixture_test.dart` contains a committed physical Main-v7 SQLite fixture test for install to v9, injected v9 rollback, retry, close/reopen, original-row preservation, FK/integrity and canonical TaskStore/ProjectStore readback including Project→Task membership.
- `test/independent_sqlite_backup_restore_test.dart` contains distinct file-backed SQLite A/B, portable backup, production BackupPage restore, repeated restore/no duplicates, relation/metadata checks and a late injected failure with destination rollback.
- These are IMPLEMENTED / PRESENT, not accepted until exact-SHA Build/Device/COMMAND evidence passes.

### Remaining migration design gap
- `G1Rev10HierarchyV9Migration` explicitly declares v8→v9.
- The base table creation, column additions and Task-person reconciliation in `G1DriftSchema._installNow` form the preceding v7→v8 foundation, but are not yet represented as a named, independently versioned migration with a durable v8 completion marker.
- The existing physical Main-v7 fixture proves a direct install path in test source; it does not by itself make the migration chain auditable as ordered v7→v8→v9 stages.
- Keep this in existing P0 issue #3458. No duplicate issue, runner, store or schema was created during this audit.

### Next execution order
1. Poll the new exact-SHA Build, especially test-3/test-4; inspect trace JSONL for terminal START/END/ERROR pairs.
2. Complete Device Smoke Backup/Restore and SQL Migration, Follow-up Persistence, Calendar Provider and COMMAND 20-E on one frozen exact SHA.
3. If Center/Home/Restore waits disappear, classify the incident as test-runner deadlock; inspect any remaining independent assertions from the new logs.
4. Then implement/verify the named v7→v8 stage in the existing migration path, with file-backed failure injection, rollback, retry, idempotency and parity; do not duplicate the v9 migration.
5. Keep official signing, M2M consumer parity, Reminder OS lifecycle, physical-device UX, historical PR/commit reconciliation and owner release approval as separate gates.

**Product acceptance NOT ACCEPTED; Release NO-GO.** No Main write, merge, release, deployment, production DB operation, force-push, history rewrite, test weakening, timeout inflation or destructive cleanup.


---

## SUPERSEDING LIVE HANDOFF — 2026-12-05 — ARVIN-EGM-ULTIMATE-DELIVERY-001

### Canonical refs and authority
- Canonical PR: #3495; branch: recovery-02/main-based-integration; base: main.
- Protected Main remains 45e4202b03a434459e4c021a04efa7e8396359db; no Main write has occurred.
- Code HEAD immediately before this handoff entry: dd606bfad599ca0127adccad4f35ce22e4f347e7.
- Mobin explicitly authorized all actions needed to complete the product, including merge/release if and when acceptance gates permit. This supersedes older approval-restriction wording. It does not convert failed or pending checks into acceptance.
- PR remains OPEN / DRAFT / UNMERGED. Product acceptance NOT ACCEPTED; merge/release remain blocked until exact-head gates pass.

### Exact-SHA evidence — predecessor 4b841a4d07e4ae09a90ccd89f7cc68e212ca304f
Build run 47562909519:
- Async Runner regression: SUCCESS (7 focused tests).
- Trace JSONL evidence: SUCCESS.
- Debug APK and Release APK: SUCCESS.
- Dart/Flutter static Analyze step: SUCCESS; the Analyze job itself FAILED because the independent Backup/Restore test file's second, separate BackupPage WidgetTest timed out after 10 minutes.
- The ordinary non-WidgetTest independent SQLite A→file backup→SQLite B test passed (+1). Its three former undefined storage() calls are corrected by using the test-owned NativeDatabase/Store lifecycle; Database A/B are closed in cleanup.
- Test shards 0 and 1 failed only on obsolete assertions expecting Reports in the primary navigation. Shard 2 had six remaining UI/fixture failures; shard 3 had one Settings scroll failure; shard 4 was CANCELLED when a newer commit superseded the run; shard 5 SUCCESS. Do not treat the cancelled shard as a timeout or PASS.
- No result from this SHA transfers to a later HEAD.

### Trace acceptance — exact SHA 4b841a4...
- Trace Test, JSONL Structural Validation, and Trace Extraction/Aggregate each passed independently.
- Final Artifact exists and was downloaded/inspected: 2,328 JSONL records, 1,164 unique operations, zero unterminated operations.
- Artifact SHA-256: a84419a9891246f12eb418cab075120389dab771086a3d723f1ecb973dd25f8c.
- The former line-758 failure was a validator semantics defect: parent_operation_id is causal Zone context, not a strict lexical lifetime. The validator now requires a previously STARTed parent and matching correlation ID, while still requiring every operation's own valid START/terminal pair. New positive P03 coverage verifies an asynchronous child may start after its parent END. Unknown parents, mismatched correlation, duplicate starts, invalid terminals and open operations remain rejected.
- Extracted suite counts: Center 590, Home 1,098, Backup 620, Encrypted Backup 18. The two additional records in the final 2,328-record artifact are from the independent Trace Test stream.
- Metadata is VALID and bound to the exact candidate SHA.

### Targeted corrections committed after that evidence
- Primary navigation now exposes Next Action instead of Reports; Reports remains available through More.
- Person Directory page title matches its menu entry.
- CI dispatcher retains the API-side exact head_sha=sha filter and removes the redundant client-side comparison against PR merge refs.
- Home Category→Tag test now applies the Category sheet before opening Tag selection; OR/AND assertions remain unchanged.
- Notebook tests now scope date/category finders to the editor and assert the canonical Task.projectId relationship.
- Report Center filter test scrolls the lazy sheet to the correct section/header and keeps it expanded while selecting the waiting-response filter.
- Calendar fixture now uses the canonical SQLite fixture reset and persists the external link fixture; injected SQL failure uses BEFORE UPDATE, matching TaskStore's ON CONFLICT DO UPDATE write path.
- Category Management test explicitly flushes the page's queued storage load; Home Settings test targets the Settings scrollable; BackupPage confirmation test ensures the actual confirmation action is visible.
- BackupPage's second WidgetTest now uses bounded frame pumps instead of global pumpAndSettle. No timeout was increased and no assertion was removed.
- Old primary-navigation assertions were updated to the approved Next Action contract.

### Current code checkpoint and validation gap
- Current code HEAD before this handoff commit: dd606bfad599ca0127adccad4f35ce22e4f347e7.
- The fixes above are present in that HEAD, but no Build result has yet been associated with dd606bf...; the 4b841 results are predecessor-only.
- This handoff commit is intended to create a fresh PR synchronization checkpoint. Re-fetch the live PR HEAD and associate every new workflow result with that exact SHA. If Build does not trigger, use an existing authorized recovery path; do not report PASS from an older SHA.
- Local Flutter SDK is unavailable in this execution environment; GitHub Actions is the required runtime validator.

### Next execution order
1. Verify the new exact PR HEAD and run/obtain Build: Flutter Analyze, independent Backup/Restore test file, all six shards, Debug/Release APK, and Trace.
2. Confirm the ordinary independent SQLite test and the BackupPage WidgetTest separately; do not conflate them.
3. Observe shard 4 on the new exact SHA without extending the 15-minute cap. Keep FakeAsync, Zone, Future lifecycle and TaskStorageLock evidence separate; the focused Async Runner regression already passed on predecessor SHA 4b841 but must be repeated on the new head.
4. Re-check Calendar, Category Management, Home Restore, Report Center and Settings from fresh logs. Preserve all product assertions unless source behavior proves a contract error.
5. Continue Issue #2254 only for incomplete Backup/Restore, historical occurrence preservation, repeated restore and rollback. Do not recreate occurrence independence/history coverage already present and previously passing.
6. Re-run Device Smoke, Calendar Provider Acceptance, Follow-up File Persistence and Governance on the same frozen final candidate SHA. Update this Handoff with exact run IDs/results before acceptance review.

**No merge/release yet.** Explicit owner authorization is recorded, but product acceptance is still NOT ACCEPTED and release remains NO-GO until the complete exact-SHA evidence and remaining data/device gates pass. No timeout inflation, test weakening, duplicate stores, destructive cleanup, force-push or history rewrite.


## Follow-on checkpoint — Issue #2254 Backup/Restore evidence — 2026-12-05
- PR #3495 code HEAD before this handoff update: eeda1f33f8431a659fa51fb84f56958f1f377996.
- Issue #2254 was updated with Mobin's explicit execution authorization and the anti-repeat boundary. Existing occurrence independence/history implementation remains untouched.
- The existing production BackupPage WidgetTest was extended in place: source Task now carries occurrenceHistory and checklistOccurrences; the test checks restored model state and SQL mirror rows, repeated-restore row counts, and rollback of both history structures after an injected late restore failure.
- The seven unbounded pumpAndSettle calls in this file's WidgetTest were replaced with bounded 10-frame pumps. No timeout was increased; completion handshakes remain explicit.
- The ordinary non-WidgetTest independent SQLite A→file→B test had passed on predecessor SHA 4b841a4. The production BackupPage WidgetTest had timed out there after TaskStorageLock diagnostics showed the queue drained; this exact-head test now targets the persistent animation wait.
- Exact-SHA validation for eeda1f33 is pending. No predecessor PASS is assigned to this new test extension.
- Issue #2254 remains OPEN. Its remaining acceptance is production BackupPage restore of occurrence history, repeated restore idempotence, and rollback preservation. Do not rebuild occurrence independence or checklist UI.


## LIVE CONTINUATION CHECKPOINT — 2026-12-16 — shard-4 isolation correction

### Exact repository state
- Repository: `mobinpda-lab/Arvin-clean`.
- Canonical branch: `recovery-02/main-based-integration`.
- Canonical PR: #3495 → `main`; OPEN / DRAFT / UNMERGED. Main remains `45e4202b03a434459e4c021a04efa7e8396359db` and was not modified.
- Latest code/workflow commit at checkpoint: `3d295c252145533b211c4f11e8a249aaa940dc79`.
- This commit changes only `.github/workflows/build.yml`; no application source or test assertions were changed.

### Exact-SHA findings on preceding candidate `1ed1e984f0846cb4e335afd76836d8845e71d0c7`
- Build run `49722514519`: Analyze SUCCESS; Debug APK SUCCESS; Trace JSONL SUCCESS; async-runner regression SUCCESS; test shards 0,1,2,3,5 SUCCESS; test-4 FAILURE; Release APK FAILURE.
- Device Smoke `49722514577`: SUCCESS across Home, Quick Capture, SQL persistence, SQL migration, Reminder Window, Backup/Restore, People and Calendar emulator scenarios.
- Follow-up File Persistence `49722514497`: SUCCESS.
- Governance Validation `49722514577`/related run: SUCCESS (exact run inventory also includes `49722514577` device; governance run `49722514577` is not claimed; see canonical workflow run list).
- COMMAND 20-E `49722514569`: NO-GO because the aggregated Build was FAILURE and test-4 was FAILURE. Storage persistence, ProjectStore file persistence, Calendar process restart and cleanup were PASS. The evidence collector correctly failed closed; it was not a product data failure.

### Root-cause correction applied
- Build job `apk (release)` failed after three Gradle attempts because Maven Central returned HTTP 429 while resolving Kotlin plugin BOM `org.jetbrains.kotlin:kotlin-gradle-plugins-bom:2.2.20` / Kotlin stdlib artifacts. This is an upstream repository rate-limit, not a source compile error. Existing bounded retry behavior was exercised; no dependency downgrade or test weakening was made.
- Test-4 had per-file process isolation but still passed `--total-shards 6 --shard-index 4` to each one-file Flutter invocation. That re-applied suite sharding independently per file, producing legitimate empty-file shard results (exit 79 / “No tests were found”) and non-equivalent execution. The same candidate's separate all-files diagnostic `49722507621` completed successfully, and its test file inventory includes the Home filter suite; this supports a harness/shard-composition defect rather than a proven Home production defect.
- Corrected `.github/workflows/build.yml` in `3d295c252145533b211c4f11e8a249aaa940dc79`: test-4 still runs every discovered test file in its own process with the existing per-test timeout, but no longer applies the native shard filter to each individual file. The other five lanes retain the native six-way suite sharding. This deliberately adds duplicate coverage on test-4 rather than dropping any tests; no assertion was removed and no timeout was inflated.
- The exact preceding test-4 log reached file `test/home/home_filter_contract_test.dart` at index 82/288 and then hit the 30-minute step timeout. The new invocation strategy is intended to eliminate the per-file re-sharding defect; the next exact-SHA result must prove it.

### Workflow safety and current validation
- All runs for the preceding candidate were terminal before the workflow correction was committed. No active run was cancelled by this work.
- A Zero Dollar Environment Smoke run on the preceding candidate is recorded as cancelled in GitHub; it was not cancelled by this continuation.
- After commit `3d295c2...`, the immediate workflow-run lookups returned no push or pull_request runs yet. Therefore the correction is COMMITTED / EXACT-SHA VALIDATION PENDING, not PASS. Re-fetch both event types and the branch head before further code changes.
- Do not cancel, rerun, or supersede any new active runs. If the release job again fails only with HTTP 429, retain it as infrastructure failure and use the repository's bounded retry policy only after the run is terminal.

### Remaining release/product gates
- Production signing and signed-artifact verification remain required; debug-key or unsigned release APK is not production release evidence.
- Continue data migration, canonical relationship ownership, independent Backup/Restore and rollback, Reminder Window OS/device acceptance, full UI/RTL acceptance, and historical PR/branch provenance review from existing continuity issues. Do not create parallel stores, repositories, migration runners, or duplicate issues.
- No merge, tag, GitHub Release, deployment, Main write, force-push, history rewrite, destructive cleanup, timeout inflation, or test weakening.

**Current status:** product acceptance NOT ACCEPTED; release NO-GO. The workflow correction is awaiting fresh exact-SHA Build, Device Smoke, Follow-up Persistence, Governance and COMMAND 20-E evidence.
