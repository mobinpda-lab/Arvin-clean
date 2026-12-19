> **اعلان حاکمیتی — 2026-12-06:** این سند برای تاریخچه/شواهد حفظ شده است. مرجع فعال اکنون [../governance/DEFECT_REGISTER.md](../governance/DEFECT_REGISTER.md) است. در هر تعارض، Control Plane جدید اولویت دارد. این گزارش تاریخی است و نباید Tracker اجرایی موازی تلقی شود.

---

# Arvin Master Execution Registry — Anti-Forgetting / One-Path Index

**Registry ID:** `ARVIN-REGISTRY-001`  
**Mission:** `ARVIN-TOTAL-RECOVERY-UNIFICATION-DELIVERY-2026-11-27-V2`  
**Product baseline:** `ARVIN-MASTER-CHARTER-REV10`  
**Registry status:** ACTIVE — append-only operational index  
**Created against source SHA:** `d599150571541407aa46a05b792c3b1f21bd104d`  
**Canonical route:** PR #3495 / `recovery-02/main-based-integration`  
**Product acceptance:** NOT ACCEPTED · **Release:** NO-GO

## 1. Purpose and authority boundary

This file is the single anti-forgetting index for active execution IDs, ownership, dependencies, deduplication checks and next actions. It does **not** create a second copy of product requirements, decisions, defects, implementation logs or CI evidence.

The detailed record remains in its existing canonical home:

| Information | Single canonical home |
|---|---|
| Owner-approved product/architecture decisions | [PRODUCT_DECISIONS.md](PRODUCT_DECISIONS.md) |
| Permanent requirement definitions and requirement status | [REV10-MASTER-REQUIREMENT-LEDGER.md](REV10-MASTER-REQUIREMENT-LEDGER.md) |
| Verified blockers, defects and their current resolution state | [OPEN_ISSUES.md](OPEN_ISSUES.md) |
| Dated code changes, commits and test evidence | [IMPLEMENTATION_LOG.md](IMPLEMENTATION_LOG.md) |
| Current branch/PR/workflow facts | Live GitHub state, summarized in [CURRENT_STATE.md](CURRENT_STATE.md) |
| Execution sequence and dependencies | [ROADMAP.md](ROADMAP.md) |
| Next safe operator actions | [HANDOFF.md](HANDOFF.md) |
| Governance and protected-operation rules | [MASTER_GOVERNANCE.md](MASTER_GOVERNANCE.md) |

If this index conflicts with a canonical source above, the canonical source wins. Update this index's pointer/status after reconciling the source; never silently fork or copy the underlying record here. Historical entries are append-only: correct them with a dated superseding entry, not deletion.

## 2. Non-negotiable anti-forgetting rules

1. **One identity per fact.** Assign one stable ID to each requirement, decision, defect, architecture item, recovery item, acceptance criterion and action. Reuse it in every reference.
2. **Search before creating.** Search this registry and its canonical source before opening an issue, adding a requirement, creating a test, implementing a capability or proposing a migration.
3. **One owner and one path.** Every entity, relationship, persistence operation and product capability must name one canonical owner, write path and read/query path. Compatibility adapters are not alternate owners.
4. **No duplicate fixes.** Before changing code, inspect current implementation, callers, tests, history and any prior fix. If already fixed, verify it; do not reimplement it.
5. **Preserve user data by default.** Never discard unknown fields, IDs, relationships, history, ambiguous records or backups. Do not guess missing links. Use disposable synthetic databases for destructive migration experiments.
6. **Separate decision, implementation, verification and acceptance.** An approved decision is not implementation; implementation is not proof; a green test is not product acceptance.
7. **Exact-SHA evidence only.** Every PASS records SHA, workflow run, job, test/scenario and artifact where applicable. Evidence never transfers to another SHA. A docs-only commit does not re-verify product code.
8. **Close only with proof.** A defect/action is closed only when its canonical record contains the correction commit and relevant regression evidence. Superseded items remain visible.
9. **No shadow systems.** Do not add another store, repository, service, schema, backlog, test inventory or parallel PR to track the same capability.
10. **Continue independent safe work.** A blocked/protected operation does not stop unrelated reversible work. Main, merge, release, deployment, production data and history remain owner-protected.

## 3. ID namespace and record lifecycle

Use stable prefixes already established by the project:

- `REQ-` requirement; `DEC-` owner/product decision; `BUG-` defect.
- `ARC-` architecture/ownership; `DB-` data/schema/migration.
- `TEST-` test or acceptance scenario; `UX-` UX contract.
- `REC-` recovery/reconciliation; `ACC-` acceptance gate; `ACT-` execution action.

Never recycle an ID. A subtask gets a child ID only when it is independently actionable; otherwise keep it under the parent record.

Allowed state labels: `APPROVED`, `PROPOSAL`, `NEEDS OWNER DECISION`, `NEEDS SOURCE VERIFICATION`, `IMPLEMENTED`, `PARTIAL`, `VERIFIED`, `UNVERIFIED`, `BLOCKED`, `SUPERSEDED`, `HISTORICAL`.

Each record must have: ID; concise statement; canonical source link; owner; status; priority; dependencies; affected files/entities; evidence SHA; exact next action; closure evidence. For defects also record observed behavior, reproduction, root cause, classification and regression test.

## 4. Active execution index

This is a pointer/status index, not a duplicate requirements ledger. Update it whenever the canonical source changes.

| ID | Active item | Canonical owner / source | Status at registry creation | Priority | Dependency / next action |
|---|---|---|---|---|---|
| ARC-DATA-001 | Single write owner for Project↔Task membership (project_items) | ProjectStore / TaskStore | IMPLEMENTED / EXACT-SHA REGRESSION PENDING | P0 | ProjectStore writes membership; TaskStore no longer deletes/inserts it. Verify trigger-guarded TaskStore rewrite, deferred FK rollback and full regression on current candidate SHA |
| DB-RESTORE-001 | FK-safe Project snapshot/restore across all canonical relationships | Project/Center/Category stores and backup pipeline | IMPLEMENTED / EXACT-SHA REGRESSION PENDING | P0 | replaceAll now upserts matching IDs in place, preserves omitted membership and graph edges, and blocks deletion with any project_items/center_projects/project_categories reference; verify file-backed rollback/reopen and full restore flow |
| ARC-M2M-001 | Canonical Center↔Project and Project↔Category relationship ownership | CenterStore, hierarchy migration, Project/Category management | PARTIAL — Center↔Project CRUD exists; Project↔Category canonical CRUD/read path not found in inspected branch services | P0 | Complete caller inventory; add one canonical ProjectCategory owner only if no existing implementation is found; preserve legacy taxonomy and do not infer edges |
| DB-MIG-001 | Sequential migration, parity, exception preservation, rollback/retry | `G1DriftSchema` and versioned migration chain | BLOCKED / NOT ACCEPTED | P0 | Prove every real source→target edge on disposable file-backed fixtures; IDs, null/missing/false/true, metadata, FK and retry checks |
| DB-DATA-001 | Preserve unknown Task/Project/Follow-up/Reminder metadata and relationships | SQL codecs, stores, migration and backup | UNVERIFIED end-to-end | P0 | Exercise edit→close→reopen→backup→restore→recovery; compare full identity/relationship/history parity |
| ACC-CI-001 | Required CI and product acceptance on one candidate SHA | PR #3495 and GitHub workflow runs | IN PROGRESS — candidate a420c89f06c598ed17b9def38efebd9108618c90 | P0 | Poll Build 46116776194, COMMAND 20-E 46116776165, Device Smoke 46116776170, Follow-up 46116776176, Governance 46116776167; all evidence must match final docs-inclusive SHA |
| ACC-DEVICE-001 | Full Device Smoke acceptance | Device Smoke workflow, all required scenarios | PARTIAL — parent fff59f6 passed 7/7; current candidate a420c89 still running | P0 | Re-run/confirm all seven scenarios on final docs-inclusive SHA; parent evidence does not transfer |
| ACC-PRODUCT-001 | Full product acceptance and owner release gate | REV10 acceptance charter / Product Owner | NOT ACCEPTED | P0 | Complete product matrix and 100-pass evidence; owner approval remains separate |

### Source pointers for active architecture findings

- `lib/services/project_store.dart`: `upsert`, `replaceAll`, `_upsertProject`.
- `lib/services/task_store.dart`: `_saveUnlocked` now replaces Task rows with deferred FK validation and does not mutate `project_items` (commit fff59f6...).
- `lib/services/center_store.dart`: Center↔Project link operations and Center deletion.
- `lib/services/g1_drift_schema.dart`: canonical SQL table declarations and FK definitions.
- `lib/services/g1_rev10_hierarchy_v9_migration.dart`: M2M schema and historical relationship transfer.
- `docs/project-continuity/OPEN_ISSUES.md`: existing M2M, migration and backup blockers.
- `docs/project-continuity/REV10-MASTER-REQUIREMENT-LEDGER.md`: requirement IDs and their detailed implementation/test/acceptance state.

**Important:** source pointers above are branch-current only where a dated checkpoint says so. They do not constitute full product acceptance or prove all consumer parity.

## 5. Deduplication gate — mandatory before each change

For every proposed change, record the result of these checks in the canonical Implementation Log:

1. Search registry by ID, entity, behavior and file path.
2. Search canonical requirements/issues and historical implementation log.
3. Inspect current source and every caller/consumer.
4. Inspect existing tests and exact prior CI evidence.
5. Check whether an existing implementation or prior fix already covers it.
6. If duplicate: link to the existing ID and verify it; do not create another record/fix.
7. If genuinely new: assign one ID, state why existing records do not cover it, and link dependencies.
8. After change: record files, entities/relations, tests, invalidated evidence, commit SHA and result.

No test is added merely to make a count. Each new test must cover a distinct requirement or previously untested failure mode.

## 6. Change and evidence ledger

Append one row per meaningful change or verification event. Do not rewrite prior rows.

| Date | Record ID | Event / scope | Files or entities | SHA | Evidence (run/job/test) | Result / remaining uncertainty |
|---|---|---|---|---|---|---|
| 2026-11-28 | ARC-DATA-001, DB-RESTORE-001 | Source audit identified duplicate mutation responsibility for `project_items` and a potential FK conflict in Project snapshot replacement; no code changed | `project_store.dart`, `task_store.dart`, hierarchy schema/migration | `d599150571541407aa46a05b792c3b1f21bd104d` | Source inspection only; no runtime reproduction claimed | NEEDS CALLER AUDIT + TARGETED REGRESSION |
| 2026-11-28 | ACC-CI-001, ACC-DEVICE-001 | Existing workflow evidence was reviewed; several checks passed while other shards/scenarios were pending at the last captured poll | CI / Device Smoke | `d599150571541407aa46a05b792c3b1f21bd104d` | See live runs and exact job records in GitHub; refresh before relying on status | IN PROGRESS; do not treat this row as current live status |

## 7. Required checkpoint format

At every handoff, update the registry and canonical documents with:

- Current live branch, PR state and exact HEAD SHA.
- Current wave, round and pass IDs; mark unrun items explicitly `NOT RUN`.
- Completed work with changed files and commit SHA.
- Defects opened/updated/closed and their evidence.
- Tests and workflows: exact run/job/SHA/status/artifact.
- Data risks, unresolved decisions and blocked dependencies.
- One precise next action that does not repeat completed work.
- Protected operations still awaiting explicit Product Owner authorization.

Never use “done”, “fixed”, “green” or “accepted” without the corresponding evidence and status dimension.

## 8. Initial next action

**ACT-REG-001 — Integrate the registry into the continuity navigation and verify the resulting branch/PR head.**

Then continue with `ARC-DATA-001`: complete caller and test inventory before changing the Project↔Task write path. Do not create a second Project repository or parallel migration. Keep PR #3495 OPEN / DRAFT / UNMERGED and Main read-only.


## Live continuation checkpoint — 2026-11-28 — exact SHA 88dfc7a10b2713c8f5b43c471acb74e82027acd8

- Main remains `45e4202b03a434459e4c021a04efa7e8396359db` (read-only).
- Canonical PR #3495 remains OPEN / DRAFT / UNMERGED; canonical branch remains `recovery-02/main-based-integration`. No merge, release or deployment.
- Current candidate: `88dfc7a10b2713c8f5b43c471acb74e82027acd8`. The preceding exact-SHA Build run `46108844083` on parent `4c3ee249eb9eb2ddbc2e985077bd894b17a80e5b` produced Analyze SUCCESS, Debug/Release APK SUCCESS, but all six quality shards FAILED. Device Smoke `46108844089` passed its seven executed scenarios; Governance `46108844036` and Follow-up Persistence `46108844061` succeeded. COMMAND 20-E `46108844066` had storage-persistence SUCCESS while complete-evidence remained in progress at last poll. These results are parent-SHA evidence only.
- The commit `88dfc7a10b2713c8f5b43c471acb74e82027acd8` changes only `test/support/flutter_async_cleanup.dart`: adds CI-visible phase markers around repeated `WidgetTester.runAsync`/cleanup ownership. It is diagnostic instrumentation, not a product fix. The commit-run query returned no PR-triggered runs at the time of this checkpoint; current-SHA CI is therefore NOT VERIFIED / NOT RUN (do not transfer parent evidence).
- Live failing shard logs on the parent SHA reproduce the already recorded async-runner problem: TaskStorageLock's sequential follow-up operation times out; Center/Home/Backup tests show `project_store.schema_install` or `task_store.load` START events without terminal events. This matches prior forensic note in PR #3495 comment `7227315489`; no duplicate defect is opened. The exact first blocked phase is still unproven; the new CI-visible markers are intended to distinguish callback entry, native work, runAsync return, cleanup barrier and FakeAsync pump.
- Source audit at parent SHA confirms ARC-DATA-001: ProjectStore writes `project_items` in `_upsertProject` / `_insertProject`; TaskStore also snapshots, deletes and reinserts the same table during full Task rewrite. TaskStore's current preservation test proves retained rows in its scenario, not single-writer ownership. Do not remove either path until TaskStore's full-rewrite contract is replaced safely and deletion/ID/history semantics are proven.
- Source audit confirms DB-RESTORE-001 risk: `ProjectBackupBridge.restoreProjects` calls `ProjectStore.replaceAll`; that method deletes `project_items` then all `projects`, but does not snapshot/reconcile `center_projects` or `project_categories`. Both M2M tables use `ON DELETE RESTRICT`; current restore candidate carries ProjectPlan values, not the full canonical relationship graph. This is a source-level blocker; no runtime destructive reproduction was performed.
- CenterStore owns CRUD for `center_projects`, while ProjectStore still omits reads/writes for `center_projects` and `project_categories`. Preserve all legacy columns, IDs, payloads and edges. Do not invent links or clear join tables to make restore pass.
- Product acceptance remains NOT ACCEPTED; release remains NO-GO.


## Live execution checkpoint — 2026-11-28 — candidate a420c89f06c598ed17b9def38efebd9108618c90

- Main: 45e4202b03a434459e4c021a04efa7e8396359db — unchanged/read-only.
- Branch: recovery-02/main-based-integration, HEAD a420c89f06c598ed17b9def38efebd9108618c90.
- PR #3495: OPEN / DRAFT / UNMERGED; no merge, release or deployment.
- Code commits since the prior diagnostic checkpoint:
  - fff59f6b3c5bad6746e271ef42d2c505cce1b368: TaskStore stopped writing/deleting project_items; ProjectStore is the sole membership writer; deferred FK validation preserves rollback when a still-linked Task is omitted; trigger-guarded file-backed test added.
  - a48488ff89ec01d880548d267b66389c28c13d00: ProjectStore.replaceAll now updates matching Project IDs in place, preserves Center/Category graph edges, and blocks deletion of linked Projects; file-backed graph-preservation test added.
  - a420c89f06c598ed17b9def38efebd9108618c90: reuse the canonical insert helper for new Projects and generalize the shared ProjectDeleteBlocked contract.
- Current exact-SHA workflows: Build 46116776194 (all six test shards, Analyze, Debug/Release APK and trace evidence still in progress at checkpoint); COMMAND 20-E 46116776165 storage-persistence in progress; Device Smoke 46116776170 running; Follow-up File Persistence 46116776176 SUCCESS; Governance 46116776167 owner-locked REV10 contract SUCCESS. Re-poll before relying on any pending result.
- Previous candidate Device Smoke 46115088811 on fff59f6... completed SUCCESS 7/7. It is historical evidence and does not transfer to a420c89f06c598ed17b9def38efebd9108618c90.
- Project restore now preserves existing IDs and M2M edges by updating in place. The new file-backed test checks Task membership, Center↔Project and Project↔Category edges, unknown metadata, blocked deletion and FK integrity. It is IMPLEMENTED / NOT VERIFIED until its exact-SHA test job passes.
- Project↔Category still lacks a verified canonical CRUD/read owner in the inspected branch services. Do not add a duplicate store until all consumers and historical implementations are checked.
- Async runner diagnostic remains unresolved: earlier parent-SHA logs show callback entry and eventual work completion after the test harness timeout. Do not increase timeouts or weaken tests; inspect exact current-SHA job logs after completion to identify the first blocked phase.
- Product acceptance: NOT ACCEPTED. Release: NO-GO.


## Live checkpoint — 2026-11-28 — HEAD c51411fcb2019ad733c6fdcf700d94bfdee17a13

- Canonical PR #3495: OPEN / DRAFT / UNMERGED. Main `45e4202b03a434459e4c021a04efa7e8396359db` remains read-only.
- Test-only batch committed on the authorized branch: `f0100e4`, `39ac413`, `d3ef28f`, `bd53ec2`, `d4b4cdf`, `c51411f`. It introduces a real-wall-clock wait helper for native async tests, replaces FakeAsync frame-spin loops in Home/Center/Backup/TaskStorageLock tests, ensures NativeDatabase executors are opened before SQL, and installs the test runner in Home Restore.
- Root-cause evidence is from Build run `46117138055` on parent SHA `9a37b282...`: six quality shards failed; logs show old wait loops expiring before native work completion, one missing `ensureOpen()`, and a Home Restore test without the native async runner. A distinct RTL swipe `pumpAndSettle` failure remains unresolved.
- Prior SHA device evidence: Device Smoke `46117138005` SUCCESS 7/7; Governance `46117137988` SUCCESS; Follow-up Persistence `46117138064` SUCCESS; COMMAND 20-E `46117137975` storage-persistence SUCCESS but complete-evidence still IN_PROGRESS at last poll. These results do not transfer to current HEAD.
- Current HEAD `c51411f...`: no associated workflow runs returned. ACC-CI-001 is BLOCKED / NOT VERIFIED for this SHA. ACC-DEVICE-001 is NOT VERIFIED for this SHA.
- ARC-DATA-001 and DB-RESTORE-001 remain IMPLEMENTED / exact-SHA regression pending. ARC-M2M-001 remains PARTIAL pending full Project↔Category caller/owner audit.
- Next: obtain exact-SHA Build and targeted tests for `c51411f...`; inspect the remaining RTL swipe failure; complete COMMAND 20-E evidence; continue disposable-file D01–D05 acceptance. Do not duplicate a Store or alter Main.


## Superseding evidence poll — 2026-11-28 — prior code SHA 9a37b282bf2b2ef8218357c357b4927606efd349

- COMMAND 20-E run `46117137975` is now COMPLETED / FAILURE. Evidence collection itself is COMPLETED; overall verdict is NO-GO because the exact-SHA Build gate is not successful.
- COMMAND 20-E storage-persistence job `140893371704` SUCCESS. Its ProjectStore file-persistence, Calendar process-restart parity, and cleanup verification gates all report PASS.
- Device Smoke run `46117138005` SUCCESS across all seven scenarios. Follow-up File Persistence `46117138064` SUCCESS. Governance Validation `46117137988` SUCCESS.
- Build run `46117138055` has Analyze SUCCESS and Debug/Release APK jobs SUCCESS, but all six quality shards FAILED; its trace JSONL evidence job was CANCELLED and the workflow conclusion is CANCELLED. These are all evidence for SHA `9a37b282...` only.
- This poll supersedes the earlier note that COMMAND 20-E complete-evidence was still in progress. It does not alter the status of the later test-only candidate `c51411f...` or the current docs-inclusive branch tip; neither has current-SHA workflow evidence.

## 2026-11-28 — active continuation pointer: encrypted Backup trace / Issue #3671

- Existing record: Issue #3671. Do not create a duplicate timeout issue or another tracing framework.
- Selected action: capture the encrypted Backup UX test's actual asynchronous path on the same Build shard that executes it.
- Implemented code/workflow commits: `c8a420de7e265c2f5421a6df243a39115688e1a7`, `5612b7942640a7872d0bdd51bd5809756bcaa918`, `04264807bdbf43e4b92d322b89df8dd6afa1f058`.
- Scope: per-shard JSONL sink + always-uploaded metadata/artifact; omit exception message text for privacy. No Backup product logic or acceptance assertion changed.
- State: IMPLEMENTED / NOT VERIFIED. Latest code SHA at implementation: `04264807bdbf43e4b92d322b89df8dd6afa1f058`; commit-workflow lookup returned no run at poll time. Exact docs-inclusive SHA must be re-read from GitHub after this registry update.
- Next dependency: exact-head Build → download test-0 trace artifact → identify first START without END → evidence-backed minimal fix. Root cause remains NOT VERIFIED.
- Product acceptance NOT ACCEPTED; Release NO-GO; Main read-only; no merge/release/deploy.


## 2026-11-28 — live exact-SHA checkpoint 178-R continuation

- PR #3495 remains OPEN / DRAFT / UNMERGED. Canonical branch: `recovery-02/main-based-integration`. Protected Main remains `45e4202b03a434459e4c021a04efa7e8396359db` and was not modified.
- Live PR HEAD at this checkpoint: `59c29195e715b4095ed82191ae35891bfe51eafd` (7 commits ahead of prior code checkpoint `04264807bdbf43e4b92d322b89df8dd6afa1f058`).
- Exact-SHA workflows: Governance `46137910354` SUCCESS; Follow-up File Persistence `46137910349` SUCCESS; Device Smoke `46137910386` SUCCESS (home, quick-capture, SQL persistence, SQL migration, backup-restore, people, calendar); Build `46137910356` CANCELLED; COMMAND 20-E `46137910377` FAILURE / NO-GO.
- Build job detail: Analyze SUCCESS; Debug APK SUCCESS (artifact `15260089608`); Release APK SUCCESS (artifact `15260970373`); quality shard 5 FAILURE with 154 passed / 7 failed; shards 0–4 CANCELLED; trace JSONL evidence job CANCELLED. APK build/verification is not product acceptance or release authorization.
- Shard 5 failures: (1) `test/backup_page_encryption_ux_test.dart` — “Backup page preserves local Projects for a legacy backup without Projects” timeout; (2) same file — “passphrase is operation scoped and never persisted” timeout; (3) `test/center_management_page_test.dart` — “manages Center to Project links through the existing store” timeout; (4–5) `test/widgets/home_page_test.dart` — RTL swipe and RTL Move-to-Today cases failed at `pumpAndSettle`; (6) `test/services/task_storage_lock_test.dart` — native I/O / trace context test timeout; (7) Home card layout test timeout. No valid assertion was removed or weakened.
- COMMAND 20-E evidence collection COMPLETED, overall NO-GO. ProjectStore file persistence PASS; Calendar process-restart parity PASS; cleanup PASS. Its required regression summary is NO-GO because Build is not successful and test/trace evidence is incomplete.
- Forensic classification: multiple timeout failures show FakeAsync/RealAsync coordination symptoms, but no single root cause has been proven. Backup encryption corruption, data loss, or production storage failure has NOT been demonstrated. Do not modify Backup data-path logic until the blocked async stage is identified.
- Trace regression: current Build artifact inventory contains Debug/Release APKs and the separate aggregate trace artifact only; the current `.github/workflows/build.yml` test matrix does not set `ARVIN_TRACE_OUTPUT` per shard or upload per-shard JSONL. The per-shard trace path recorded at SHA `0426480...` is therefore NOT PRESENT on current HEAD. Issue #3671 remains the same P0; no duplicate issue created.
- Next: restore exact-SHA per-shard privacy-safe trace capture for test-5 (including always-upload metadata), then isolate the FakeAsync/RealAsync completion handoff and the two Home `pumpAndSettle` failures separately. Preserve existing 10-minute test timeout and 20-second operation watchdogs, assertions, data paths and six-shard coverage. Re-run the full Build and COMMAND 20-E on one exact HEAD.
- No code fix, test fix, new commit, or product acceptance is claimed in this checkpoint. Main read-only; no merge, release, deployment, force-push, or production database operation.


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


---

## LIVE AUDIT ADDENDUM — 2026-11-30 — canonical candidate 6be012daa2415af1a8c2d263999a1dcb27d3fe8c

**This addendum supersedes older status snapshots above where they conflict.** It records source inspection and live GitHub evidence; it does not claim product acceptance.

- Main: `45e4202b03a434459e4c021a04efa7e8396359db` (read-only).
- Sole authorized development route: PR #3495 / `recovery-02/main-based-integration`.
- Code candidate inspected: `6be012daa2415af1a8c2d263999a1dcb27d3fe8c`.
- PR #3495: OPEN / DRAFT / UNMERGED, base `main`.
- PR #3463 is stacked on a non-Main feature branch and is not an authorized delivery route. Its commits/tests are not accepted evidence for PR #3495; do not continue implementation there or transfer its claims without a reviewed Main-based adaptation.

### Exact-SHA evidence on code candidate 6be012d

| Gate | Run | Latest observed result |
|---|---:|---|
| Build | 46387904004 | IN PROGRESS; Analyze, Debug APK, Release APK and font packaging audit succeeded; six quality shards and trace evidence still running |
| Device Smoke | 46387904112 | SUCCESS; seven scenarios completed, including Home, Quick Capture, Calendar, People, Reminder Window, SQL Persistence, SQL Migration and Backup/Restore |
| Calendar Provider Acceptance | 46387903952 | SUCCESS |
| Follow-up File Persistence | 46387903819 | SUCCESS |
| COMMAND 20-E | 46387903802 | storage-persistence SUCCESS; complete-evidence still IN PROGRESS |
| Governance Validation | 46387903875 | SUCCESS |
| Zero Dollar Environment Smoke | 46387894169 | FAILURE at Flutter/Android SDK/KVM/emulator verification; classify as environment diagnostic failure, not product test failure |

No aggregate Build PASS or COMMAND 20-E PASS is established. Emulator smoke is not physical-phone acceptance. After this documentation update, re-read the new branch HEAD; the above evidence remains attached to code SHA 6be012d and must not be represented as a PASS on a later docs-inclusive SHA.

### Source-backed implementation snapshot

- Center model, CenterStore and Center Management page exist. CenterStore owns `center_projects` link/unlink operations and guards Center deletion against linked Projects/Tasks.
- ProjectCategoryStore exists and owns CRUD for `project_categories` edges. ProjectStore has `upsertWithCategories` and protects linked Project deletion.
- TaskStore writes optional Task Center/Project/Category SQL fields and validates that combined assignments follow the Center↔Project↔Category graph.
- Task Editor has a Center selector. Quick Capture has no Center selector in its current source. Task Detail does not yet present the associated Center.
- ProjectStore.load still hydrates Task membership from legacy `project_items`; complete Project/Center/Category graph hydration and round-trip across every consumer are not accepted. The ProjectCategoryStore being present is not proof that all Project models, UI selectors, Notebook, Reports, Search and backup restore consume it.
- Home filter UI declares a Center dimension, but the shared filter sheet still describes/reuses four filters and the membership helper only implements Project/Category semantics. A real Center query, selected-chip/clear behavior and OR-within / AND-between acceptance remain open.
- Notebook page and CanonicalNotebookRepository exist; Notebook reuses the Task category catalog. Project filtering still relies on ProjectPlan.itemIds. Full taxonomy/relationship parity, data-preserving edit/move/delete and device acceptance remain open.
- Person Directory page exists. Full CRUD/archive, history, backup/restore and report integration acceptance remain open.
- Report Center page and combined filters exist for Project, Category, Tag and Person; its current filter model has no Center dimension. Distinct-Task aggregation, all required exports and complete product acceptance remain open.
- No runtime Template implementation/store/page was found under `lib/` on this candidate; Templates remain an unimplemented product capability in this branch.
- Calendar services/pages and Android Provider integration exist; the exact-candidate Provider workflow and Calendar smoke passed. Real-phone UX, two-writable-calendar destination migration and full restart/cleanup acceptance remain separate.
- Portable backup is an encrypted JSON document through the existing backup service. The independent SQLite Database A→Database B restore, repeated restore, full relationship parity and rollback proof remain open.
- The encrypted Backup completion timeout still has no verified root cause; do not change timeout or weaken assertions.

### Durable remaining-work queue — one owner per capability

| ID | Priority | Remaining work / exit condition | Existing owner |
|---|---|---|---|
| AUD-CI-001 | P0 | Finish all six Build shards and trace artifact; finish COMMAND 20-E complete-evidence; record exact run/job/logs on one final SHA | PR #3495; Issue #2102 |
| AUD-DB-001 | P0 | Prove ordered Main v7→current-schema migration on genuine file-backed historical fixtures; verify IDs, absent/NULL/false/true, metadata, relations, FK, rollback, retry and idempotency | #3458; #3641 |
| AUD-M2M-001 | P0 | Complete one canonical read/write path for Center↔Project and Project↔Category across ProjectStore/models/selectors/management/Task/Notebook/Search/Calendar/Reports; preserve legacy `project_items` until parity + backup proof | #3458; #3550; #2580 |
| AUD-HOME-001 | P0 | Wire the fifth Home Center filter to real data/query; selected chips, clear, search composition, OR within dimension and AND across dimensions; add Center to Quick Capture and Center display/navigation to Task Detail | #3550; #1901 |
| AUD-BACKUP-001 | P0 | Prove real portable backup from independent SQLite A to independent SQLite B; repeat without duplicates; injected failure rollback; preserve all entities, IDs, history and M2M edges | #3619 |
| AUD-BACKUP-002 | P0 | Use privacy-safe trace from the failing encrypted Backup test to identify the first incomplete operation; prove invalid-password no-write, one write on success, exception recovery and busy-state release | #3671 |
| AUD-REGRESSION-001 | P0 | Reconcile owner-reported Calendar/Home/Quick Add/Notebook/Taxonomy/typography defects against current canonical code and test the actual installed build; do not blindly merge the divergent historical regression PR | #1901 |
| AUD-CENTER-001 | P1 | Finish Center lifecycle and Project relationship UX, archive/restore, selectors and real-device RTL acceptance; reuse existing CenterStore | #3550 |
| AUD-REMINDER-001 | P1 | Implement and prove the four reminder-window actions using the existing TaskReminder/scheduler/notification foundation; app background/closed, snooze replacement, reboot and permissions | #3646 |
| AUD-CALENDAR-001 | P1 | Complete real-phone Calendar create/edit/delete/sync, two-destination migration, no duplicates and restart/cleanup; keep Provider PASS separate from phone acceptance | #516; #2102 |
| AUD-NOTEBOOK-001 | P1 | Complete Notebook editing, category/tag/project UX, shared canonical taxonomy, archive/trash/restore and data-preservation acceptance | #1901; #2580 |
| AUD-TEMPLATE-001 | P1 | Define and implement the missing runtime Template/Template Task capability on the canonical data model; preserve template history and assignments; no parallel storage | Product requirement; register detailed acceptance before implementation |
| AUD-REPORT-001 | P1 | Complete Report Center combined filters, Center-aware reporting, distinct Task counts, per-Center progress/delay and View/Share/Print/Export acceptance | #2385; #3550 |
| AUD-PEOPLE-001 | P1 | Complete Person Directory lifecycle, Task/Follow-up links, historical tombstones, backup/restore and report filters | #1901; existing Person Directory source |
| AUD-REPEAT-001 | P1 | Finalize recurrence/occurrence identity, timezone, rule edits, independent history/progress and checklist-per-occurrence semantics before changing the engine | #2254 |
| AUD-CHECKLIST-001 | P1 | Prove same-Task checklist enable/disable and inline CRUD/reorder/check state, independent occurrence state, persistence and backup/restore | #2254; #1901 |
| AUD-RTL-001 | P1 | Complete app-wide Persian RTL/Jalali/Vazirmatn visual and accessibility acceptance across supported widths, text scaling, empty/loading/error states and physical device | #1901; typography contracts |
| AUD-RELEASE-001 | P0 final gate | One exact candidate SHA must pass Analyze, all tests, Debug/Release APK, Device Smoke, migration, backup/restore, regression and product/owner acceptance; only then request explicit release authorization | #2102; PR #3495 |

### Non-duplication and safety

- These are execution IDs in the existing Master Execution Registry, not new parallel Issues or implementations. Continue each capability through the linked existing owner.
- Do not create another CenterStore, Category catalog, Notebook repository, Report engine, Reminder scheduler, Calendar engine or Backup format.
- Do not infer historical Project↔Category edges from names or Task text.
- Do not delete legacy tables/columns, branches, PRs or historical evidence as cleanup.
- Main remains read-only. PR #3495 stays OPEN / DRAFT / UNMERGED. No merge, release, deployment or production-user-database migration without explicit owner approval.
- Product acceptance and release remain NOT ACCEPTED / NO-GO.


## Source reconciliation and parallel delivery — 2026-12-01

**Audited code SHA:** `8174325c4d9d338d653879ac4236523704497a18`  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` (unchanged)  
**Canonical PR:** #3495 OPEN / DRAFT / UNMERGED.

This dated source audit supersedes the older implementation snapshot above wherever it conflicts:

- **Home Center filter:** already wired in `lib/main.dart`; it reads canonical Task `centerId`, exposes the Center filter card, selected chips and clear behavior. Do not rebuild it. Exact-SHA combined-filter acceptance remains required.
- **Quick Capture Center selection:** already present in `lib/quick_capture_dialog.dart`; `centerId` is written to the Task draft and covered by `test/quick_capture_dialog_test.dart`. Do not add a second selector.
- **Task Detail Center display:** already present through `centerTitleForId` in `lib/task_detail_page.dart`, with a focused test in `test/task_detail_center_display_test.dart`. Navigation/consumer parity remains an acceptance question, not a missing display implementation.
- **Report Center Center filtering:** already present in `ReportCenterPage` and `TaskReportFilter`, including Center selections and active filter chips. Center-aware aggregate correctness and export acceptance remain open.
- **Center management loading:** `CenterStore.loadAllProjectLinks()` already provides a canonical batch query. The page previously issued one serialized `projectIdsForCenter` query per Center. The page now loads the full link snapshot once and derives per-Center counts from it. A regression test covers one linked and one unlinked Center. This is a targeted N+1 reduction; it is not a claim that the historical Center widget timeout root cause is fully resolved.
- **Project restore graph:** current `ProjectStore.replaceAll` updates matching Project IDs in place and blocks deletion of still-referenced Projects; the existing file-backed regression test covers Center/Category edges and unknown metadata. Independent production Backup A→B repeat/rollback acceptance remains a separate gate.
- **Templates:** no runtime Template capability/store/page was found in the audited `lib/` tree; this remains a genuine product gap and must not be reported as implemented.

**Changes on the canonical branch:**
- `b8103ce749e637ef8a84ba6c209368ad1b83e8f7` — Center management reads all Center↔Project links with one batch query instead of N per-Center queries.
- `8174325c4d9d338d653879ac4236523704497a18` — regression coverage for linked/unlinked Center project counts.

**Verification:** source files and test were committed on PR #3495. Exact-SHA Build, Device Smoke and persistence results for this code SHA are not yet established. No PASS is claimed from the source diff alone.

**Next safe actions:** continue the independent Template requirements/source audit and backup/restore acceptance preparation while the exact-SHA checks run; do not duplicate already implemented Center selectors/filters. Main remains read-only; no merge, release, deployment or production-data operation is authorized.


## Center lifecycle vertical slice — 2026-12-01

**Code/test source SHA before this ledger update:** `984075356737d48900a5556c8e831809be0ea68c`.

- Center Management now reads Center↔Project counts through one `CenterStore.loadAllProjectLinks()` batch query rather than one query per Center.
- Center Management now exposes a guarded Delete action. It uses the existing `CenterStore.delete` owner; the store refuses deletion while Project or Task references remain. The UI explains the block and leaves the Center/links intact.
- Regression tests cover the batch count projection, successful deletion of an unreferenced Center, and refusal to delete a Project-linked Center while preserving its link.
- Changes: `b8103ce` (batch link read), `8174325` (batch projection test), `79d03f9` (guarded Delete UI), `9840753` (delete lifecycle tests).
- Exact-SHA CI for the latest source commit is not yet established. The new UI/tests are IMPLEMENTED / NOT VERIFIED until Build and Device Smoke complete on the final candidate SHA.
- The separate historical Center widget timeout diagnosis remains open; this optimization reduces query fan-out but is not claimed as a proven root-cause fix.

## Task Template recovery audit — 2026-12-01

- The canonical branch tree has no active Task Template / Project Template model, Store, service or management page; schema is currently G1 version 9.
- Historical PR #3052 contains a Task Template / Project Template implementation and schema version 17, but it is a 406-file draft based on a different architecture. Its files cannot be copied wholesale into the canonical v9 branch.
- The preserved historical Task Template contract explicitly includes execution-history exclusion and a due-date/reminder offset requirement that the historical clone implementation did not fully satisfy. The contract is archived/supplemental, not current active authority by itself.
- No template code or schema was ported in this audit. Next safe step: reconcile the active REV10 TEMPLATE-001 requirement and owner-approved semantics against the archived source, then adapt only the minimum dependency closure with an additive migration, backup/restore coverage and deep-clone identity tests. No guessed date behavior or new parallel store.


## Live anti-forgetting checkpoint — 2026-12-01 — code SHA \`acb9263140c648910de5106d6db1e377e8161802\`

**Canonical route:** PR #3495 / \`recovery-02/main-based-integration\` → \`main\`.  
**Main:** \`45e4202b03a434459e4c021a04efa7e8396359db\` (read-only).  
**Code SHA audited:** \`acb9263140c648910de5106d6db1e377e8161802\`.  
**PR:** OPEN / DRAFT / UNMERGED. **Product acceptance:** NOT ACCEPTED. **Release:** NO-GO.

This checkpoint supersedes earlier source descriptions and SHA snapshots wherever they conflict. It does not erase historical evidence.

### Exact current-SHA CI state at checkpoint

| Gate | Exact run | Observed state | Acceptance |
|---|---:|---|---|
| Governance | 46722326998 | SUCCESS | PASS for governance contract only |
| Flutter Analyze + six test shards + Debug/Release APK + trace | 46722326965 | Analyze SUCCESS; six shards, APKs and trace IN PROGRESS | NOT COMPLETE |
| Device Smoke | 46722327268 | Preparation SUCCESS; Home and Quick Capture IN PROGRESS; remaining lanes QUEUED | NOT COMPLETE |
| Calendar Provider | 46722327262 | IN PROGRESS | NOT VERIFIED |
| Follow-up file persistence | 46722326936 | SUCCESS | PASS for its single file-backed Follow-up scenario only |
| COMMAND 20-E | 46722327000 | Storage-persistence IN PROGRESS | NOT COMPLETE |

No aggregate Build, Device Smoke or COMMAND 20-E PASS is claimed. These run IDs are tied to the exact code SHA above. A later documentation commit does not inherit acceptance; poll its own exact-SHA workflows.

### Preceding exact-SHA diagnosis — \`3632a27778703a92ff4aaf280a04fe4ea023a38b\`

- Governance, Calendar Provider and Follow-up file persistence completed SUCCESS.
- Device Smoke preparation and seven scenarios completed SUCCESS; Calendar scenario was still IN PROGRESS at last poll.
- Build Analyze failed because \`project_category_store.dart\` imported \`project_category_sql_writer.dart\` without using the imported symbol. Debug APK succeeded. Release APK failed before compilation because Maven Central returned HTTP 429 while Gradle resolved Kotlin artifacts.
- COMMAND 20-E storage job's Flutter Analyze failed on the same unused import; the file-backed ProjectStore test and SharedPreferences write→stop→fresh-process-read steps succeeded. Its complete-evidence collector was still running.
- The recursive/ambiguous helper call was corrected in \`acb9263140c648910de5106d6db1e377e8161802\` by aliasing the import and calling the top-level SQL writer explicitly. Fresh exact-SHA Build/Device/COMMAND checks above are the required verification.

### Confirmed implementation and stale-finding corrections

- Task Editor Category identity fix: \`d2915992a3e9ce44143c70dafd4dda16fea3e84b\`. Changing/clearing Category no longer carries the previous canonical Category ID.
- Project↔Category SQL writer extraction: \`f7d40cb57bc805468fff4c608fddcc15d61d6c8d\`; the alias/dispatch correction is \`acb9263140c648910de5106d6db1e377e8161802\`. Verify the canonical writer and transaction/rollback tests on the current SHA.
- Restore graph order: \`937561f2e98742cf412493d62fc06378eb75df88\` and \`0fdeaf26712e32d9ae53afbea542a65903c1f81b\`. Both user-facing restore orchestrators create graph endpoints/edges before Tasks and apply Project↔Task membership after Tasks.
- Restore rollback membership ordering: \`3632a27778703a92ff4aaf280a04fe4ea023a38b\`. Rollback clears imported Project↔Task edges before restoring the previous Task snapshot.
- Project creation duplication note in Issue #3458 is stale: current \`Wave2ProductFastTrack.createProject\` delegates to \`TaskProjectAssignmentService.createProject\`; both no longer independently construct/persist Projects.
- Quick Capture Center selection and Task Detail Center display already exist. Home applies five dimensions (Time, Center, Project, Category, Tag); selected values are OR within a dimension and the dimensions compose with AND in \`main.dart\`. Do not recreate these capabilities.
- Bottom navigation source order is Home, Calendar, Notebook, Next Action, More. Reports are not in the primary five.
- Report Center already receives Centers and exposes Center filter chips. Acceptance of aggregates/export remains open.
- Notebook, Person Directory, Center Management, Reminder Window and Calendar provider code exist. Their implementation presence is not end-to-end product acceptance.
- G1 schema is v7 on Main and v9 on the canonical branch. Sequential historical Main-v7→canonical-v9 migration and parity remain NOT ACCEPTED; do not silently claim v20 or fabricate intermediate migrations.
- Release signing is a confirmed blocker: \`android/app/build.gradle.kts\` currently sets release \`signingConfig\` to the debug config. A Release APK build is not proof of an official signed release.

### Ordered remaining work — reuse existing execution IDs and Issues

| Order | Existing execution ID | Priority | Remaining work / closure evidence | Existing owner |
|---:|---|---|---|---|
| 1 | AUD-CI-001 | P0 | Finish Analyze, all six test shards, Debug/Release APK and trace on one exact SHA. Diagnose each failed shard from its own logs; do not increase timeouts, skip tests or weaken assertions. | #2102 / PR #3495 |
| 2 | AUD-DB-001 | P0 | Prove sequential Main v7→branch v9 migration using the genuine historical file-backed fixture; preserve IDs, omitted/NULL/empty/false/true values, unknown nested metadata, Reminder identity and relationships; verify integrity/FKs, idempotency, injected rollback and retry. | #3458 / #3641 |
| 3 | AUD-M2M-001 | P0 | Finish one canonical read/write/query path for Center↔Project and Project↔Category across ProjectStore, CenterStore, ProjectCategoryStore, Task assignment, selectors, management, Home, Notebook, Search, Calendar and Reports. Verify all writes are transactional and preserve legacy \`project_items\` until parity is proven. | #3458 / #3550 / #2580 |
| 4 | AUD-BACKUP-001 | P0 | Complete real independent SQLite A→portable backup→independent SQLite B restore; compare full IDs, metadata, NULL/presence, Task/Project/Center/Category/Tag/Person/Follow-up/Reminder/Calendar links; repeat restore without duplicates; inject failures at each mutation boundary; prove rollback and destination preservation. Audit whether \`ProjectBackupBridge.restoreProjects\` has any production caller; do not treat an unused helper as the production restore path. | #3619 |
| 5 | AUD-BACKUP-002 | P0 | On exact SHA, prove encrypted Backup completion, invalid-passphrase no-write, exactly-one-write success, exception recovery and busy-state release. Directory-load source fix is implemented but root cause is not accepted until test/trace proves it. Preserve secrets and personal data from logs. | #3671 |
| 6 | AUD-REGRESSION-001 | P0 | Reconcile installed-build regressions from historical PR #1901 against current source and owner reference. Recover only independently justified fixes on the canonical PR; no blind merge/rebase. | #1901 |
| 7 | AUD-RELEASE-001 | P0 | Fix official release signing through owner-authorized keystore/fingerprint; verify APK SHA-256 and signer identity; complete all technical/product gates and obtain explicit owner release approval. Debug-signed Release APK is not publishable. | #2102 / PR #3495 |
| 8 | AUD-HOME-001 | P1 | Prove all five Home filters against real SQL data, OR-within/AND-across behavior, reset/search composition and compact RTL usability. Existing screenshot shows only the first three cards in the initial 320px viewport; verify horizontal discoverability and obtain visual owner acceptance. | #3550 / #1901 |
| 9 | AUD-CENTER-001 | P1 | Complete Center lifecycle, archive/restore/dependency-safe delete, Task Editor/Quick Capture/Task Detail consumers, link navigation and physical-device RTL acceptance using the existing CenterStore. | #3550 |
| 10 | AUD-REMINDER-001 | P1 | Verify actual OS-notification-origin launch of the existing four-action Reminder Window (Stop/Follow-up/Snooze/Complete), full-screen-intent denial fallback, foreground/background/closed-process, exact-alarm/notification permissions, same-Reminder snooze replacement, reboot and real-device behavior. Direct DialogRoute widget smoke is not OS-origin proof. | #3646 |
| 11 | AUD-CALENDAR-001 | P1 | Complete event identity/restart/cleanup and physical-device acceptance; prove sync destination migration across two writable calendars and no duplicates. Provider CRUD PASS on a one-calendar emulator does not close two-destination migration. | #516 / #2102 |
| 12 | AUD-PEOPLE-001 | P1 | Complete Person Directory CRUD, stable IDs/tombstones, Task/Follow-up links, backup/restore and report behavior. | #1901 / existing People sources |
| 13 | AUD-NOTEBOOK-001 | P1 | Complete Note editing, search, shared Category/Tag/Project UX, archive/trash/restore, persistence and backup parity. Reuse the current Notebook repository. | #2580 / #1901 |
| 14 | AUD-REPORT-001 | P1 | Prove Center-aware distinct Task counts, per-Center progress/delay, combined filters and actual View/Share/Print/Export/PDF Persian RTL rendering. | #2385 / #3550 |
| 15 | AUD-REPEAT-001 + AUD-CHECKLIST-001 | P1 | Verify recurrence/timezone/rule edits, independent occurrence completion/history/progress and per-occurrence checklist; preserve disabled checklist rows and history through reopen/backup/restore. Reuse canonical Task occurrence state. | #2254 |
| 16 | AUD-TEMPLATE-001 | P1 | Runtime Task/Project Template model, Store, service and page are absent. First reconcile owner-approved semantics (history exclusion, date/reminder offsets, clone identity, checklist reset, links); then implement minimal additive migration and deep-clone/backup tests. Do not copy historical PR #3052 wholesale. | REV10 TEMPLATE-001 |
| 17 | AUD-RTL-001 | P1 | Complete app-wide Vazirmatn 300/400/500/600/700, Jalali/RTL, 48dp touch targets, accessibility/TalkBack, 200% text scaling, empty/loading/error states and supported-width/physical-device review. | #1901 / typography contracts |
| 18 | AUD-REPO-001 | P1 | Reconcile the canonical PR's unusually large scope and historical inventory. Current compare: 1,092 commits ahead / 0 behind; compare response lists 300 files, while PR metadata reports 420 changed files, +97,440/−3,001 lines. Audit unique commits, dependencies and historical PR/branch contributions before any merge or cleanup; preserve all refs/history meanwhile. | PR #3495 / #2102 |

### Future architecture review — not release acceptance claims

Keep these as separate proposals/decisions until the owner authorizes a concrete slice: UUIDv7 compatibility; shared Activity identity across Task/Reminder/Follow-up/Calendar; recurrence/timezone semantics; Waiting For ownership; Persian search normalization/FTS5; integer minor-unit money; archive/soft-delete/retention; Android exact-alarm/Doze/reboot; SQLite WAL/concurrency/one-writer hardening; local database encryption/key lifecycle; privacy-safe diagnostics; accessibility. No parallel stores or speculative schema changes.

### Permanent stop rules

- One development route: PR #3495. Main read-only.
- No new duplicate Issue, PR, Store, repository, scheduler, Calendar engine or Backup format.
- No destructive migration against user data; use disposable historical fixtures.
- Preserve IDs, unknown fields, history, relationships and all valid backups.
- No test weakening, timeout inflation, skipped scenarios or fabricated evidence.
- Every PASS must name exact SHA, run, job, test/scenario and artifact.
- No merge, release, deployment, production database operation, branch deletion or history rewrite without explicit Product Owner approval.


---

## Live async regression checkpoint — 2026-12-02 — 983d8d4

**Current canonical HEAD:** '983d8d411a39e25e2ded69e4072e3806c47269ff' on PR #3495 / 'recovery-02/main-based-integration'. Main '45e4202b03a434459e4c021a04efa7e8396359db' remains read-only.

- 'AUD-CI-001': Build '46840054841' FAILURE. Analyze and Debug/Release APK jobs SUCCESS; trace JSONL job failed because Center/Home/Backup widget regression suites returned non-zero. Six quality shards were cancelled, not passed. Trace artifact present; JSONL structure validator passed.
- 'AUD-CENTER-001' / 'AUD-CI-001': Center test 'creates, searches, edits and sorts Centers' timed out at 2 minutes. The runner logged two 'work_complete' events, but the test never reached 'project_seeded'; the later Guarded function conflict shows a pending 'WidgetTester.pump' from 'waitForRealAsync' line 55 when the framework pumped after timeout. Root cause still NOT ISOLATED.
- 'AUD-BACKUP-001' / 'AUD-CI-001': Backup suite showed repeated Guarded function conflicts. First failing operation must be recovered from exact logs before any behavior change. Encrypted backup trace sub-suite returned success; this does not accept independent physical A→B restore.
- Device Smoke '46840054884': SUCCESS 8/8 scenarios (Home, Quick Capture, SQL persistence, SQL migration, Backup/Restore, People, Calendar, Reminder Window).
- Calendar Provider '46840054739': SUCCESS. Follow-up File Persistence '46840054633': SUCCESS. Governance '46840054810': SUCCESS.
- 'AUD-CI-001' / COMMAND 20-E '46840054722': storage-persistence phase SUCCESS; complete-evidence failed; overall NO-GO.

**Next bounded slice:** isolate the pending-pump/caller-Zone completion behavior across TaskStorageLock, waitForRealAsync, and the Center ProjectStore initialization chain. Inspect Home and Backup first failures separately. Verify whether the new direct-await regression in flutter_async_cleanup_test.dart is compatible with FakeAsync; correct the test harness only if proven. Preserve assertions/timeouts. Then run exact-SHA focused tests and all aggregate gates.

**Status:** Product acceptance NOT ACCEPTED; Release NO-GO. No Main write, merge, release, deployment, production-data operation, force-push, history rewrite, test weakening or timeout inflation.


---

## Product Owner delivery authorization — 2026-12-02

The Product Owner explicitly authorized necessary completion actions, including merge and release. This removes the need to request the same permission again. It does not waive the existing technical acceptance gates or data-preservation requirements. Merge/release remain blocked until exact-SHA Build, Device Smoke, COMMAND 20-E, sequential migration parity, independent Backup A→B/rollback, official signing, historical regression and PR-scope reconciliation are accepted. Current disposition: NO-GO; no merge or release executed.


---

## Live test-harness correction — 2026-12-02 — b1fc1df

**Latest exact SHA:** 'b1fc1df997b22adfb7928c23b06cf139712cd3bb' on canonical PR #3495 branch. Diff is test-only and changes only 'test/support/flutter_async_cleanup_test.dart'.

The second TaskStorageLock queue-drain widget test had directly awaited its caller Future while running under FakeAsync. That bypassed the established waitForRealAsync pump/yield handshake used by the first test and could deadlock the test binding before it delivered the completion. Both queued actions now use waitForRealAsync; 42/43 result assertions remain; each has a 2-second operation watchdog. No production code, assertions, test selection or existing timeout values were weakened/changed.

**Evidence boundary:** source correction verified by fetching the committed file and commit diff. Focused test execution and CI are NOT YET VERIFIED. Workflow lookup for b1fc1df returned no PR-triggered runs at checkpoint time. This does not close AUD-CI-001 or prove the Center/Home/Backup regressions fixed. The Center 2-minute timeout before 'project_seeded' remains unroot-caused.

**Next execution:** focused helper + Center tests on exact b1fc1df; inspect current workflow state; run exact-SHA aggregate Build, Device Smoke, Calendar Provider, Follow-up Persistence, Governance and COMMAND 20-E. Continue P0 data migration, relationship parity, independent A→B restore/rollback and release signing. Product acceptance NOT ACCEPTED; Release NO-GO.


---

## Live workflow observation — 2026-12-02 — 569d8e0

Exact product/test candidate: '569d8e026da0a974eb1e4d56658fe0c75b9051f7'. Main remains read-only at '45e4202b03a434459e4c021a04efa7e8396359db'.

- Build '46884796089': Analyze SUCCESS; six test shards, both APK jobs and trace JSONL validation IN_PROGRESS. Aggregate not complete.
- Device Smoke '46884796012': preparation SUCCESS; Home SUCCESS; Quick Capture IN_PROGRESS; six remaining scenarios QUEUED. Aggregate not complete.
- COMMAND 20-E '46884796114': parser tests, ProjectStore file-backed test, Analyze and setup SUCCESS; real SharedPreferences process-boundary persistence IN_PROGRESS; overall unknown.
- Calendar Provider '46884796093': real provider acceptance IN_PROGRESS.
- Follow-up File Persistence '46884796061': SUCCESS.
- Governance '46884796158': SUCCESS.
- Live log download for active jobs returned BlobNotFound; step summaries still available. This is a log retrieval limitation, not test failure.
- Source audit confirms release variant still signs with debug config. Official signing remains an open release blocker. Never commit secrets.
- Schema v9/REV10 migration and independent SQLite A→B/rollback test files exist; end-to-end execution and sequential v7→v9 historical parity are not yet proven.
- Product acceptance NOT ACCEPTED; Release NO-GO. No Main write/merge/release/deployment or test weakening.

Next: observe exact-SHA jobs to completion and diagnose any first failure; then prove migration parity, relationship graph integrity, independent restore/rollback and official signing.


---

## Permanent continuation lock — UX-MORE-LESS-001

**Requirement source:** [REV10-MASTER-REQUIREMENT-LEDGER.md](REV10-MASTER-REQUIREMENT-LEDGER.md#ux-more-less-001)  
**Status:** ACTIVE · P1 · IMPLEMENTED PARTIALLY / TEST PENDING / NOT ACCEPTED  
**Canonical code:** `lib/widgets/expandable_text.dart`  
**Canonical UI primitive:** `ArvinExpandableText` — extend this one; do not create a second expand/collapse widget.

### Anti-forgetting rule

This requirement is part of the permanent Arvin product contract. Every continuation command, handoff, new conversation and UI audit must retain it as an OPEN acceptance item until its closure evidence is recorded in the requirement ledger. Never drop it from the roadmap because another feature or CI blocker takes priority. It may be deferred operationally while a protected validation run is active, but it may not be forgotten, silently removed, duplicated or marked complete without proof.

### Required completion path

1. Search the current codebase for every user-visible truncation/ellipsis, fixed maxLines, clipped description, subtitle and long-text preview. Inspect actual rendered content; do not blindly replace titles or intentionally compact metadata.
2. Reuse `ArvinExpandableText` for every applicable long-content surface: Task and follow-up details/history, Notebook, Calendar descriptions and daily content, FollowUp Office, Person, Center, Project, Category, Templates, Reports and any other discovered surface.
3. Preserve full source text, newlines, RTL, accessibility/text scaling and independent state per card. Short text must not show a redundant button. Never alter persistence or stored values.
4. Add focused regression tests for the shared widget and each materially different surface; test short/long/multiline text, expansion, collapse, narrow layouts, RTL, 200% scaling, independent cards and no overflow.
5. Run exact-SHA tests and at least one device-level interaction. Record run/job/artifact and tested SHA. A test file existing is not a PASS.
6. Update the canonical requirement ledger and this registry with changed files, commit SHA, exact evidence and remaining surfaces. Close only when all discovered applicable surfaces are integrated and accepted.

### Current checkpoint

At candidate `3451d412c8e13e5299f2d6b2bb66ffe7c46c7d5f`, the shared widget and initial Notebook, Task Detail description and Calendar description integrations exist. The focused widget test exists, but its passing result is not yet verified on this candidate. FollowUp Office note/result, Task Detail follow-up timeline, Report Center waiting-follow-up summaries and Calendar Daily Content are known pending surfaces. Continue the audit for all other truncation sites. This checkpoint does not claim completion.

### Deduplication

The permanent requirement ID is `UX-MORE-LESS-001`. Do not create another issue/requirement for the same behavior. All follow-on tasks and commits must reference this ID. Product acceptance is separate from implementation and test status.


---

## Live evidence addendum — 2026-12-03 — canonical HEAD f1855a1

This addendum updates evidence pointers only; it creates no new work item and supersedes older live-status labels where they conflict.

- Canonical PR #3495 HEAD at audit: `f1855a1c0ebeacbcd948e326d5237752a6b42d53`; OPEN / DRAFT / UNMERGED. Main `45e4202b03a434459e4c021a04efa7e8396359db` remains unchanged.
- Exact-SHA Device Smoke `46976282136`: SUCCESS (Home, Quick Capture, SQL Migration, SQL Persistence, Backup/Restore, People, Reminder Window, Calendar).
- Calendar Provider `46976282032`, Follow-up File Persistence `46976282010`, Governance `46976282036`: SUCCESS.
- Build `46976282103`: CANCELLED; Analyze and Debug/Release APK succeeded; six quality shards and trace cancelled.
- COMMAND 20-E `46976282004`: CANCELLED; storage-persistence succeeded; complete-evidence cancelled.
- GitHub job rerun attempt was rejected with HTTP 403 (containing run already running); no rerun evidence exists.

### DB-MIG-001 evidence correction
The canonical branch contains an actual physical Main-v7 fixture and v7→v9 regression tests at:
- `test/services/g1_drift_schema_real_main_v7_fixture_test.dart`
- `test/services/g1_drift_schema_v7_migration_test.dart`

These cover source fixture preservation, injected rollback/retry, close/reopen, FK/integrity checks and repository readback. They are source-present, but NOT VERIFIED on f1855a1 because Build shards were cancelled. Keep DB-MIG-001 OPEN / NOT ACCEPTED until exact-SHA execution and full parity proof pass. Historical direct v7→v19 evidence is separate and does not close this gate.

Next: trigger the full exact-SHA Build/trace and COMMAND 20-E; inspect migration, Center/Home/Backup and async cleanup failures separately; then continue M2M and independent A→B restore acceptance. No duplicate migration runner, test inventory or Issue.


---

## ARVIN COMPLETE output binding — 2026-12-03

The single authoritative execution-to-output contract is now `docs/project-continuity/ARVIN_COMPLETE_OUTPUT_MAP.md` (created at commit `305697c9c45bda42b4de282231077b59f19f70e0`).

Every workstream is now mapped to:
- implementation output and canonical source of truth;
- exact CI workflow and expected artifact/log;
- data-integrity and rollback proof;
- objective acceptance gate;
- exact-SHA checkpoint fields and next action.

Use its permanent workstream lanes: DB-MIG-001, DB-BACKUP-001, REL-001, DAILY-FLOW-001, REM-CAL-001, UX-RTL-001, RELEASE-001, DELIVERY-001. Reuse existing requirement IDs; do not create duplicates. The map explicitly binds Build trace, Device Smoke screenshots, COMMAND 20-E evidence, Calendar Provider CRUD evidence, Governance, FollowUp persistence, signed APK/hash and final release validation outputs.

Global gate remains PRODUCT ACCEPTANCE NOT ACCEPTED / RELEASE NO-GO. Main remains read-only. This map is a delivery contract, not a claim that the listed work is complete.


---

## Live exact-SHA evidence refresh — 2026-12-03 — b024b7a0952b2e478568d6ae00f3fb9baaf92401

**Canonical route:** PR #3495 / `recovery-02/main-based-integration`. Main remains read-only at `45e4202b03a434459e4c021a04efa7e8396359db`. This is an evidence/checkpoint update only; no product/schema code or user data was changed.

### Exact-SHA results recovered from GitHub Actions

Target SHA: `b024b7a0952b2e478568d6ae00f3fb9baaf92401`.

- Device Smoke run `46964603954`: SUCCESS, all 8 scenarios (Home, Quick Capture, SQL persistence, SQL migration, Backup/Restore smoke, People, Reminder Window, Calendar).
- Follow-up File Persistence run `46964603984`: SUCCESS.
- Governance run `46964604072`: SUCCESS.
- Calendar Provider run `46964604092`: SUCCESS.
- Build run `46964603992`: CANCELLED. Analyze, Debug APK and Release APK jobs succeeded; all six test shards and trace aggregation were CANCELLED. Therefore aggregate Build is NOT PASS.
- COMMAND 20-E run `46964603959`: NO-GO. Its file-backed ProjectStore persistence test passed; Calendar Link process-stop/fresh-process comparison passed for 8 records / 32 values; cleanup passed. The evidence collector rejected the aggregate because Build/test-shard/trace evidence was cancelled. This does not establish a Calendar persistence defect.
- The Release APK artifact was built, but release signing remains debug-configured; it is not an official publishable APK.

### Re-run limitation

A direct job rerun was attempted for the six cancelled shards and trace job. GitHub rejected it with HTTP 403: "Only jobs from the current attempt can be re-run". No rerun was performed. The available GitHub actions in this execution session do not expose workflow_dispatch. Do not mark the cancelled jobs PASS or FAIL; they remain NOT VERIFIED.

### Migration / data-integrity gate

The canonical branch contains:
- `test/services/g1_drift_schema_real_main_v7_fixture_test.dart` using the committed compressed physical Main-v7 SQLite fixture, snapshot preservation, injected rollback/retry, close/reopen, FK/integrity and canonical Task/Project repository readback.
- `test/services/g1_drift_schema_v7_migration_test.dart` with file-backed v7→v9 migration, explicit NULL/unknown-field, relationship and rollback assertions.

These tests are source-present, but their execution on the current exact SHA is NOT VERIFIED because Build shards were cancelled. DB-MIG-001 remains OPEN / NOT ACCEPTED. Independent SQLite A→B restore/rollback and complete graph/metadata parity also remain OPEN.

### Next execution order

1. Re-run Build Analyze + all six test shards + trace on a fresh exact SHA; then rerun COMMAND 20-E evidence aggregation on that same SHA.
2. Execute both v7 fixture/migration tests on that SHA and inspect the first failing assertion/log before changing code.
3. Continue independent SQLite A→B backup/restore, repeated-restore and injected rollback proof.
4. Keep PR #3495 OPEN / DRAFT / UNMERGED; Main read-only. No release until official signing and every product/data gate passes.

**Disposition:** Product acceptance NOT ACCEPTED; Release NO-GO. This addendum records verified run evidence and does not upgrade cancelled or missing gates.


---

## Live checkpoint refresh — COMMAND 24-R — 2026-12-03 15:35 UTC

Canonical refs re-read after the COMMAND 23-R documentation update:
- PR #3495 remains OPEN / DRAFT / UNMERGED; base Main `45e4202b03a434459e4c021a04efa7e8396359db`; branch `recovery-02/main-based-integration`; current head at checkpoint `ab3928047a050c5835f335133a4f9f38457cedbf`.
- Main remains unchanged/read-only.
- Compare metadata: 1,207 commits ahead, 0 behind; 440 changed files. This integration delta remains a material review gate; do not infer merge acceptance from mergeable metadata.
- PR #3736 remains CLOSED and is not a second development path.

### Exact code candidate and current CI (code SHA `cd90754f81bece22ed9e95a70368fe5f63e09ee7`)
- Build `47136655555`: Analyze SUCCESS; six test shards, trace and Debug/Release APK jobs were cancelled in the observed attempt. Aggregate Build is NOT PASS.
- Device Smoke `47136655748`: preparation/scenario jobs were cancelled during the first observed attempt; later retry attempt was observed with preparation queued. No aggregate Device Smoke PASS.
- COMMAND 20-E `47136655738`: storage-persistence job remains QUEUED at last poll. No PASS.
- Calendar Provider `47136655765`: job `144360470585` IN_PROGRESS at last poll; downloadable logs returned BlobNotFound. Treat result as pending/unavailable, not PASS or FAIL.
- Governance `47136655763`: CANCELLED.
- Follow-up File-backed SQLite Persistence `47136655441`: SUCCESS.
- A rerun request for cancelled Build/Device jobs returned HTTP 403 stating the workflow run containing the job is already running. No successful rerun is claimed.

### Confirmed product/code changes from COMMAND 22/23
- Four test/analyzer repairs committed (Backup frame helper, TaskStore import, Home fixture syntax, unused import removal).
- Release no longer falls back to Debug signing; unsigned PR release artifacts are explicitly labelled/rejected as official signed release; release closure requires protected keystore inputs and exact certificate SHA-256 verification.
- Home source at `cd90754...` includes all five filters (Time, Center, Project, Category, Tags) and Center selection/search/chip/no-Center behavior; targeted contract test exists. Exact-SHA test/device acceptance remains pending.
- Canonical schema is v9. The Main-v7 physical fixture and file-backed v7→v9 tests exist in source and exercise rollback/retry/reopen/preservation. This is source/test presence, not a successful exact-SHA migration test run. Do not invent a separate v7→v8 no-op stage.
- PR #3736's checked Occurrence migration/schema/round-trip/fixture files are already represented in #3495; no blind cherry-pick or second implementation lane.

### Current entity disposition (source presence ≠ accepted product)
- Task / Checklist / Occurrence: canonical SQL TaskStore and Occurrence mirror/migration source present; complete historical migration + backup/restore parity NOT ACCEPTED.
- Project / Center / Category / Tag: stores and normalized relations present; full historical migration, consumer parity and independent restore proof NOT ACCEPTED.
- Follow-up: file-backed SQLite persistence SUCCESS on candidate SHA.
- Person Directory: model, migration and management page source present; full lifecycle/backup/device acceptance NOT ACCEPTED.
- Reminder / Calendar: implementation and test source present; OS-notification lifecycle and current Calendar Provider acceptance remain pending.
- Notebook / Reports / Next Action: source paths exist; end-to-end product acceptance NOT ESTABLISHED.
- Backup/Restore: tests and bridge code exist; independent fresh A→B physical SQLite restore, repeated restore and late rollback remain NOT ACCEPTED.
- Vazirmatn/RTL: source and tests exist; exact-SHA visual/device acceptance NOT ESTABLISHED.

### Immediate next action
Wait/poll exact candidate runs `47136655555`, `47136655748`, `47136655738`, `47136655765`, then inspect every completed failing job's logs before code edits. If workflow attempts remain stuck/cancelled, trigger fresh full workflows on a fresh code SHA through supported Actions UI/dispatch. Do not weaken tests or increase timeouts without measured root-cause evidence.

### Release and merge
Official signing secrets must be configured by the repository owner in GitHub Actions Secrets; connector cannot read or set secret values. Never paste keystore/passwords into chat. Product acceptance remains NOT ACCEPTED; Release NO-GO. No merge, release, deployment, Main write, branch deletion, history rewrite, or production-data mutation occurred in this checkpoint.


---

## MAIN ↔ CANONICAL BRANCH RECONCILIATION — LIVE CHECKPOINT 2026-12-07

The latest live Git-graph correction and execution plan are maintained in [MAIN-BRANCH-RECONCILIATION-CHECKPOINT.md](MAIN-BRANCH-RECONCILIATION-CHECKPOINT.md). It supersedes earlier shorthand that described the refs as diverged: current compare is Main ancestor / canonical ahead / zero behind. Do not merge Main into development or rewrite history. Main remains read-only; PR #3495 remains the only promotion route. Product acceptance and release remain NO-GO pending exact-SHA Build, COMMAND 20-E, migration/data parity, independent Backup/Restore, promotion guard, official signing and final acceptance.
