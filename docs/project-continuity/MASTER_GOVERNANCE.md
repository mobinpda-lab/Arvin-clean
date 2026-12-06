> **اعلان حاکمیتی — 2026-12-06:** این سند برای تاریخچه/شواهد حفظ شده است. مرجع فعال اکنون [../governance/README.md](../governance/README.md) است. در هر تعارض، Control Plane جدید اولویت دارد. این فایل فقط سابقه و شواهد است؛ فهرست قبلی مراجع فعال دیگر معتبر نیست.

---

# REV10 — ONE PATH CONSOLIDATION ADDENDUM
**Effective:** 2026-11-17  
**Repository:** `mobinpda-lab/Arvin-clean`  
**Canonical development PR:** #3495  
**Canonical branch:** `recovery-02/main-based-integration`

This addendum supersedes earlier execution checkpoints that named PR #3052 or #3463 as the active development route, and supersedes older restrictions that did not permit cleanup of obsolete development refs.

## Binding rules
- PR #3495 is the only active development path. Do not create parallel feature PRs or revive historical branches as active paths.
- Main is read-only for development. All product changes remain on the canonical PR branch.
- Merge, release, deployment, and production-user-database operations require explicit Product Owner approval.
- No automated merge engine or autonomous PR-generating worker is part of the approved factory.
- Release creation is manual and owner-gated. Historical releases and tags must be preserved; cleanup must not destroy valid evidence.
- PRs and branches may be closed/deleted only after their unique commits, tests, docs, and product decisions have been audited and useful contributions recovered. Preserve Git history; never rewrite shared history.
- Never weaken valid tests, silently discard migration evidence, or report PASS without exact-SHA evidence.
- NIRA remains independent and must not be modified as part of Arvin consolidation.

## Canonical documentation
Only these eight files are active project authority:
1. README.md
2. MASTER_GOVERNANCE.md
3. PRODUCT_DECISIONS.md
4. CURRENT_STATE.md
5. ROADMAP.md
6. OPEN_ISSUES.md
7. IMPLEMENTATION_LOG.md
8. HANDOFF.md

All other documents, ADRs, specifications, ledgers, and audit records are supporting evidence or historical references. If a decision remains active, its current form must be recorded in PRODUCT_DECISIONS.md.

## Factory boundary
The canonical PR branch reduces the workflow set from 23 to 9, removes automated merge and PR-generation paths, limits CI recovery to PR #3495, and keeps release closure manual. Main still contains the old workflows until the Product Owner approves the canonical PR merge; do not claim the cleanup is active on Main before that merge.

## Current evidence boundary
The pre-documentation checkpoint was branch SHA `e0cf66d68776e913ab7e9c5236e2b184a5fbb70c`, with 72 commits ahead of Main and 0 behind. Documentation updates advance HEAD; always re-fetch the live PR head and exact workflow runs before reporting status.

---

## COMMAND 07-A.2.81 — execution evidence and safety checkpoint — 2026-11-14

This section supplements REV10 and does not change product decisions or execution authority.

- The production const-constructor compile defect is verified corrected by successful APK build jobs on SHA `b3d6fc4283632d5f7dd5f4954ab7c32cd90850a5`; full Build and SQLite acceptance were not green.
- Historical data parity, independent physical restore, seven-point recovery and M2M must be assessed independently. On b3d6, D05's seven failure/retry cases passed; M2M acceptance passed; D04's physical restore test passed; two historical parity assertions and one FK fixture assertion failed.
- Corrections were committed on the authorized PR #3463 branch; all require fresh exact-SHA verification after this documentation update.
- The exact PR base SHA `310c0e20...` had 41 Build failure labels, all repeated on b3d6. They remain regression blockers; baseline comparison is attribution evidence, not acceptance.
- PR #3448's branch diverges from PR #3463's base. Preserve both histories and reconcile unique documentation content by diff. The shared M2M ADR is byte-identical.
- Main remains read-only. No merge, release, deployment, destructive database operation, NIRA change, branch/PR deletion or shared-history rewrite is authorized by this checkpoint.


## OWNER-APPROVED ARCHITECTURE SUPERSESSION — 2026-11-14

**Decision ID:** ARVIN-ADR-2026-11-14-CENTER-PROJECT-CATEGORY-M2M
**Status:** APPROVED — explicit Product Owner confirmation on 2026-11-14.
**Authority:** This addendum supersedes every conflicting single-parent Center→Project and Project→Category rule in this document.

### Canonical relationship contract
- Center ↔ Project: many-to-many; each side may have zero or many links.
- Project ↔ Category: many-to-many; each side may have zero or many links.
- Task → Center: optional, zero or one direct assignment.
- Task → Project: optional, zero or one direct assignment.
- Task → Category: optional, zero or one direct assignment.
- Task ↔ Tag: many-to-many.

Task may remain fully standalone. Where a Task directly selects both endpoints of a defined association, that pair must exist in the corresponding canonical SQL join relation. A Center+Category pair without an explicit Project is valid only if at least one associated Project provides a path between them. Do not derive and persist duplicate ancestor assignments.

### SQL and migration requirements
- Use one canonical normalized join relation for Center↔Project and one for Project↔Category.
- Enforce endpoint foreign keys, unique pairs, bidirectional indexes and transaction-safe relationship writes.
- Removing a link must not delete either endpoint or unrelated links.
- Preserve every existing entity ID, Task assignment, history and proven relationship.
- Migrate existing Center→Project ownership as one edge. Never guess Project↔Category links from names, labels or unrelated Task text.
- Preserve unassigned/ambiguous Categories until a safe mapping is proven.
- Backup/restore must preserve both join relations and exact pair parity.
- Schema, migration, UI, query and test implementation remain unverified until exact-SHA evidence exists.

**Historical single-parent language is SUPERSEDED, not erased.** Merge, release and deployment remain unauthorized.

---

# ARVIN — MASTER PRODUCT, DESIGN & GOVERNANCE CHARTER
## REV10 — Unified Local-First Product, Data Architecture & Execution Governance

**Document ID:** ARVIN-MASTER-CHARTER-REV10  
**Revision:** REV10  
**Product Owner:** Mobin  
**Primary Repository:** `mobinpda-lab/Arvin-clean`  
**Related Factory Repository:** `mobinpda-lab/NIRA`  
**Architecture:** Local-First / SQL-Only  
**Acceptance Policy:** Single SHA Acceptance  
**Merge:** NOT AUTHORIZED  
**Release:** NOT AUTHORIZED  
**Deployment:** NOT AUTHORIZED  
**Status:** APPROVED PRODUCT DIRECTION; implementation and verification are tracked separately.

> «بسم الله الرحمن الرحیم»

## 0. Purpose, scope and status vocabulary

REV10 is the current owner-authorized master charter. It preserves every valid, non-conflicting REV9 requirement and incorporates the newer explicit decisions recorded below. REV9 is retained verbatim in [MASTER_GOVERNANCE_REV9_ARCHIVE.md](MASTER_GOVERNANCE_REV9_ARCHIVE.md); REV8 remains preserved in its existing archive. Neither archive is an active authority where it conflicts with REV10.

Use these statuses precisely:
- **APPROVED** — explicit Product Owner decision or ratified product contract.
- **PROPOSAL** — candidate idea; not implementation authority until approved.
- **SUPERSEDED** — formerly valid decision replaced by a newer explicit decision; retain historical context.
- **IMPLEMENTED** — present in source code or canonical schema; not proof of correctness.
- **VERIFIED** — proven by a passing test, CI job, artifact, device result or explicit owner acceptance tied to the exact SHA and scope.
- **BLOCKED** — a required dependency, failure or missing approval prevents acceptance.
- **UNRESOLVED** — evidence or an owner decision is insufficient; do not invent an answer.

Decision, implementation and verification are independent axes. A product decision may be APPROVED while its implementation is MISSING and its verification UNVERIFIED.

## 1. Authority and conflict resolution

The authority order is:
1. Latest explicit and approved Product Owner decisions.
2. Latest approved product and architecture decisions.
3. This REV10 Master Charter.
4. Canonical architecture, data, UX and product contracts.
5. Actual source code and SQLite/Drift schema for implementation facts.
6. Tests and CI evidence tied to exact SHAs.
7. Historical reports, older charters and conversation summaries.

When REV9 conflicts with a newer approved decision:
- Apply the newer decision in REV10 and every affected operational document.
- Mark the old decision SUPERSEDED in the decision history.
- Preserve its wording and context in the REV9 archive.
- Update related architecture contracts, tests, implementation contracts and handoff records.
- Never leave contradictory instructions active or silently erase historical evidence.

GitHub is the operational source of truth for repository state, code, branches, commits, PRs, workflows, tests and artifacts. A document does not prove that code is implemented; code does not prove that behavior is verified.

## 2. Product identity and foundational principles

Arvin is one integrated personal and professional commitment, task, reminder and follow-up management system. It is not merely a To-Do List.

Its purpose is to preserve commitments, manage actions and responsibilities, track follow-ups and waiting states, record outcomes, and retain reliable historical records.

Foundational principles:
- One integrated product and one canonical product database.
- One SQL source of truth for durable product data.
- Local-First operation; essential capabilities must work offline.
- Zero intentional data loss and preservation of valid identities, relationships and history.
- No parallel permanent JSON, SharedPreferences or secondary database persistence.
- No false success, completion, acceptance or release reporting.
- Persian RTL-first UX and Jalali calendar behavior where applicable.
- Preserve valid REV9 design requirements unless an explicit newer decision supersedes them.

Multi-device synchronization, cloud transport and remote sync remain suspended unless Mobin explicitly reauthorizes them. NIRA is a separate development factory, not a runtime dependency or product authority for Arvin.

## 3. Canonical relationship graph and cardinality

The owner-approved relationship model is a graph, not a mandatory single-parent tree:

- Center ↔ Project: Many-to-Many; either side may have zero or many links.
- Project ↔ Category: Many-to-Many; either side may have zero or many links.
- Task → Center: optional, zero or one direct assignment.
- Task → Project: optional, zero or one direct assignment.
- Task → Category: optional, zero or one direct assignment.
- Task ↔ Tag: Many-to-Many.
- Person remains an independent reusable entity with persisted Task and Follow-up relationships.

Task may remain entirely standalone. A Task may select any one of Center, Project or Category independently. If it selects both endpoints of a defined association, the corresponding pair must exist in the canonical SQL join table. A Center+Category selection without a direct Project is valid only when an associated Project provides a path between them.

Relationship rules:
- Never infer Project↔Category edges from Task category text, names, labels or unrelated metadata.
- Preserve existing valid Center→Project links as edges from the historical source field.
- Preserve unassigned or ambiguous Categories until a safe Project mapping is proven.
- Removing a relationship deletes only that edge; it must not delete either endpoint or unrelated edges.
- Keep Task direct links nullable and independent; do not convert optional fields into mandatory organizational ownership.
- Derived ancestor context may be displayed, but must not be written as duplicate direct Task relationships.

**SUPERSEDED:** the earlier rule that every Project belongs to exactly one Center and every Category belongs to exactly one Project. Historical language remains in the document for traceability but is not active authority.

## 4. Database integrity and SQL-only architecture

Audit the actual SQLite/Drift schema before changing it. The canonical schema must support:
- Nullable Task relationship columns.
- Canonical Center↔Project and Project↔Category junction tables with endpoint foreign keys, unique pairs, bidirectional indexes and transaction-safe writes.
- Foreign-key integrity and cross-parent consistency.
- Independent Tag relations.
- Real Person and relationship persistence.
- Safe parent reassignment, archival, deletion and restore.
- Historical relationship preservation.
- Incremental migration, rollback, retry and recovery.

Use ordinary foreign keys where sufficient. Where SQLite foreign keys cannot enforce the complete ownership contract, use tested triggers or an equivalent transaction-safe mechanism.

Prove invalid relationship combinations directly against SQLite with foreign keys enabled; UI validation alone is insufficient. Test both positive and negative cases against file-backed databases.

No parallel permanent database or independent JSON persistence may be introduced. Existing compatibility facades and legacy stores must remain until all consumers, migration paths and parity requirements are proven safe to retire.

## 5. Arvin Entity Management Center

**APPROVED PRODUCT REQUIREMENT:** provide one coherent management environment for:
1. Center
2. Project
3. Category
4. Tag
5. Person

This is a unified management experience, not a merged database table or loss of independent entity identity.

For each entity, inspect and implement the applicable operations:
- Create, read, edit.
- Archive and restore.
- Delete only when safe.
- Search and filter.
- View dependencies and references.
- Prevent duplicates where the domain contract requires it.
- Preserve historical references and auditability.

The relationship graph must be understandable across Centers, Projects, Categories and Tasks without assuming a single parent. Tags remain independent and reusable across Tasks. People remain independent and reusable across Task and Follow-up relationships. Entity management must create, inspect and remove individual Center↔Project and Project↔Category links.

Before destructive operations:
- Inspect dependent records.
- Explain consequences.
- Offer safe alternatives, especially archive.
- Preserve history.
- Use transactions.
- Provide recovery where technically supported.

Never silently orphan or destroy dependent data. Entity-specific uniqueness, merge and permanent-delete rules remain UNRESOLVED where no approved contract exists.

## 6. Global filter contract

The official global filter order is:
1. Time
2. Center
3. Project
4. Category
5. Tag

This is the required order across Home, Calendar, Reports, Task lists, Project views, Follow-up Office and other relevant filter surfaces. The fifth filter is Center, not Branch.

Home layout:
- All five filters appear in one horizontal row.
- Right-to-left reading order follows the approved sequence.
- Horizontal scrolling on narrow screens.
- No wrapping into multiple rows and no clipping.
- Clear selected-state feedback.
- Individual clear and Clear All.
- Selection counts where applicable.

Filter logic:
- OR within one filter group.
- AND between different filter groups.
- Relationship-aware filters use the approved graph: a selected Center can constrain associated Projects and Categories; a selected Project can constrain associated Categories. Multiple links must be handled without assuming unique parents.
- Contradictory combinations must not be produced.
- Filter multi-selection does not change Task relationship cardinality.

The older four-dimension Home filter rule is SUPERSEDED by REV10.

## 7. Task Details and editing UX

**APPROVED DESIGN PATTERN:** Single-Column Focus Detail View, using:
- Actionable Linear List.
- Contextual Quick Presets.
- Unified Bottom Sheets.
- Reliable Auto-Save.

Task Details must remain a vertical, single-column experience. Do not apply the five-filter horizontal Home layout to Task Details.

Organizational field order:
1. Center
2. Project
3. Category
4. Tag

Selection behavior:
- Center, Project and Category: single-select, optional, searchable, clearable, auto-save, shared Bottom Sheet and create-new action.
- Tags: multi-select, optional, checkboxes, searchable, create-new action and auto-save.
- Person: real Person entity, real SQLite relationship, searchable selection and creation. Static text is not a persisted relationship.
- Reuse shared selection components where practical.

The independent Edit Mode must not return. Supported Task fields save directly when changed.

Auto-Save protections:
- Prevent concurrent-write overwrite and lost updates.
- Show saving and saved states.
- Give clear error feedback and retry.
- Preserve confirmed changes after navigation and process restart.
- Never silently swallow persistence failures.
- Persist through the canonical SQL-backed services only.

## 8. Cross-Center activity identity and reporting

A common activity must be reusable across Centers without merging their execution records.

Example: the activity “Cleaning Windows” may be instantiated independently for Isfahan, Shiraz and other Centers.

Inspect existing Templates and Task models before introducing a stable shared activity identity. Task titles alone are not a permanent identity. Do not create a parallel Task database.

Each Center's execution must retain independent:
- Task ID and status.
- Due date and reminders.
- Follow-up history.
- Responsible people.
- Completion history.
- Evidence and attachments where supported.

The shared activity identity supports aggregation only; it must not share mutable execution state.

Required report dimensions:
- Activity, Center, Project, Category and Task.
- Completion status and responsible Person.
- Due date, completion date and delay.
- Follow-up history and last activity.

Required outputs:
- Completed, not-started, in-progress and overdue Centers.
- Completion percentage with explicit numerator, denominator and definition.
- Remaining work.
- Last activity.
- Responsible Person.

Reports must be reproducible after closing and reopening SQLite. Do not count a Task twice when it appears in more than one reporting projection. Unresolved status definitions and denominator rules must be documented before presenting percentages.

## 9. Templates Engine and Deep Clone

Audit the actual existing ProjectTemplateStore, TaskTemplateStore, ProjectTemplateService, TaskTemplate, ProjectTemplateTask and related persistence/migration code. Reuse canonical infrastructure; do not assume it is complete.

Templates must support the approved selection scope for:
- Centers, Projects and Categories.
- Tasks and checklists.
- Tags and priority.
- Default People where supported.

Template scope must not duplicate canonical entity ownership.

Deep Clone requirements:
- Generate new IDs for every instantiated record.
- Preserve the intended selected hierarchy.
- Create independent Center/Project/Category/Task instances as required by the selected scope.
- Create fresh unchecked checklist items.
- Preserve intended Tags and default relationships.
- Never copy old execution history or completed states.
- Never reuse historical Follow-up IDs or Reminder execution IDs.
- Preserve independence after editing and reopening SQLite.
- Never share mutable records between the original template and an instance.

Due dates and reminders must follow the approved relative-date contract and historical Option A rule only after those decisions are verified against canonical decision records. Do not infer missing date behavior.

Acceptance must cover multiple Centers, Projects, Categories and Tasks; multiple independent instances; editing isolation; close/reopen; Reminder and recurrence handling; Person relations; and history isolation.

## 10. SQLite migration and recovery acceptance

D01–D05 are independent acceptance gates. Each needs its own exact-SHA evidence.

- **D01 — Schema Compatibility and Migration:** supported old schemas migrate; new canonical schema, constraints, indexes, triggers and relationships match the approved contract.
- **D02 — Missing / NULL / FALSE / TRUE:** preserve all four states distinctly wherever semantically applicable.
- **D03 — Follow-up Metadata and Person Relationships:** preserve identities, order, metadata, Person records and relation links.
- **D04 — Independent Backup and Restore:** back up to one physical SQLite file and restore into a different physical SQLite file; compare data and relationship parity; close/reopen the restored database.
- **D05 — Atomicity, Rollback and Recovery:** inject failures, prove transaction rollback, source preservation, retry and recovery.

Required scenarios include:
- Legacy and new canonical schema.
- Empty values, missing columns and explicit NULL.
- FALSE and TRUE.
- Duplicate records and orphan relationships.
- Invalid JSON and invalid foreign keys.
- Interrupted migration, rollback and retry.
- Multiple close/reopen cycles.

Preserve historical identifiers and valid relationships. Verify indexes, triggers, foreign keys, `PRAGMA foreign_key_check`, `PRAGMA integrity_check`, relationship parity and the restored database itself.

Copying JSON is not proof of SQLite Backup/Restore. A snapshot or serialization test alone does not establish D01–D05 acceptance.

## 11. Product regression recovery

Continue historical regression recovery without assuming older failure counts remain current.

For every relevant failure:
1. Identify the exact test and exact failing assertion.
2. Inspect the production implementation.
3. Reproduce the behavior.
4. Classify the cause.
5. Implement a root-cause correction.
6. Run targeted and related regression tests.
7. Record the resulting exact SHA and evidence.

Allowed classifications:
- Production Defect.
- Test Contract Defect.
- Test Fixture Defect.
- Environment Failure.
- Infrastructure Failure.
- Unresolved.

Never weaken, delete, skip or bypass a valid test merely to obtain a green build. Correct a test contract only when source behavior and an approved product decision prove the original expectation incorrect.

The historical 49-failure Candidate and newer 12-failure report are investigation inputs, not current failure counts. Rebuild the live inventory from current exact-SHA evidence.

## 12. Typography, Persian UX and PDF

**APPROVED FONT DECISION:** Vazirmatn is the sole official and default Arvin font.

System Default may remain an optional user preference if supported by the settings contract; it is not a second official brand font. VazirHarf as an official/default product font is SUPERSEDED. Historical assets and provenance remain historical evidence and must not be treated as active branding.

Verify:
- Five required weights: 300, 400, 500, 600 and 700.
- One centralized Theme typography source.
- Global rendering behavior.
- Offline font availability and APK packaging.
- No unintended VazirHarf default or active registration.
- Persistent user font preference.
- RTL, Persian numerals, mixed Persian/English text and half-spaces.
- Small-screen readability and accessibility.

PDF acceptance requires inspection of the actual generated PDF:
- Vazirmatn embedding.
- Persian connected-letter shaping.
- RTL ordering.
- Mixed Persian/English text and digits.
- Correct tables and no clipping.

A font-loading unit test or successful build is not proof of actual PDF rendering.

All valid non-conflicting REV9 design requirements remain in force, including its approved brand/color and accessibility contracts, unless a later explicit owner decision supersedes them.

## 13. Repository, documentation and workflow consolidation

Audit the actual repositories before consolidation. Inspect:
- Duplicate implementations and taxonomy services.
- Legacy Tag storage.
- Project and Center ownership.
- Person persistence.
- Duplicate workflows and old branches.
- Draft PRs and historical test artifacts.
- Documentation duplication and conflicting authorities.
- Unused code and compatibility layers.

Maintain an ownership matrix with:
- CANONICAL
- ACTIVE COMPATIBILITY
- LEGACY
- DUPLICATE
- UNUSED
- HISTORICAL
- UNRESOLVED

Do not delete anything until consumers, data ownership, migration, tests, historical evidence and safe removal are established.

Do not rewrite Git history. Do not automatically merge or close historical PRs.

### AI Code Worker

Audit `.github/workflows/arvin-agent-worker.yml` for:
- Correct source branch and exact expected-SHA validation.
- Safe output branch and correct PR destination.
- Lease/fence protection.
- No accidental push to main.
- No unintended branch replacement.

Preserve current worker behavior until a safe replacement is validated. NIRA automation is a factory mechanism only; it does not replace Arvin product evidence or product ownership.

## 14. Execution autonomy and protected operations

Authorized ordinary development work includes:
- Repository inspection.
- Production code changes and ordinary refactoring.
- Tests and corrections.
- Approved product features.
- Controlled schema migrations with safety tests.
- Development commits and PR creation/update.
- Targeted tests, CI/build and documentation updates.

Stop only the operation that needs additional approval; continue independent authorized work.

Restricted operations:
- Merge to main.
- Release, publication or deployment.
- Irreversible production data deletion.
- Destructive production migration.
- Git history rewriting.
- Sensitive permission and secret changes.
- Irreversible removal of historical records.

No restricted action is authorized by this charter. Development commits and draft PRs are not product acceptance.

## 15. Development waves

Execute in dependency order while independent lanes proceed in parallel.

- **WAVE 0 — Governance and Live Baseline:** verify Main, execution branch, PRs, CI/jobs, canonical documents and REV9/newer decisions; reconcile REV10.
- **WAVE 1 — Data Architecture:** Center/Project/Category ownership, optional Task links, Tags, People, SQL integrity, migration and recovery tests.
- **WAVE 2 — Entity Management:** unified management for five entity types, CRUD, archive/restore, safe deletion, search/filter and legacy migration.
- **WAVE 3 — Home and Task Details:** five filters, RTL horizontal Home row, single-column Task Details, actionable rows, shared sheets and reliable Auto-Save.
- **WAVE 4 — Templates Engine:** scope selection, Deep Clone, independent instances, checklist reset, Person and Reminder handling.
- **WAVE 5 — Cross-Center Reporting:** stable activity identity, independent execution, accurate aggregate projections and reproducible reports.
- **WAVE 6 — Product Regression and UX:** Home, Quick Capture, Task Editor, Calendar, Checklist, People, Follow-up, Notebook, Reports, navigation, visual tests and accessibility.
- **WAVE 7 — Typography, PDF and Device:** Vazirmatn contract, APK packaging, real PDF rendering, seven Device Smoke scenarios and Debug/Staging build evidence.
- **WAVE 8 — Final Consolidation:** repository/workflow audit, documentation reconciliation, REV10 completion, final acceptance matrix and Single SHA acceptance.

Independent waves must continue without waiting for unrelated blocked work.

## 16. Acceptance, evidence and reporting

Every accepted result must identify:
- Acceptance SHA and actual checkout SHA.
- Workflow Run ID and Job ID.
- Exact test/control name and result.
- Artifact ID and SHA256 digest where relevant.
- Failure details and remaining risk.
- Device/OS/build information for device evidence.

No historical PASS transfers to a new SHA. Missing, queued, cancelled, skipped or unavailable results are never PASS.

Final acceptance matrix:
- REV10 governance conflicts resolved.
- Data hierarchy and ownership valid.
- Every permitted optional Task relationship works.
- Five entity types managed coherently.
- Tags and People use canonical SQL relations.
- Five global filters correct everywhere.
- Task Details follows the approved interaction model.
- Templates Deep Clone independently.
- Cross-Center reporting is accurate and reproducible.
- D01, D02, D03, D04 and D05 independently accepted.
- Relevant regression failures resolved or explicitly blocked.
- Vazirmatn verified.
- Actual Persian PDF rendering verified.
- APK packaging/build evidence verified.
- Seven Device Smoke scenarios accepted.
- Canonical documentation synchronized.
- GitHub branch protection and authorized PR workflow verified.

Reports must be Persian, clear and product-first. Separate facts, implementation, verification, proposals, unresolved decisions and risks. Use GREEN only for proven success, YELLOW for partial/waiting evidence, RED for failure/blocker and GRAY for not executed/unknown.

After each wave report:
1. What was inspected.
2. What was implemented.
3. What was committed and exact SHA.
4. Tests passed and failed.
5. What was not executed.
6. Incomplete product capabilities.
7. Data-integrity risks.
8. Available evidence.
9. Next execution target.

Maintain a current handoff so continuation never depends on conversation memory.

## 17. Explicit unresolved decisions

Do not invent answers for:
- Any Template relative-date edge case not proven by the canonical Option A decision record.
- Exact permanent-delete and merge/duplicate policy for each entity where dependencies/history vary.
- Person-role cardinality and role semantics beyond already-approved real Person relationships.
- Activity identity lifecycle, equivalence and deprecation rules not yet approved.
- Reporting status definitions and denominators where the domain model does not define them.
- Category naming normalization and Persian/Arabic character equivalence.
- Project reassignment rules after Template instantiation.
- Any legacy ambiguous or contradictory relationship whose source evidence is insufficient.

Record each question, its source, affected schema/UX/tests, safe interim behavior and owner decision requirement.

## 18. Revision history and supersession

- **REV8:** preserved historical master; no longer active authority.
- **REV9:** previous unified master; preserved verbatim at `MASTER_GOVERNANCE_REV9_ARCHIVE.md`. It remains the historical starting point and source of non-conflicting inherited requirements.
- **REV10 (2026-11-13; M2M supersession 2026-11-14):** current owner-authorized master. The earlier single-parent Center → Project → Category rule is SUPERSEDED by Center↔Project and Project↔Category Many-to-Many relations, with independently optional Task links and Task↔Tag Many-to-Many. Other REV10 product, UX, D01–D05, regression, typography and continuous-development requirements remain subject to exact-SHA implementation and verification.

**Final directive:** Build the complete product. Preserve every valid decision and historical record. Make the data model consistent. Make every module work together. Prove every important result. Never confuse implementation with acceptance.

**ARVIN — COMPLETE, CONSISTENT, LOCAL-FIRST, ENTERPRISE-READY.**

**Merge: NOT AUTHORIZED. Release: NOT AUTHORIZED. Deployment: NOT AUTHORIZED.**

## COMMAND 07-A.2.82 governance addendum — 2026-11-14

- Current execution authority remains PR #3463 only; its current candidate is 26c8d6e449a2204edd95728e739dd07983263eb6. PR #3384 remains its OPEN / DRAFT / UNMERGED parent dependency at 310c0e20e3447c488c1e1c102c38bea5040708ca.
- Main remains read-only at 45e4202b03a434459e4c021a04efa7e8396359db. Merge, release, deployment, production database migration, destructive cleanup and history rewriting remain unauthorized.
- All acceptance evidence is SHA-bound. Parent SHA 06bf4bc passed D01–D05 but does not establish acceptance of the current SHA.
- Historical test intent must be mapped individually. The four single-parent ownership/mutation semantics are superseded by the explicit M2M decision; valid safety behavior remains tested under edge/link semantics. No valid test may disappear silently.
- Repository integration remains read-only until SQLite acceptance; typography rendering must be verified in APK/PDF rather than inferred from declarations.
- Keep PR #3463 and #3384 open, draft and unmerged. NIRA remains untouched.


## ONE PATH CONSOLIDATION — operational addendum (2026-11-17)

This addendum operationalizes the owner-issued ONE PATH CONSOLIDATION DIRECTIVE under REV10; it does not supersede approved product or architecture decisions.

- Protected `main` remains read-only. Current audited Main SHA: `45e4202b03a434459e4c021a04efa7e8396359db`.
- The sole delivery candidate is PR #3495, based directly on Main, branch `recovery-02/main-based-integration`. It remains OPEN / DRAFT / UNMERGED.
- No merge, release, deployment, production database mutation, destructive cleanup, or history rewrite is authorized.
- PRs and branches must be classified by exact source contribution and dependency closure before closure or deletion. Age, title, branch prefix, or apparent duplication is not sufficient evidence.
- Only the eight documents named in this directory's README are active continuity authorities. Other valid documents remain historical evidence or are explicitly superseded; they must not silently become execution instructions.
- NIRA is an independent related repository. No runtime dependency or project-code import from NIRA is authorized or required for Arvin.
- All test evidence is exact-SHA scoped. A result on a previous SHA is historical evidence only.

## COMMAND 103-R — immutable Product Owner decision (2026-11-21)

**Decision ID:** ARVIN-DEC-OWNER-001  
**Authority:** Mobin — Product Owner  
**Status:** APPROVED / OWNER-LOCKED  
**Canonical baseline:** REV10  
**Canonical brand token:** Primary Blue = `#4169A1`

REV10 remains the canonical product baseline. The Primary Blue name and exact HEX are immutable under this decision. Only a subsequent explicit Product Owner decision with a new Decision ID may supersede it. Keep the historical record; never silently rename it to Persian Teal or substitute another color during theme work, refactoring or design-system consolidation. All consumers resolve the canonical token from `lib/arvin_colors.dart`; separately named contrast variants do not redefine Primary Blue.

Governance, implementation and test verification remain separate. The decision is approved; implementation changes and the new validation are not accepted until the resulting exact SHA passes its checks. Main remains read-only; PR #3495 remains the sole development route. Merge, release and deployment remain unauthorized.

---


## Final owner directive checkpoint — 2026-11-27
- Last reviewed: 1405/09/06 — 2026-11-27 (Asia/Tehran). Reviewed base SHA: 5c8530d53632cffad778baf436d0e35c5eed08dc. Main SHA: 45e4202b03a434459e4c021a04efa7e8396359db.
- Product status: NOT ACCEPTED. Release: NO-GO.
- Current authority: REV10, with approved COMMAND 103-R addendum and the newer explicit Product Owner directive ARVIN-FINAL-UNIFICATION-2026-11-27.
- Only authorized development path: PR #3495 on recovery-02/main-based-integration. Main read-only. PR stays OPEN / DRAFT / UNMERGED.
- Blockers: v7→v9 data safety proof; exact-SHA CI and Device Smoke; independent backup/restore; P0 Reminder four-action behavior; Home five-filter contract; unresolved historical unique commits.
- Owner-locked decisions: Primary Blue #4169A1; Vazirmatn; Home filters Time→Center→Project→Category→Tag; M2M Center↔Project and Project↔Category; Task optional links; Schema v7→v9; Reminder actions Stop/Follow-up/Snooze/Complete.
- Historical sources REV7/7.1/8/9/12 and older execution commands remain preserved as historical/superseded according to the final reconciliation ledgers.
- Next: reconcile source PRs selectively and prove exact-SHA behavior. No branch/PR deletion, force push, history rewrite, merge, release, deployment, production DB migration or contract change without separate authority.


## Product implementation checkpoint — 2026-11-27
- Last reviewed: 1405/09/06 (2026-11-27). Reviewed base SHA: a05c74496f390038afb424e4cf7d53b4427ba648. Main SHA: 45e4202b03a434459e4c021a04efa7e8396359db.
- Product status: NOT ACCEPTED. Release: NO-GO. PR #3495 remains OPEN / DRAFT / UNMERGED.
- Authorized code work on the existing canonical branch added the Home Center filter and widget coverage. No parallel PR was created; no Main change was made.
- Home filter order is now Time, Center, Project, Category, Tag. Center supports multi-select OR and is AND-combined with other active dimensions. Project/Category multi-select remains outstanding.
- No Arvin Build run was returned for the exact head at last poll. Zero Dollar Environment Smoke run 45915055641 is PENDING only; it is not a product test.
- All owner locks remain unchanged: REV10 + COMMAND 103-R; #4169A1; Vazirmatn; schema v7→v9; independent Reminder and four actions; Main read-only.
- Blockers: migration and backup acceptance, remaining Home semantics, Reminder #3646, exact-SHA test/device evidence. Historical source PRs remain preserved. No merge/release/deletion or history rewrite.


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


## LIVE CORRECTION — 2026-12-03 — Home filter authority and exact-SHA checkpoint

This entry supersedes stale source-audit statements in older supporting reports that say the canonical Home has only four filter dimensions or lacks Center. Do not copy those historical conclusions into new status reports.

- Canonical PR #3495 remains the only development route; branch `recovery-02/main-based-integration`; Main `45e4202b03a434459e4c021a04efa7e8396359db` remains read-only.
- At the start of this checkpoint, candidate SHA was `cd90754f81bece22ed9e95a70368fe5f63e09ee7`; PR was OPEN / DRAFT / UNMERGED, 1,195 commits ahead and 440 changed files. Re-fetch after the documentation commits; each commit changes the exact-SHA test boundary.
- Live source audit of `lib/main.dart`: five Home filters are present in RTL order Time → Center → Project → Category → Tags. Center has selection state, active chips, search, an explicit “بدون مرکز” option, apply/clear actions, and filters the actual Task projection through `Task.centerId`. Project, Category and Tags also filter the actual projection. `HomeFilterDimension` includes all five dimensions.
- `test/home/home_filter_contract_test.dart` contains widget coverage for five time groups, Center+Tag OR-within/AND-across behavior, clearing, no-Center selection and Persian Center search. This is source/test presence, not a PASS claim until the exact candidate Build shard completes.
- `HomeGroupingService._timeGroups` now returns five groups (overdue, today, tomorrow, future, no_date); the 2026-11-19 supporting note that it returns four is stale. Do not alter the runtime grouping solely to satisfy that old note.
- On candidate `cd90754...`, Build Analyze job `144360534849` is SUCCESS. Build test-1 job `144360534975` is IN_PROGRESS; test-0, test-2..5 and APK jobs are QUEUED. Device Smoke run `47136655748`, COMMAND 20-E `47136655738`, Calendar Provider `47136655765`, Governance `47136655763`, and Follow-up Persistence `47136655441` have no terminal PASS at this checkpoint.
- Official signing code has been changed to fail closed without the five named protected Actions secrets and to verify the pinned certificate fingerprint. The workflow has not yet been executed with the owner's production signing material; official release remains NOT VERIFIED.
- Issue #2102 and regression PR #1901 remain open. No merge or release; product acceptance NOT ACCEPTED / RELEASE NO-GO.

**Documentation authority:** This live correction is the current implementation/status reconciliation. Historical reports remain immutable evidence of their old SHA and must be read with their recorded observation date.
