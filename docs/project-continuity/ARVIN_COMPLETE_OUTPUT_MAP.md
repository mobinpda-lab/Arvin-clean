# ARVIN COMPLETE — Execution-to-Output Contract

Date: 2026-12-03
Canonical integration: PR #3495 / `recovery-02/main-based-integration`
Base/Main: `45e4202b03a434459e4c021a04efa7e8396359db` (read-only)
Current audited candidate HEAD: `bfc96fc002bf07bb28f7359f3481ff836d718330`

This document binds every remediation workstream to concrete repository outputs, automated evidence, acceptance criteria, and a durable checkpoint. A task is not complete because code exists or a workflow was queued. It closes only when its required outputs exist, belong to the same exact SHA, and pass their acceptance gate.

## Delivery rules

1. One canonical PR and one requirement ledger. Reuse existing requirement IDs and tests; no duplicate migrations, issues, or parallel architecture.
2. Main stays read-only until all merge gates pass. No production database operation, data deletion, history rewrite, or release with debug signing.
3. Preserve existing user IDs, nulls, unknown JSON keys, ordering, relations, local-only data, and backup semantics. A green test never justifies deleting data.
4. Every run must prove `TARGET_SHA == CHECKED_OUT_SHA`. Evidence from another SHA is historical context, not a pass for the candidate.
5. Every workstream emits: implementation commit(s), regression tests, CI run/job IDs, downloadable artifacts/logs, acceptance decision, and updated ledger/checkpoint.
6. Prefer a cohesive implementation batch after audit, but split commits by independently reviewable risk boundaries. Do not combine unrelated changes merely to make one large diff.
7. Product acceptance and release authorization are separate gates.

## Workstream → output contract

| Order / gate | Scope and existing source of truth | Required repository output | Required automated evidence / artifact | Acceptance condition |
|---|---|---|---|---|
| 0. Candidate baseline | PR #3495, current requirement ledger, current schema and workflows | `docs/project-continuity/ARVIN_COMPLETE_OUTPUT_MAP.md`; exact-SHA baseline record | Build, Device Smoke, Governance, File Persistence, Calendar Provider, COMMAND 20-E run IDs and job summaries | Candidate SHA and base SHA recorded; every run classified PASS/FAIL/CANCELLED/QUEUED; no stale PASS carried forward |
| 1. DB-MIG-001 | `g1_drift_schema_real_main_v7_fixture_test.dart`; `g1_drift_schema_v7_migration_test.dart`; physical Main-v7 fixture; G1 v9 installer | Only necessary root-cause migration fix; preserve one canonical installer; focused regression tests | Build quality shards; test output for both fixture tests; migration/device smoke evidence; trace JSONL artifact | Main-v7 file migrates to canonical v9; row/ID/null/unknown-key/relationship parity; injected rollback then retry; close/reopen; FK and SQLite integrity checks all pass on same SHA |
| 2. DB-BACKUP-001 | TaskStore, ProjectStore, backup/restore service and existing independent SQLite tests | One canonical backup/restore path; additive regression coverage for missing proven cases | COMMAND 20-E artifact `arvin-command-20e-evidence`; Device Smoke artifact `arvin-device-smoke-backup-restore-<SHA>`; independent A→file→B test logs | Restore into independent DB; repeated restore is deterministic; existing destination/local-only data preserved per contract; relationships, IDs, ordering and null/unknown fields match; injected failure rolls back safely |
| 3. REL-001 | Task, FollowUp, Project, Center, Category, Tag, Person, Checklist and relation stores | Relationship ownership/consumer matrix in requirement ledger; targeted fixes only where parity gap proven | Build quality shards; SQL Persistence and SQL Migration device scenarios; focused repository/service tests; trace artifact | Create/edit/delete/reopen/backup/restore preserve all required links; no orphan, duplicate store, ID rewrite, or silent relation loss |
| 4. DAILY-FLOW-001 | Home, Quick Capture, Task/FollowUp flows, Notebook, Reports, Templates | Complete daily workflow; Notebook checklist-template UI already exists on this branch (commits `5f1ce615...` and `16dabe87...`) using canonical TaskStore fields; do not duplicate it. Remaining gaps include Home Project/Category/Center selection/filter/sort contract and full Reports/Notebook acceptance. | Device Smoke Home and Quick Capture screenshots; focused widget/service tests; evidence for Notebook/Reports and Home filters | User can capture, classify, link, schedule, review, complete, search/filter, and revisit work after restart without manual DB repair |
| 5. REM-CAL-001 | Reminder scheduling, notification receiver/launch, Calendar provider and sync | End-to-end OS notification launch and calendar integration; preserve Reminder independence from Task due date | Device Smoke Reminder Window and Calendar screenshots; Calendar Provider artifact `arvin-calendar-provider-acceptance-<SHA>`; provider CRUD evidence | Create/update/delete and notification-origin navigation pass; background/closed/reboot/permission cases pass on emulator/device; Calendar provider CREATE/UPDATE/DELETE evidence complete; Reminder does not mutate Task due date |
| 6. UX-RTL-001 | All user-facing screens, Vazirmatn, RTL, text scaling, truncation | Screen inventory and per-screen acceptance evidence; reuse existing UX requirement IDs such as UX-MORE-LESS-001 | Build tests; device screenshots; focused 200% text-scale, narrow viewport, multiline and RTL tests | No overflow/clipping; Vazirmatn and Persian RTL consistent; accessibility scaling and independent card states preserved |
| 7. RELEASE-001 | `android/app/build.gradle.kts`, release workflow and owner-controlled signing inputs | Release variant uses private signing configuration sourced from protected secrets; never commit keystore/password | Internal signed APK artifact, SHA-256 manifest, release evidence file, install/upgrade verification; final-head validation artifact | Official signing identity verified; install and upgrade pass; APK hash matches manifest; exact Main SHA and release evidence match |
| 8. DELIVERY-001 | PR #3495, governance, release-closure workflow | Final merged Main commit, versioned APK/release notes and delivery checkpoint | All required exact-head workflows green; `arvin-release-closure-<MAIN_SHA>`; `arvin-final-head-release-validation-<MAIN_SHA>`; release assets include APK, `artifact.sha256`, `release-evidence.txt` | Owner-approved release closure; PR #3495 merged only after all gates; release tag and assets verified against exact Main SHA |

## Existing CI outputs to consume

- `.github/workflows/build.yml`: Analyze, six quality shards, Debug/Release APK jobs, trace JSONL artifact named `arvin-trace-<SHA>-<RUN_ID>`; exact SHA verification is required.
- `.github/workflows/device-smoke.yml`: Home, Quick Capture, Backup/Restore, People, Reminder Window, Calendar, SQL Persistence and SQL Migration. Screenshots are uploaded under scenario-specific `arvin-device-smoke-*` artifacts.
- `.github/workflows/command-20c-storage-persistence.yml`: COMMAND 20-E storage and complete-evidence phases; final artifact `arvin-command-20e-evidence`; acceptance requires `regression_summary.json` with `overall == PASS`.
- `.github/workflows/follow-up-file-persistence.yml`: FollowUp file-backed persistence evidence.
- `.github/workflows/calendar-provider-acceptance.yml`: exact-SHA Android provider CRUD evidence artifact `arvin-calendar-provider-acceptance-<SHA>`.
- `.github/workflows/arvin-governance-validation.yml`: governance evidence.
- `.github/workflows/zero-dollar-environment-smoke.yml`: runner/SDK/emulator diagnostic only; not product acceptance.
- `.github/workflows/release-closure.yml`: manual owner approval; never auto-publishes from green CI.
- `.github/workflows/final-head-release-validation.yml`: final Main SHA and release asset/hash validation.

## Current baseline — exact candidate SHA; do not misrepresent

Canonical candidate HEAD: `bfc96fc002bf07bb28f7359f3481ff836d718330` (PR #3495, branch `recovery-02/main-based-integration`).
Main/base remains `45e4202b03a434459e4c021a04efa7e8396359db` and is read-only.

Exact-SHA workflow evidence:
- Device Smoke run `46993364109`: SUCCESS; all eight jobs PASS (Home, Quick Capture, Backup/Restore, People, Reminder Window, Calendar, SQL Persistence, SQL Migration).
- Follow-up File Persistence run `46993364026`: SUCCESS.
- Calendar Provider Acceptance run `46993364043`: SUCCESS.
- Governance Validation run `46993363988`: SUCCESS.
- COMMAND 20-E run `46993364021`: aggregate FAILURE/NO-GO. Downloaded artifact ID `15671260608` confirms ProjectStore file persistence PASS, Calendar process restart PASS (8 links / 32 values), cleanup PASS and evidence digest valid. Aggregate is blocked by cancelled/missing Build quality/Trace evidence.
- Build run `46993364083`, attempt 2: IN PROGRESS at checkpoint. Analyze, Debug APK and Release APK SUCCESS. Test-0 job `144115496130` IN PROGRESS; test-1 through test-5 and Trace JSONL CANCELLED. No aggregate Build PASS.
- Release signing still selects the debug signing config; official signing remains blocked pending protected signing inputs.

Source-backed product corrections:
- Notebook checklist-template UI is implemented on this branch in commits `5f1ce615...` and `16dabe87...`, using canonical Notebook/TaskStore fields. Do not list Template as wholly absent and do not add a second model/repository.
- Main-v7 physical fixture and v7→v9 tests exist, but exact-candidate full migration parity is not accepted.
- Schema-v9 normalized Center↔Project and Project↔Category relations and their canonical stores exist on the candidate. Full consumer parity, direct Task assignment combinations, archive/delete behavior and independent A→B/rollback acceptance remain OPEN.
- Device Smoke, Calendar Provider and Follow-up file persistence pass on this exact SHA; these do not substitute for complete Build, Trace, migration and release gates.

Global state: PRODUCT ACCEPTANCE = NOT ACCEPTED; RELEASE = NO-GO; Main remains read-only.

## Single checkpoint format

For each update append exactly one row/entry to the canonical ledger and CURRENT_STATE:
- Workstream ID and owner lane
- exact target SHA
- implementation commit(s) and changed paths
- workflow run IDs and job IDs
- artifact names / evidence URLs
- test result (PASS / FAIL / CANCELLED / NOT RUN)
- data-parity and rollback evidence
- remaining blocker and next action
- acceptance state (OPEN / ACCEPTED / REJECTED)

Do not create a new issue when an existing permanent requirement already covers the workstream. Close a requirement only when its full acceptance condition is evidenced.

## Immediate execution order

1. Poll the active exact-SHA runs already associated with `5b07a6d...`; do not launch duplicate runs while they are active.
2. Once the candidate CI settles, inspect cancelled/failed jobs and their artifacts/logs. Fix the earliest root cause that blocks multiple gates.
3. Run the existing Main-v7 physical fixture tests on the exact candidate. Do not create another migration runner.
4. Complete independent SQLite backup/restore and relation parity.
5. Deliver missing daily workflows and OS-level Reminder/Calendar behavior.
6. Resolve protected official signing inputs and complete final release validation.
7. Update this output map, requirement ledger, CURRENT_STATE and HANDOFF after every meaningful cycle.

**Global state at authoring:** PRODUCT ACCEPTANCE = NOT ACCEPTED; RELEASE = NO-GO; Main remains read-only.
