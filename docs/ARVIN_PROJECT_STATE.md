# Arvin — Canonical Project State
## State Rule
GitHub Repository State is the source of truth for executable status. `docs/ARVIN_PROJECT_OPERATING_PACKAGE.md` v49.0 is the single active governance and software-production reference.
## Repository
- Repository: `mobinpda-lab/Arvin-clean`
- Platform: Flutter / Dart
- Default branch: `main`
- Active documentation work: PR #135 on `docs/arvin-operating-package-v48-2-final-operational`
## Documentation Consolidation
- v48.0 governance is preserved as lineage.
- v48.1 execution optimization is preserved as lineage.
- Approved v48.2 integrated/editorial revision is preserved as the approved source record.
- v49.0 now unifies active governance, execution, architecture, Sync, UI, quality, recovery, documentation, continuity and communication rules in `docs/ARVIN_PROJECT_OPERATING_PACKAGE.md`.
- Historical documents are evidence, not competing active authorities.
## Mandatory Start Audit
Before meaningful work: verify access, `main`, working ref, recent commits, open PRs, exact CI results, relevant documentation, existing implementation, dependencies, conflicts and risks.
## Execution Model
Independent work is parallel by default. Dependent work is sequential only when technically necessary. Shared foundation work requires explicit coordination. A blocked lane must not unnecessarily block unrelated work.
## Architecture Invariants
- Clean Architecture + Feature-Based Architecture.
- Domain remains independent of infrastructure.
- Unified Item/Task remains the shared product foundation unless an approved architectural decision changes it.
- Existing storage/data must remain backward compatible unless an approved tested migration changes the contract.
- Sync Engine is Foundation Core and no feature may create an independent Sync source of truth.
## UI Invariants
Approved Arvin UI is protected. Persian RTL-first behavior, canonical hierarchy, Reminder behavior and Lock Screen/widget expectations may not be changed without explicit approval and validation.
## Validation
Exact-commit GitHub Actions evidence is authoritative. Local checks are fast feedback. A delivery is complete only when implementation, applicable tests/builds, evidence, documentation and safe integration are complete.
## Communication
Reports and answers are compact, simple and understandable without programming knowledge. They are copyable, contain no unnecessary blank lines, distinguish verified facts from plans/blockers, and end with a separate copyable `ادامه` marker.
## High-Risk Review
DeepSeek may be used as an independent second reviewer for major architecture, migration, storage, CI or other high-risk decisions. It does not replace GitHub evidence or owner approval.
## Historical State
Older status files and dated reports remain historical records. They must not be interpreted as current status when they conflict with verified GitHub reality.

## Canonical Project / Category / Tag Architecture
- Domain decision: `docs/ADR/ADR-2026-10-10-PCTADP-project-category-tag.md` (accepted 2026-10-10; conformance audit remains open in Issue #2580).
- Canonical concepts: Project, Category, Tag; Task remains the core actionable entity.
- Category and Group are synonyms, not separate entities. Standard Persian UI term: «دسته».
- Do not introduce parallel models/stores or a separate Group concept. Review the ADR before changes to Task, filters, search, reports, calendar, repeat or backup/restore.
- The semantic Project → Category → Task diagram does not prove a database Category-to-Project foreign key; that relationship remains an explicit audit question until evidenced and decided.


## EGM targeted blocker checkpoint — 2026-12-05
- Mission: `ARVIN-EGM-ULTIMATE-DELIVERY-001`; primary PR #3495 remains OPEN / DRAFT / UNMERGED, targeting `main`. Main was not modified.
- Baseline inspected: `20d5758ce5e0c9cbc6abc76ab489103eecfd54b8`. Exact-SHA Build run 47552753421 failed: Analyze reported exactly three undefined `storage()` references at lines 574–576 of `test/independent_sqlite_backup_restore_test.dart`; all six quality test shards failed; trace JSONL evidence failed. Debug/Release APK jobs and async-runner regression succeeded. These are baseline-only results.
- Commit `5b3dcb4b62eacb925628de49eb42ccd8a8c144ad`: corrected the plain `test()` cleanup to close Database A and B directly and delete the temporary directory after both closes. No WidgetTester/FakeAsync wrapper is used in that ordinary test; Backup/Restore and rollback assertions are unchanged.
- Commit `e2398988a2a6f2026e4719f4bd26557207fc7dc9`: when console JSONL is explicitly enabled, emit the JSONL marker through `debugPrintSynchronously` if no custom console sink is injected. This addresses the observed CI extractor failure where Flutter test logs contained no `[ARVIN_TRACE_JSONL]` records despite trace tests passing and structural validation running. Normal developer.log behavior remains unchanged when console JSONL is disabled.
- Build run 47559666943 for the intermediate commit was cancelled after the subsequent trace commit superseded it; its cancelled jobs are not test results for the current source.
- Local environment has no Flutter or Dart executable. Validation must therefore come from a new exact-SHA GitHub Actions run. No Analyze, standalone backup test, shard, Trace Extraction, or Aggregate PASS is claimed yet.
- Baseline failure triage remains open: Home filter/navigation fixture-vs-product behavior; Follow-up duplicate text finder; Notebook project-membership expectation; Quick Capture date-picker interaction; Reminder/Calendar storage-runner and UI assertions; Report Center navigation/finders; Category Management pump/initialization; Backup/Restore independent SQLite test compilation. Shard 4 also reached its existing 15-minute Test step timeout; the focused async-runner regression itself passed on the baseline, so FakeAsync/Zone/TaskStorageLock remain separate investigation tracks. Do not raise any timeout.
- Trace baseline: trace unit tests passed, JSONL structural validation reported `TRACE_JSONL_VALID=PASS`, but extraction failed because per-suite logs (center/home/backup/encrypted_backup) had zero extractable JSONL lines; Home suite also failed and aggregate exit code was 1. Keep Trace Test, Structural Validation, Extraction, and Aggregate as separate statuses.
- Issue #2254 remains open for targeted Backup/Restore checklist completion; already-passing occurrence independence and history preservation must not be reimplemented.
- Acceptance remains NOT ACCEPTED. Merge BLOCKED. Release NO-GO.
