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


## Checkpoint 2 — inspect exact COMMAND 20-E / Build evidence — 2026-12-07

### Re-read live refs after checkpoint commits
- Main: 45e4202b03a434459e4c021a04efa7e8396359db (unchanged).
- Canonical branch / PR #3495 head before this addendum: a6d1b36eca10172e7205049983e8d3580828f994.
- Fresh compare: 1,437 commits ahead / 0 behind; merge base remains Main. PR #3495: OPEN / DRAFT / UNMERGED; 1,437 commits; 461 changed files; GitHub mergeable=true. This is still not product acceptance.

### COMMAND 20-E artifact inspected, not just its summary
- Run: 47890054345; final evidence artifact: 16092897210; phase artifact: 16092576872.
- storage-persistence job 146877551325: SUCCESS. Flutter Analyze, parser unit tests, ProjectStore file-backed persistence and SharedPreferences stop/fresh-process read succeeded.
- complete-evidence job 146883833934: FAILURE at final enforcement because regression_summary.json overall was NO-GO.
- The collector's regression_summary.json identifies the reason: Build run 47890054124 was FAILURE; its quality (test-4) job 146881889551 timed out after 15 minutes. Analyze, test-0, test-1, test-2, test-3, test-5, async-runner regression, trace aggregation, Debug APK and unsigned Release APK succeeded. Thus five of six quality shards passed; shard 4 did not.
- Device Smoke run 47890054431: SUCCESS. Governance 47890054108, Follow-up Persistence 47890054291 and Calendar Provider 47890054121: SUCCESS on SHA 62380624... These are older exact-SHA results, not current-head acceptance.
- Build log shows test output continued through test/work_agenda_pdf_renderer_test.dart at 18:34:52 UTC, then no further test completion output before the 15-minute timeout at 18:45:57 UTC. The trace artifact has no test-4 JSONL (status MISSING). The log contains Persian glyph font-fallback warnings and a FormatException trace event in a test explicitly labelled “unreadable canonical storage is explicit and blocks Home writes”; that test itself passed. These are diagnostic observations, not proof that the PDF renderer, font warnings or FormatException caused the hang.
- 187 distinct test-file paths appear in the shard-4 log. The final visible test passed; the Flutter test process did not emit the aggregate “All tests passed” terminal summary before timeout. Root cause of the lingering process is therefore NOT YET IDENTIFIED. Do not change product parsing, PDF code, test assertions, or timeout based only on correlation.
- A rerun of job 146881889551 was attempted but GitHub returned 403 because its containing workflow run 47890054124 is still reported as queued; no rerun occurred. Treat the run as unresolved, not as a successful retry.

### Current workflow queue observation
At the last poll, workflow runs 47901064286 (COMMAND 20-E) and 47901062033 (Device Smoke) were queued for SHA 34f099babfe3ac7625090bed374a1f7541dfbfaf; runs 47900867882, 47900867887 and 47900867935 were queued for SHA 01a05c596f0657f43e342b19649fc8ef66aba867. Neither SHA equals the current PR head a6d1b36...; do not transfer their results to current HEAD. A fresh full Build on the exact current head is not yet evidenced.

### Checkpoint 2 disposition
- Git ancestry diagnosis: VERIFIED — 0 behind.
- COMMAND 20-E root cause: BUILD QUALITY SHARD 4 TIMEOUT; underlying process hang NOT YET ROOT-CAUSED.
- COMMAND 20-E collector: correctly rejected the candidate; no false PASS.
- Main modified: NO. Product source modified: NO. PR merged: NO. Release: NO-GO.
- Next: obtain a fresh full Build on one exact current candidate SHA; isolate the shard-4 hang by reproducing the last-running suite/test and inspecting outstanding timers/async resources; keep all six shards and the 15-minute bound unchanged until measured evidence justifies a narrowly scoped fix. Then rerun COMMAND 20-E on that exact SHA. Continue schema v7→v9, relation parity, independent Backup A→B/rollback, promotion-guard and official-signing gates independently.
