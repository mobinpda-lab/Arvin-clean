#!/usr/bin/env python3
"""Apply the canonical idempotency correction to the pinned historical V19 source.

The V19 source commit remains immutable and is verified by the workflow before
this narrowly scoped compatibility patch is applied. A successful first
migration removes migrated occurrence keys from the Task envelope while
retaining normalized SQL rows. Re-running the installer must therefore skip
tasks whose legacy occurrence keys are already absent, rather than compare
those preserved SQL rows against an empty legacy map.
"""
from pathlib import Path

path = Path("lib/services/occurrence_sql_codec.dart")
source = path.read_text()
anchor = """      final history = <String, Map<String, dynamic>>{};
      if (rawHistory is Map) {"""
replacement = """      // Idempotency: a previous successful pass removes these legacy keys
      // only after normalized Occurrence rows have been written and verified.
      // Their absence on a later install means SQL is already authoritative;
      // preserve those rows instead of comparing them with an empty envelope.
      final hasLegacyOccurrenceState =
          envelope.containsKey('occurrenceHistory') ||
          envelope.containsKey('checklistOccurrences');
      if (!hasLegacyOccurrenceState) continue;

      final history = <String, Map<String, dynamic>>{};
      if (rawHistory is Map) {"""
if source.count(anchor) != 1:
    raise SystemExit("Expected unique V19 occurrence migration anchor; refusing patch.")
if "hasLegacyOccurrenceState" in source:
    raise SystemExit("V19 occurrence idempotency patch is already present.")
path.write_text(source.replace(anchor, replacement))
print("V19_OCCURRENCE_IDEMPOTENCY_PATCH=APPLIED")
