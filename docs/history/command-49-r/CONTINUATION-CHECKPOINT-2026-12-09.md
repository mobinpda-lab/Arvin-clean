# Historical v19 retry / rollback checkpoint — 2026-12-09

Trigger scope: `.github/workflows/command-49-r-v19-safety.yml`.

The workflow runs the dedicated physical-database safety harness against historical v19 source `310c0e20e3447c488c1e1c102c38bea5040708ca`, using an immutable Main v7 fixture and an augmented isolated copy. It exercises second install, readback, controlled failure, rollback, repair/retry and physical backup restore.

The general six-shard Build intentionally excludes this harness because its fixture paths and environment are provided by this dedicated workflow. The workflow run triggered by the containing commit is the evidence; no PASS is pre-claimed.
