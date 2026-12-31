> **CURRENT POINTER — 2026-12-16:** This file's 2026-08-25 snapshot is historical and must not be used as live project status. For every continuation, use `docs/AI_HANDOFF_CURRENT_FA.md`, `docs/governance/README.md`, and live GitHub state. The highest-priority current owner decision is DEC-022: Task Timeline = Task Follow-up History; execution is tracked in [Issue #3877](https://github.com/mobinpda-lab/Arvin-clean/issues/3877) on PR #3495. Current code is not yet accepted against this decision. Preserve the historical snapshot below; do not treat its old branch/SHA/PR data as current.

# Arvin AI Continuation State

Last updated: 2026-08-25

## Source of truth
GitHub Reality > approved architecture decisions > docs/ARVIN_PROJECT_OPERATING_PACKAGE.md v49.0 > CI/workflow evidence > chat memory.

## Current main
Main SHA at the start of this snapshot: `ab9209114aea9cc853b31099cebe75e8206e0b70`

Latest completed PR: #147 — `feat(home): connect RTL drawer to official calendar`
- Merge method: squash
- Tested head: `ef56fd73a4ba1b677adf4db96e08bd89153563cf`
- Arvin Build #534: completed / success
- Arvin Parallel Wave #355: completed / success
- Result: Home now exposes the official Iranian calendar through the existing RTL Scaffold drawer without introducing a Router/AppShell or changing storage/migration foundations.

Previous completed PRs in this wave:
- #145 — preserve canonical fields on transitional Home saves
- #144 — harden FollowUp quick-add task selection and failure tests

## Active work
No feature PR is intentionally marked as the sole active continuation point by this snapshot. Before starting work, re-read live GitHub because new PRs or commits may exist after this file was written.

## Next actions
1. Re-read `docs/ARVIN_PROJECT_OPERATING_PACKAGE.md` v49.0 and verify live `main`, open PRs, and exact-head workflows.
2. Select the nearest real incomplete Definition-of-Done item, preferring independent lanes that can progress in parallel without overlapping foundations.
3. Recommended next lanes after Calendar navigation stabilization:
   - complete remaining Unified Item migration in Home;
   - connect the existing SearchService to UI without creating another search engine;
   - complete Notebook Note/Edit/Checklist contract;
   - implement Reminder/Notification on the shared foundation;
   - audit Backup/Restore end-to-end.
4. Keep PRs small, independently testable, and merge only after Analyze → Test → APK → Evidence → Review on the exact SHA.

## Non-negotiable architecture rules
- Flutter, Persian, RTL.
- `arvin.tasks` remains the main Home data path unless an approved migration explicitly changes it.
- Task, Note, Reminder and FollowUp converge on the shared Unified Item/Task foundation.
- Do not create parallel Model, Repository, Storage, Sync Engine, Router, AppShell, or UI foundation when an existing one can be extended.
- Existing Search, Calendar, Backup and Notebook capabilities must be audited before rebuilding.
- CI evidence is valid only for the exact SHA it tested.
- No force updates or destructive history rewrites for normal continuation.
- Preserve the project identity and «بسم الله الرحمن الرحیم».

## Continuation protocol
The command `ادامه` means: re-check GitHub first, read this file plus the v49 operating package, then continue the nearest real task from repository reality rather than from chat memory.

## Speed rule
Development should stay parallel, coordinated and fast, targeting useful verified output in hours rather than days. Speed must come from independent lanes, small PRs, reuse of existing foundations and avoiding rework—not from skipping tests, APK builds, review or exact-SHA evidence.

## Progress baseline
The last explicitly established v49 progress baseline was 33%. Recalculate only after real merged work is evaluated against the full Definition of Done; do not increase progress just because commits or PRs exist.

## Live checkpoint — 2026-12-02 (Arvin continuation)

- Repository: `mobinpda-lab/Arvin-clean`
- Canonical branch: `recovery-02/main-based-integration`
- PR: #3495 — OPEN / DRAFT / UNMERGED; Main remains read-only at `45e4202b03a434459e4c021a04efa7e8396359db`.
- Audited branch HEAD: `288cb4ca8d095c026c7dfcc286f0b125acfacf37` (docs-only registry commit; branch tip and PR head matched during audit).
- Exact-SHA evidence at this HEAD (2026-12-02):
  - Build run `46885720786`: Analyze, Debug APK and Release APK PASS; six test shards and trace JSONL evidence were still IN_PROGRESS at last poll; zero-dollar Android diagnostic IN_PROGRESS. Build NOT COMPLETE.
  - Device Smoke run `46885720789`: Home, Quick Capture, SQL Persistence, SQL Migration, Backup/Restore and People PASS; Calendar and Reminder Window IN_PROGRESS. Device Smoke NOT COMPLETE.
  - Follow-up File Persistence run `46885720806`: SUCCESS.
  - COMMAND 20-E run `46885720648`: storage-persistence PASS, but complete-evidence aggregation FAILED with `EVIDENCE_COLLECTION_STATUS=INCOMPLETE` and `COMMAND_20E_OVERALL=NO-GO`. Do not report the aggregate as PASS.
  - Owner-locked REV10 contract and Android Calendar Provider jobs PASS. These do not replace the pending gates above.
- Most important product/data blockers:
  1. Ordered, auditable historical SQLite migration v7→v20 with file-backed fixtures, complete legacy parity, rollback/retry and exact-SHA acceptance is NOT ACCEPTED.
  2. Canonical entity/relationship persistence parity is incomplete; Project↔Category Store/API/UI is missing; Center relationships are not fully surfaced or backed up; Task Editor currently has a documented Center-ID preservation risk.
  3. Independent portable Backup/Restore does not yet include the full Center catalog, Center↔Project and Project↔Category edges, and Migration Exceptions with corruption/interruption/destination-preservation acceptance.
  4. COMMAND 20-E evidence aggregation is NO-GO on this SHA; Calendar and Reminder Window Device Smoke are pending.
- Entity status from the current entity/relationship matrices: Task is the canonical core; Tags, People, Follow-up and Notebook are IMPLEMENTED at the recorded layer (not equivalent to whole-product acceptance); Center, Project, Category, Reminder, Calendar links, Reports and Migration Exceptions are PARTIAL; Templates / Template Tasks / Template Applications are NOT IMPLEMENTED. Center↔Project has storage and management UI but not full product/backup integration. Project↔Category has schema only, without accepted Store/API/UI/backup round-trip.
- Two-phone synchronization: NOT IMPLEMENTED / NOT ACCEPTED as an end-to-end product capability. Existing code provides Task-only deterministic revision/merge planning and a provider-neutral remote snapshot + compare-and-swap transport interface/reference in-memory transport. It explicitly has no production network/provider, complete sync orchestrator, device pairing/trust, durable cross-entity change journal/retry queue, conflict-resolution UI, or verified two-physical-phone E2E. Cloud Backup/Dropbox is not live Sync.
- The archived Local P2P specification recorded an owner suspension on 2026-11-10. The owner's explicit 2026-12-02 instruction to continue all work and investigate completion authorizes reopening the Sync audit/planning lane; it does not retroactively make the archived design active implementation or constitute acceptance. Resume by reconciling current REV10/local-first governance and the existing Task-only foundation; do not create a second model/store or claim Sync until bidirectional device tests pass.
- Next execution order: finish exact-SHA Build/Device Smoke and diagnose COMMAND 20-E evidence incompleteness; then repair and prove historical migration + entity relationship parity; extend complete Backup/Restore; in parallel, produce an approved current Sync protocol and implementation plan based on the existing foundation, followed by two-device E2E.
- Release remains NO-GO. No merge, release, deployment or production-user-database operation was performed in this checkpoint.

## Live continuation refresh — 2026-12-02 (exact SHA d822ff0)

This section supersedes the older run IDs and the older branch-head value above. It is an evidence refresh, not a claim that the product is complete.

- Branch `recovery-02/main-based-integration` HEAD and PR #3495 head: `d822ff01c67d7a0dfd0525424e4905839b013502`.
- Main remains `45e4202b03a434459e4c021a04efa7e8396359db`; PR #3495 remains OPEN / DRAFT / UNMERGED.
- Exact-SHA checks on d822ff0 at last poll: 23 checks; Governance and Analyze SUCCESS; Follow-up file-backed persistence SUCCESS; remaining Build shards/APKs, trace JSONL, Device Smoke scenarios, storage-persistence and Calendar Provider still running or queued. No overall Build or Device Smoke PASS.
- Run 46889597902 (Build): Analyze PASS; six test shards, Debug/Release APK builds and JSONL trace validation IN_PROGRESS. No failed job observed at last poll.
- Run 46889597818 (Device Smoke): scenario preparation PASS; Home and Quick Capture emulator smoke IN_PROGRESS; SQL Migration, Backup/Restore, Reminder Window, People, SQL Persistence and Calendar queued. No Device Smoke PASS.
- Run 46889597508 (COMMAND 20-E): Flutter Analyze, evidence parser unit tests and ProjectStore file-backed test PASS; real SharedPreferences write/stop/fresh-process-read still IN_PROGRESS. Aggregate acceptance not yet known.
- Run 46889597928 (Calendar Provider): exact-SHA checkout and setup PASS; real Provider instrumentation/acceptance still IN_PROGRESS.
- Run 46889597912 (Follow-up File Persistence): SUCCESS.
- Important distinction: a successful orchestrator/factory run on Main SHA does not validate PR candidate d822ff0 and does not constitute product release.
- The previous exact-SHA source matrices remain the current entity/relationship audit baseline (source audit SHA ac52f706a6b785a2b194a46bc97866d48c54b5e5); no new entity implementation was changed in this refresh. Entity and relation statuses remain as enumerated above; in particular Project↔Category is schema-only without accepted Store/API/UI/backup, Center↔Project is not portable-backup complete, and Task Editor has a Center-ID preservation risk.
- Two-phone Sync remains NOT IMPLEMENTED / NOT ACCEPTED end-to-end. Existing Task-only revision/merge planning and provider-neutral CAS transport boundary are not a production multi-device sync service. No two-physical-phone bidirectional E2E evidence exists.
- Current immediate execution is to let the exact-SHA CI lanes finish, inspect failing/incomplete job logs/artifacts, and only then patch the demonstrated root cause on a feature branch. Do not retry green jobs or mutate Main. Do not merge/release until all exact-SHA product/data gates pass.



## Live entity and acceptance refresh — 2026-12-02 (latest observed CI)

- Source entity audit remains anchored to `ac52f706a6b785a2b194a46bc97866d48c54b5e5`; no entity implementation commit is evidenced by the latest docs-only checkpoint. This refresh changes acceptance confidence, not source implementation claims.
- Latest observed candidate workflow jobs (run set associated with parent candidate d822ff0; docs checkpoint c6da411 is docs-only and has no new product validation claimed): Build `46889597902`: Analyze SUCCESS, but 9 jobs CANCELLED (including Debug APK, five test shards and trace validation); therefore Build is NOT PASS. Device Smoke `46889597818`: preparation SUCCESS, 7 scenario jobs CANCELLED; therefore Device Smoke is NOT PASS and no cancelled scenario may be represented as product failure or pass. COMMAND 20-E `46889597508`: one job SUCCESS and `complete-evidence` FAILURE; aggregation/enforcement steps failed, therefore NO-GO. Calendar Provider `46889597928`: only setup/checkout job observed SUCCESS; no provider instrumentation acceptance is evidenced. Follow-up File Persistence `46889597912`: SUCCESS.
- Entity implementation/acceptance classification remains: Task = canonical core, but whole-entity data/relationship and migration acceptance incomplete; Follow-up, Tags, People and Notebook = implemented at recorded layers, not whole-product complete; Center, Project, Category, Reminder, Calendar links, Reports and Migration Exceptions = partial / not accepted; Templates, Template Tasks and Template Applications = not implemented.
- Relationship gates: Center↔Project has storage and management UI but is not portable-backup complete; Project↔Category is schema-only without accepted Store/API/UI/backup round-trip; Task Editor Center-ID preservation remains a risk; legacy Project membership and canonical Task Project assignment require lossless reconciliation. No relation is accepted COMPLETE.
- Migration v7→v20 remains NOT ACCEPTED pending sequential historical fixtures, parity, rollback/retry and exact-candidate evidence. Portable Backup/Restore remains NOT ACCEPTED pending Center catalog and relationship edges, Migration Exceptions, corruption/interruption and destination-preservation acceptance.
- Two-phone Sync remains NOT IMPLEMENTED / NOT ACCEPTED end-to-end. Existing Task-only revision/merge and provider-neutral CAS boundary are not production Sync; no pairing/trust, durable cross-entity journal/retry, conflict UI or two-physical-phone bidirectional E2E proof.
- Release remains NO-GO. PR #3495 remains OPEN / DRAFT / UNMERGED; Main remains read-only at `45e4202b03a434459e4c021a04efa7e8396359db`. No merge/release/deployment or production database operation.
- Next acceptance sequence: recover a non-cancelled exact-candidate Build/Device Smoke run; diagnose COMMAND 20-E evidence collector failure from its logs/artifacts; then close relationship/migration/backup gaps. Do not retry green lanes or mark cancelled jobs as failures.


## Permanent UX requirement — UX-MORE-LESS-001 (2026-12-02)

**DO NOT FORGET OR DROP THIS REQUIREMENT:** The Product Owner explicitly requires a consistent «بیشتر ↓ / کمتر ↑» expand/collapse behavior for long text throughout Arvin, including notes, task descriptions and other long explanations. This is a permanent OPEN product requirement, not a one-off request and not optional polish.

- Canonical requirement: docs/project-continuity/REV10-MASTER-REQUIREMENT-LEDGER.md → UX-MORE-LESS-001.
- Anti-forgetting execution rule: docs/project-continuity/MASTER_EXECUTION_REGISTRY.md → “Permanent continuation lock — UX-MORE-LESS-001”.
- Reusable widget: lib/widgets/expandable_text.dart → ArvinExpandableText.
- Initial integrations: Notebook preview, Task Detail description, Calendar item description.
- Known pending surfaces: FollowUp Office note/result; Task Detail follow-up history/timeline; Report Center follow-up summaries; Calendar Daily Content; plus every other applicable truncation/ellipsis/long-content surface found by a full source audit.
- Current implementation status: PARTIAL. Focused test source exists; exact-SHA passing evidence is NOT YET VERIFIED. Acceptance: NOT ACCEPTED.
- Completion criteria: full surface inventory; reuse the one shared widget; short text has no control; long text expands and collapses; preserve original text/newlines; Persian RTL; independent state per card; narrow-screen and 200% text scaling; no overflow; focused widget/surface tests and device interaction; exact-SHA evidence recorded in the ledger.
- Never close this requirement because the shared widget exists or one screen works. Never create a duplicate widget/requirement. Keep it on every continuation checkpoint until the ledger records evidence-backed acceptance.
- Protected active CI runs may delay the next source commit; they do not cancel or erase this requirement.

The latest permanent requirement registration is recorded on the canonical branch recovery-02/main-based-integration in commits 627704241654e2d97ae7ce5b79a2d2a472561874 and ed81d8436efc4c40a00b84b68da30bea5e5b9e9d. This is a documentation/continuity safeguard, not proof that all UI integrations are finished.


## Live continuation checkpoint — 2026-12-15 — DEC-019 card refinement / detail reminder regression

- Canonical branch: `recovery-02/main-based-integration`; parent source SHA inspected: `266236d4ee128dd2b9202bfa6d6266966dc96e24`; PR #3495 remains OPEN / DRAFT / UNMERGED; Main unchanged.
- Product decisions: compact Home cards; remove divider and excess gap between due-date and latest-follow-up rows; retain DEC-019 five-row order; approved soft palette `#FCE8E6` / `#E8EAFB` / `#FFF1D6` / `#ECEEF3`; all previous approved Arvin UI/UX rules remain active and cannot be superseded without owner approval.
- Eisenhower logic remains unresolved: palette approval does not map linear TaskPriority to independent importance/urgency. Do not infer or alter TaskPriority semantics or storage without explicit product decision.
- Parent-SHA evidence: Device Smoke PASS (49410176872, 49410165798); Follow-up File Persistence PASS (49410176803); Governance PASS (49410176825); all-test-files diagnostic PASS (49410165774). Build 49410165791 FAILURE (DEC-019 Task Details reminder section missing; trace JSONL job failed); Build 49410176832 IN_PROGRESS at last inspection with same reminder regression in test shard 5 and trace JSONL job failed; another shard remained in progress. Calendar Provider 49410176799 failed on Maven Central HTTP 429. COMMAND 20-E 49410176957 / 49410165829 and Zero Dollar Smoke 49410166058 were CANCELLED by workflow/provider state, not manually by this agent; no overall PASS.
- Root cause under investigation: Home-to-Details route passed the in-memory Home Task directly. TaskStore reload test proves canonical TaskReminder is persisted, but Task Details reminder widget was absent. Candidate patch reloads canonical Task immediately before navigation; regression assertion remains unchanged. Treat as unverified until exact-SHA tests pass.
- Candidate UI refinement removes the due-date-to-latest-follow-up gap and reduces card vertical padding/other row gaps; no divider introduced.
- Next: inspect new SHA and CI; validate the detail reminder regression, all test shards, trace parser, Calendar retry, Device Smoke and complete COMMAND 20-E. Preserve all in-progress workflows; do not manually cancel. Do not merge/release until every acceptance gate and physical-device visual check passes.
- Release remains NO-GO. No merge, signing, distribution or production-data operation.


## Live continuation checkpoint — 2026-12-15 — exact candidate 9635f45

### Repository state
- Repository: mobinpda-lab/Arvin-clean
- Canonical branch: recovery-02/main-based-integration
- Code SHA before this checkpoint documentation commit: 9635f451bf45bef4a22b0058f818a51e31baf839
- Main SHA: 45e4202b03a434459e4c021a04efa7e8396359db
- Only official PR: #3495 — OPEN / DRAFT / UNMERGED.
- Main is unchanged. No merge, release, signing, distribution or production-data operation.

### Product decisions still in force
- DEC-019 five-row Home card order remains authoritative; compact vertical spacing and no divider between due date and latest follow-up remain the current candidate.
- All previously approved Arvin UI/UX rules remain in force.
- Approved soft Eisenhower palette does not define the missing data mapping. Do not infer importance/urgency from linear TaskPriority or due date.
- The candidate _openTaskDetail canonical Task reload from e422cef is not yet validated.

### Latest test-harness refinements
- Home DEC-019 test now uses a direct HomePage fixture, opens details through the whole card's InkWell surface, waits for the detail summary, and scopes scrolling to the Task Details list.
- Calendar launcher test resets SharedPreferences, verifies the period control is laid out/on-screen/not offstage, taps the actual IconButton, and checks the next-week recurrence card.
- These are test changes only; they do not prove product acceptance.

### Current exact-SHA runs on 9635f45
- Governance PR 49473581373: SUCCESS; Governance Push 49473574353: QUEUED.
- Build Push 49473574392 / PR 49473581359: QUEUED.
- Follow-up Persistence Push 49473574397 / PR 49473581375: QUEUED.
- COMMAND 20-E Push 49473574305 / PR 49473581365: QUEUED.
- Device Smoke Push 49473574427 / PR 49473581334: QUEUED.
- Calendar Provider PR 49473581450: QUEUED.
- Zero Dollar Push 49473574344: PENDING.
- All-test-files diagnostic 49473574332: PENDING.

### Evidence from previous SHAs — diagnostic only
- On 524ac79, Build Analyze, Debug/Release APK, Async Runner and test shards 0–3 passed; test shard 5 failed and shard 4 was still running; Trace failed because the Home test had not opened the detail route. The all-test-files diagnostic passed; Follow-up Persistence, Governance and Calendar Provider passed.
- On 524ac79, the Calendar period control was 48×48 and visible, but the test's hitTestable() finder returned no match. The test now performs a real tap and verifies the resulting week.
- On 82c6d14, the Home test still failed to find the detail summary after waiting; the current test now isolates app startup and taps the complete card.
- On b24c09d, ProjectStore file persistence passed; Calendar Link Process Restart failed during Android SDK/NDK/emulator/adb setup and cleanup was not tested. This is an environment failure until reproduced on a clean runner.
- Earlier provider/workflow runs marked CANCELLED were not manually cancelled by this agent and are not PASS evidence.

### Immediate continuation
1. Preserve active/queued workflows; do not cancel.
2. Wait for the exact current-SHA Build and inspect every shard, Trace, Async and both APKs.
3. Verify the Task Details page actually opens and preserves checklist, tag/category and reminder data.
4. Verify the calendar period tap changes week and recurrence projection.
5. Complete all remaining current-SHA gates, including Device Smoke, COMMAND 20-E cleanup and Calendar Provider.
6. Update this checkpoint again with the resulting exact SHA and actual conclusions. A documentation commit changes HEAD and requires fresh exact-SHA validation.
7. Keep PR #3495 Draft and Release NO-GO until every required gate and physical-device/product acceptance is complete.
