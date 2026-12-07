# MAIN ↔ CANONICAL BRANCH RECONCILIATION — LIVE CHECKPOINT
Date: 2026-12-07
Repository: mobinpda-lab/Arvin-clean
Canonical PR: #3495
Canonical branch: recovery-02/main-based-integration

## Checkpoint 1 — live Git graph and root-cause correction

### Exact refs observed
- Main: 45e4202b03a434459e4c021a04efa7e8396359db
- Canonical branch HEAD at audit: 01a05c596f0657f43e342b19649fc8ef66aba867
- PR #3495: OPEN / DRAFT / UNMERGED; mergeable=true; 1,434 commits; 460 changed files.
- Live compare main...canonical: status=ahead; ahead_by=1,435; behind_by=0; merge-base equals Main (45e4202b03a434459e4c021a04efa7e8396359db).
- Main is protected and unchanged.

### Corrected diagnosis
The phrase "Main and development have diverged" is inaccurate for the verified Git graph. There is no Main-only commit to merge into the canonical branch: Main is the ancestor of the canonical branch (0 commits behind). The operational problem is a stale Main / promotion backlog: the canonical branch contains a very large candidate that has not passed release acceptance and remains a draft PR. The PR reports mergeable=true, which means GitHub sees no basic merge conflict; it does not mean the product is accepted or safe to promote.

Do not merge Main into the canonical branch, rebase, force-push, rewrite history, or start a second integration branch to "fix" this condition.

### Data/schema compatibility is a separate real risk
- Main G1 schema is v7.
- Canonical branch G1 schema is v9.
- The canonical branch contains a physical Main-v7 fixture and v7→v9 migration tests, including preservation/rollback/retry/reopen assertions.
- Source/test presence is not proof: exact-SHA execution and complete data/relationship parity remain NOT ACCEPTED.
- Required proof includes existing records, IDs, NULL values, unknown fields/metadata, Center↔Project and Project↔Category relations, Task optional links, Task↔Tag, foreign keys, integrity, interrupted migration rollback/retry, and independent Backup A→B restore/rollback.

### Exact-SHA workflow observation
For the audited HEAD 01a05c596f0657f43e342b19649fc8ef66aba867, these PR workflows were queued at observation:
- Calendar Provider Acceptance: 47900867882
- COMMAND 20-E Acceptance: 47900867887
- Follow-up File Persistence: 47900867935
No conclusion is claimed while queued.

The immediately preceding code/documentation candidate 62380624dfc11151c12ed46070d53c54e4295dc9 had:
- Device Smoke: 47890054431 SUCCESS (CI smoke only; not physical-device acceptance).
- Governance: 47890054108 SUCCESS.
- Follow-up Persistence: 47890054291 SUCCESS.
- Calendar Provider: 47890054121 SUCCESS.
- COMMAND 20-E: 47890054345 FAILURE / NO-GO. Evidence collection completed, but regression_summary.json did not satisfy overall=PASS.
- Build: 47890054124 was QUEUED at last observation; a push-triggered Build attempt 47890036167 had startup_failure. Therefore no aggregate Build PASS is established for that candidate.

Results from 6238062... do not transfer to 01a05c....

### Promotion safety finding
The canonical PR is not enrolled in Main's active promotion queue. Do not add the arvin-auto label or enable auto-promotion as a shortcut: the currently observed Main orchestrator checks weaker conditions than the canonical acceptance contract. A guarded promotion path must require exact candidate SHA and all mandatory gates: Build (Analyze, all test shards, Debug/Release packaging, trace), Device Smoke, COMMAND 20-E, Governance, Calendar Provider, Follow-up Persistence, migration/data parity, independent Backup/Restore/rollback, official signing, unified acceptance, and owner authorization.

Owner authorization for autonomous development, PR management, merge and release is recorded as DEC-018. It does not waive technical gates or data safety.

## Execution plan — one canonical route only
1. Keep Main read-only; preserve its exact SHA and protected status.
2. Keep PR #3495 as the sole canonical integration route.
3. Diagnose COMMAND 20-E's failed acceptance row/artifact; do not convert missing evidence to PASS.
4. Obtain a fresh full exact-SHA Build and all mandatory workflows; inspect the first failing assertion/log.
5. Execute the Main-v7 physical fixture migration and v7→v9 tests on the same candidate SHA; prove preservation, parity, rollback/retry/reopen and integrity.
6. Prove independent physical SQLite Backup A→B, repeated restore, encrypted restore, and rollback.
7. Audit the promotion workflows so label-only, Fast-only, stale-SHA or partial evidence cannot promote.
8. Audit unique commits and artifacts in non-canonical PRs/branches; recover unique useful changes before any closure/deletion. No bulk deletion.
9. Only after every required acceptance row passes on one exact SHA, perform a final diff review and merge PR #3495; then verify Main's resulting SHA and post-merge upgrade/smoke checks.
10. Release only after official signing with owner-configured protected secrets and verified certificate fingerprint.

## Checkpoint 1 result
- Git ancestry diagnosis: VERIFIED — 0 behind / 1,435 ahead.
- Merge conflict status: GitHub reports mergeable=true; this is not acceptance.
- Main modified: NO.
- Product source modified in this checkpoint: NO.
- PR merged: NO.
- Release: BLOCKED / NO-GO.
- Current task: wait for queued workflows on 01a05c..., then remediate the first failed gate and update this checkpoint with exact evidence.

## Non-negotiable safeguards
No direct Main write, no force push, no history rewrite, no destructive branch/PR cleanup, no production database operation, no test weakening, no timeout inflation without measured root-cause evidence, no secret values in source/chat, and no claim of completion without exact-SHA acceptance.
