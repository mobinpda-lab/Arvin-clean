# Historical runtime checkpoint — 2026-12-09

Trigger scope: `.github/workflows/arvin-historical-migration.yml`.

The canonical source inspected before this checkpoint is `b356f518d69a5ef0b9b308054cd6e20b3f27ac8b`. This workflow checks out the immutable historical sources:
- v19: `310c0e20e3447c488c1e1c102c38bea5040708ca`
- v20: `812082964c649be7660c41213209ec34aea7167b`

It opens the immutable Main v7 fixture read-only and verifies the historical source/schema runtime. It does not execute the v7→v20 migration. The current canonical installer is schema v9 and has its own sequential v7→v8→v9 path. Do not conflate the historical source versions with the current schema version.

The workflow run triggered by the containing commit is the evidence for this checkpoint; no result is pre-claimed.
