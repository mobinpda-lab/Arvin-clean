# Historical Occurrence forensic checkpoint — 2026-12-09

Trigger scope: `.github/workflows/command-50-r-occurrence-forensic.yml`.

The workflow runs the dedicated occurrence migration forensic matrix against historical v19 source `310c0e20e3447c488c1e1c102c38bea5040708ca`, with separate base, explicit-NULL and unknown-field fixture copies derived from the immutable Main v7 fixture.

This historical harness is intentionally excluded from the general six-shard Build. The workflow run triggered by the containing commit is the evidence; no PASS is pre-claimed.
