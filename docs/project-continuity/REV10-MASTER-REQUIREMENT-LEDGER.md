# REV10 Permanent Requirement Ledger
**Updated:** 2026-11-22 09:09 Asia/Tehran
**Repository:** mobinpda-lab/Arvin-clean
**Canonical route:** PR #3495 / `recovery-02/main-based-integration`
**Baseline:** REV10
**Starting verified candidate:** `16944fb7dc7f8d5da682a259a4b6d46de9d85156`
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` (read-only)

This is an append-only operational ledger. Implementation, testing and acceptance are independent dimensions. Status vocabulary for implementation/testing/acceptance: NOT IMPLEMENTED, IMPLEMENTED, PARTIAL, TEST PENDING, TESTED, ACCEPTED, BLOCKED, SUPERSEDED. Never infer ACCEPTED from IMPLEMENTED or from an unrelated green workflow. Evidence is SHA-scoped.

| Requirement ID | Product entity / requirement | Implementation status | Test status | Acceptance status | Source / test references | Last verified SHA | Commit / evidence | Remaining defect / next action | Priority |
|---|---|---|---|---|---|---|---|---|---|
| TASK-001 | Preserve Center/Project/Category IDs on unrelated Task edit | IMPLEMENTED | TEST PENDING | NOT ACCEPTED | `lib/task_editor_dialog.dart`; `test/task_editor_dialog_test.dart`; `test/task_hierarchy_optional_presence_test.dart` | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | `aaefe268`, `5c567e83` | Run exact-head Build and editor regression; add user-facing Center selection/change/clear | P0 |
| TASK-002 | Preserve Task extensionData and unknown JSON keys | IMPLEMENTED | TEST PENDING | NOT ACCEPTED | `lib/models/task.dart`; Task editor and optional-presence tests | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | `5c567e83` | Verify end-to-end save/reopen and unknown nested values on exact SHA | P0 |
| TASK-003 | Distinguish absent optional fields from explicit NULL | IMPLEMENTED | TEST PENDING | NOT ACCEPTED | `lib/models/task.dart`; `test/task_hierarchy_optional_presence_test.dart`; `test/task_center_relation_persistence_test.dart` | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | `5c567e83` | Exact-head Build/SQLite restart proof; verify editor preserves all three states | P0 |
| TASK-004 | Task→Center select/change/clear in Task Editor | PARTIAL | TEST PENDING | NOT ACCEPTED | `lib/task_editor_dialog.dart`; `lib/services/center_store.dart` | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Current source inventory | Reuse CenterStore; add selection callback and explicit clear semantics; wire save path | P0 |
| TASK-005 | Task Detail Center label and navigation | NOT IMPLEMENTED | NOT TESTED | NOT ACCEPTED | `lib/task_detail_page.dart` | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Current source inventory | Resolve Center by stable ID and expose grounded navigation/action | P0 |
| TASK-006 | Quick Capture Center selection and persistence | NOT IMPLEMENTED | NOT TESTED | NOT ACCEPTED | `lib/quick_capture_dialog.dart` | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Current source inventory | Reuse CenterStore and caller persistence; do not add duplicate store | P0 |
| CENTER-001 | Center model/store/management lifecycle | IMPLEMENTED | TEST PENDING | NOT ACCEPTED | `lib/models/center.dart`; `lib/services/center_store.dart`; `lib/center_management_page.dart`; `test/center_management_page_test.dart`; `test/center_store_file_persistence_test.dart` | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Existing 153-R/154-R source and test history | Exact-head test evidence; verify search/sort/archive/restore and relationships | P0 |
| CENTER-002 | Center↔Project M2M transactional persistence | IMPLEMENTED | TEST PENDING | NOT ACCEPTED | `lib/services/center_store.dart`; `test/center_store_file_persistence_test.dart` | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | 154-R test commit `e9573107` | Exact-head file-backed FK rollback/reopen evidence; add portable backup parity | P0 |
| HOME-001 | Five Home dimensions: Time/Project/Category/Tags/Center | PARTIAL | TEST PENDING | NOT ACCEPTED | `lib/home/home_filter_ui.dart`; `lib/home/home_visual_integration.dart`; `test/home/home_filter_contract_test.dart` | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Existing four-dimension implementation | Add Center as real fifth filter; no decorative control | P1 |
| HOME-002 | OR within dimensions, AND between dimensions on SQLite data | NOT VERIFIED | TEST PENDING | NOT ACCEPTED | `lib/home/grouping/home_grouping_service.dart`; `test/home/grouping/home_grouping_service_test.dart` | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Current source/test inventory | Prove real SQLite-backed filtering, reset and persisted filter state | P1 |
| SQLITE-001 | Serialize concurrent schema installation on shared executor | IMPLEMENTED | TEST PENDING | NOT ACCEPTED | `lib/services/g1_drift_schema.dart`; `test/services/g1_drift_schema_test.dart` | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | `16944fb7`; Build run `44990357417` pending | Exact-head test and CI completion; verify queue recovery after injected failure | P0 |
| MIG-001 | Historical schema fixture and sequential v7→v9 migration | BLOCKED | TEST PENDING | NOT ACCEPTED | `test/fixtures/database/historical/`; `test/services/historical_v8_fixture_test.dart`; `test/services/g1_rev10_hierarchy_v9_file_migration_test.dart` | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Issue #3458 / #3641 | Establish every real migration edge and file-backed historical parity; no fabricated no-op steps | P0 |
| MIG-002 | Migration IDs, NULL, missing Center recovery, exceptions, idempotency, rollback/retry | BLOCKED | TEST PENDING | NOT ACCEPTED | `lib/services/g1_rev10_hierarchy_v9_migration.dart`; migration tests | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Issues #3458, #3641 | Failure injection, exception ledger, repeat run and FK checks on disposable fixtures | P0 |
| BACKUP-001 | Independent SQLite Database A→B portable restore | PARTIAL | TEST PENDING | NOT ACCEPTED | `lib/backup_manager.dart`; `lib/backup_service.dart`; `test/independent_sqlite_backup_restore_test.dart` | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Issue #3619 | Complete separate physical files, stable IDs, relationships, repeated restore, rollback and destination preservation | P0 |
| BACKUP-002 | Preserve unknown fields and unresolved historical records | NOT VERIFIED | NOT TESTED | NOT ACCEPTED | Backup codecs / migration exception ledger | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Issue #3619 | Audit all serializers; never discard or fabricate ambiguous historical links | P0 |
| REM-001 | Four reminder actions: Stop / Follow-up / Snooze / Complete | PARTIAL | TEST PENDING | NOT ACCEPTED | `lib/follow_up_reminder_notification_service.dart`; `lib/services/follow_up_reminder_delivery_service.dart` | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Issue #3646 | Complete approved floating window and action semantics using existing Scheduler | P1 |
| REM-002 | Android lifecycle, process restart, notifications and reboot recovery | NOT VERIFIED | TEST PENDING | NOT ACCEPTED | Reminder delivery and Android scheduler sources | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Issue #3646 | Verify foreground/background/closed states and exact-alarm restrictions | P1 |
| CAL-001 | Calendar navigation, event relationships and restart persistence | PARTIAL | TEST PENDING | NOT ACCEPTED | `lib/calendar_page.dart`; `integration_test/calendar_card_interaction_test.dart`; `integration_test/calendar_link_shared_preferences_restart_test.dart` | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Current workflows include Device Smoke / COMMAND 20-E pending | Complete event relation and process restart acceptance on one exact SHA | P1 |
| PROJECT-001 | Project CRUD, execution model and Task assignment consistency | PARTIAL | TEST PENDING | NOT ACCEPTED | `lib/services/project_store.dart`; `lib/services/task_project_assignment_service.dart`; project tests | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | ADR-001 / ADR-2026-11-14 | Reconcile legacy `project_items` with direct Task links; no destructive ownership rewrite | P1 |
| CATEGORY-001 | Category entity and Project↔Category M2M Store/UI | PARTIAL | NOT TESTED | NOT ACCEPTED | Schema v9 migration; Project/Category management sources | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Issue #3458 | Reuse existing table; implement canonical Store/API/UI and backup relation parity | P1 |
| TAG-001 | Tags as one canonical SQLite-backed source | PARTIAL | TEST PENDING | NOT ACCEPTED | TaskStore/tag APIs; Home filter tests | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | REV10 entity matrix | Verify independent management, search/filter and backup lifecycle | P1 |
| PEOPLE-001 | People management and Task relationships | PARTIAL | TEST PENDING | NOT ACCEPTED | `lib/person_directory_page.dart`; `lib/services/task_people_service.dart`; People tests | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Existing person-directory migration | Complete directory CRUD and relation preservation/backup proof | P1 |
| FOLLOWUP-001 | Follow-up history, Task relation and reminder compatibility | IMPLEMENTED | TEST PENDING | NOT ACCEPTED | `lib/follow_up_entry_page.dart`; Follow-up repository/tests | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Run `44990357445` pending | Exact-head file-backed persistence and process restart acceptance | P0 |
| NOTEBOOK-001 | Notebook entity and cross-entity relation continuity | NOT VERIFIED | NOT TESTED | NOT ACCEPTED | Notebook sources / REV10 feature matrix | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Existing REV10 inventory | Inspect current runtime path and reconnect without duplicate entity | P1 |
| TEMPLATE-001 | Templates and deep-clone identity/relationship safety | NOT VERIFIED | NOT TESTED | NOT ACCEPTED | Template sources / REV10 feature matrix | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Existing REV10 inventory | Verify deep clone does not reuse entity IDs or lose metadata | P1 |
| REPORT-001 | Reports and cross-Center aggregate correctness | PARTIAL | NOT TESTED | NOT ACCEPTED | `lib/prayer_completion_report_page.dart`; report sources | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | REV10 feature matrix | Verify aggregate counts each Task ID once and per-Center isolation | P1 |
| GOVERNANCE-001 | One canonical PR, Main read-only, no merge/release/deploy | IMPLEMENTED | TESTED | ACCEPTED | PR #3495 metadata; governance workflow | `16944fb7dc7f8d5da682a259a4b6d46de9d85156` | Governance run `44990357385` SUCCESS | Maintain owner approval gate; recheck every new SHA | P0 |

## Permanent operating rules
1. Append new evidence; do not erase historical failures or superseded records.
2. Update each row's implementation, test and acceptance columns independently.
3. Every PASS must name the exact commit SHA, workflow run, job and relevant artifact.
4. Historical results never transfer to a newer SHA.
5. A blocked lane does not stop independent safe work.
6. No production-user database is used for migration experiments.
7. No Main writes, merge, release or deployment without explicit owner approval.

---

## MASTER EXECUTION 162-R — permanent technical architecture registrations
**Registration source SHA:** `dddbac90fbc51f55ddf5f1ae3ac1be20ded1eed1`  
**Status rule:** these are requirements/investigations, not claims of implementation, approval or acceptance. Each remains independently gated by evidence.

| Requirement ID | Technical requirement | Implementation | Testing | Acceptance | Evidence / next action | Priority |
|---|---|---|---|---|---|---|
| ARCH-ID-001 | Evaluate UUIDv7 against SQLite IDs, FKs, historical records and backup/restore | NOT IMPLEMENTED | NOT TESTED | NOT ACCEPTED | Compatibility report and reversible proposal; owner approval before ID migration | P0 |
| ARCH-ACTIVITY-001 | Define shared activity identity across Task, Reminder, Follow-up and Calendar projections | NOT IMPLEMENTED | NOT TESTED | NOT ACCEPTED | Ownership map and lifecycle invariants; reconcile ProjectExecution decision | P0 |
| ARCH-RECURRENCE-001 | Specify recurrence rules, timezone, occurrence generation, history, rule edits and missed recovery | PARTIAL | TEST PENDING | NOT ACCEPTED | Canonical recurrence contract and deterministic clock fixtures | P0 |
| ARCH-WAITING-001 | Define Waiting For ownership, transitions, follow-up identity and next action | NOT IMPLEMENTED | NOT TESTED | NOT ACCEPTED | Owner decision and persistence/query contract | P1 |
| ARCH-SEARCH-001 | Normalize Persian/Arabic Yeh/Kaf, digits, diacritics, half-space; assess SQLite FTS5 | PARTIAL | TEST PENDING | NOT ACCEPTED | Normalization contract, FTS5 compatibility and regression corpus | P1 |
| ARCH-MONEY-001 | Persist money as integer minor units with explicit currency; prohibit floating-point persistence | NOT IMPLEMENTED | NOT TESTED | NOT ACCEPTED | Typed value contract and serialization/migration tests | P1 |
| ARCH-DELETE-001 | Distinguish archive, soft delete, restore and retention using deleted_at and FK-safe rules | PARTIAL | TEST PENDING | NOT ACCEPTED | Lifecycle matrix, retention policy and failure-injection tests | P1 |
| ARCH-ALARM-001 | Verify exact alarms, Android 13+ permissions, Doze, battery restrictions and reboot recovery | PARTIAL | TEST PENDING | NOT ACCEPTED | API-level matrix and physical-device evidence | P0 |
| ARCH-SQLITE-001 | Harden WAL, busy_timeout, transactions, shared executor, single-writer and autosave conflicts | PARTIAL | TEST PENDING | NOT ACCEPTED | Concurrency stress, rollback, reopen and contention evidence | P0 |
| ARCH-ENCRYPT-001 | Assess local DB protection, backup encryption, key management and recovery; no SQLCipher without migration analysis | PARTIAL | TEST PENDING | NOT ACCEPTED | Threat model, key lifecycle and compatibility/migration decision | P0 |
| ARCH-A11Y-001 | Define TalkBack, contrast, 200% scaling, clipping, touch targets and RTL criteria | PARTIAL | TEST PENDING | NOT ACCEPTED | Automated semantics/layout checks and device evidence | P1 |
| ARCH-DIAG-001 | Define privacy-safe rotating diagnostics for migration, backup, scheduler and app failures | NOT IMPLEMENTED | NOT TESTED | NOT ACCEPTED | Redaction policy, retention limits and export format; no private content in logs | P1 |


---

## UX-MORE-LESS-001 — Permanent product requirement: expandable long text

**Priority:** P1 · **Owner:** Product UI · **Status:** IMPLEMENTED PARTIALLY / TEST PENDING / NOT ACCEPTED  
**Canonical implementation:** `lib/widgets/expandable_text.dart` (`ArvinExpandableText`)  
**Initial integrations:** Notebook preview, Task Detail description, Calendar item description.  
**Initial regression test:** `test/widgets/expandable_text_test.dart`

**Permanent requirement:** Every user-facing surface that presents potentially long user-authored or explanatory text must use the shared expand/collapse behavior. The user must not have to repeat or re-request this requirement. It remains open until the complete surface inventory is audited, all applicable surfaces are integrated, and exact-SHA automated plus device acceptance passes.

**Required behavior:** Short text has no redundant control. Long text starts collapsed to a readable preview and exposes «بیشتر ↓»; expanded text is fully readable and exposes «کمتر ↑». Preserve the complete original value, line breaks, Persian RTL layout and text scaling. Expansion must never mutate stored data. Each card/control maintains independent state. Do not introduce duplicate widgets or parallel implementations.

**Required surface inventory (verify actual text surfaces; do not assume every entity field is rendered):** Task descriptions and follow-up history; FollowUp note/result; Notebook notes and checklist previews; Calendar descriptions and daily content; Person, Center, Project and Category descriptions; template descriptions; report summaries and explanatory text; any other card, list, detail, search result or preview that truncates long content.

**Acceptance tests:** short text/no control; long single-paragraph text; multi-paragraph and newline preservation; expand/collapse round-trip; RTL; narrow viewport; 200% text scaling; independent state across multiple cards; complete original text remains unchanged; no overflow or clipped action. Add widget tests for every materially different surface and at least one device-level interaction.

**Evidence checkpoint 2026-12-02:** candidate `3451d412c8e13e5299f2d6b2bb66ffe7c46c7d5f`. Shared widget and three initial integrations are present by source inspection. The focused test file exists but has no verified exact-SHA passing result in this checkpoint. Follow-up Office, Task Detail follow-up timeline, Report Center and Calendar Daily Content are known remaining audit/integration targets. Implementation is PARTIAL; testing is PENDING; acceptance is NOT ACCEPTED. Do not close this requirement merely because the widget exists or one test passes.
