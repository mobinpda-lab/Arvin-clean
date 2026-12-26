# BACKUP / RESTORE ACCEPTANCE — INITIAL
**Status:** BLOCKED / NOT ACCEPTED.

- COMMAND 20-E phase `storage-persistence` passed file-backed ProjectStore persistence and real SharedPreferences write/stop/fresh-process read.
- Final evidence collection produced `EVIDENCE_COLLECTION_COMPLETE=NO-GO`.
- Final gate checked `.overall == PASS`; actual JSON value was false and the job correctly failed.
- Full database physical snapshot, independent restore, metadata/relationship parity and rollback acceptance are not proven by this run.
- No production data or live user database was touched.

Next: inspect the uploaded COMMAND 20-E evidence artifact and its regression summary, identify each failed subgate, and run independent backup/restore acceptance on a fresh test database.


---

## Exact-SHA acceptance addendum — 2026-12-19

The initial NO-GO above records the earlier evidence state and remains historically accurate for that run. It is superseded for the following scoped tests on candidate `a94473fb9c58b9d1d3e156c7366b1e282deb8549`:

- `test/independent_sqlite_backup_restore_test.dart` passed in Build PR 50398475493. It uses distinct physical SQLite A/B files, writes a first and a second independent backup file, restores repeatedly, closes/reopens B, compares canonical Task JSON and relation/catalog data, verifies SQLite integrity and foreign keys, and injects a post-write failure to verify rollback.
- Device Smoke scenario `device-smoke (backup-restore)` passed in run 50398475466.
- The same full exact-SHA test matrix passed encryption regressions for wrong-passphrase/no-mutation, cancellation/no-write, authenticated envelope rejection, and Busy release after write failure.
- COMMAND 20-E 50398475494 completed with evidence collection **COMPLETED / OVERALL PASS**.

**Scoped result:** A-12 Backup A→B is PASS on exact SHA a94473fb. A-13 encrypted Backup remains PARTIAL until a successful encrypted backup has an explicit exactly-one-write assertion and the remaining recovery semantics are accepted.

These results do not authorize a production restore, data migration, merge or release. A new HEAD requires fresh exact-SHA validation.
