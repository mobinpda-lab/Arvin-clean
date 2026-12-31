# REV10 HOME FILTER ACCEPTANCE — COMMAND 60-R.1
**Observed:** 2026-11-19 / ۲۸ آبان ۱۴۰۵
**Canonical SHA inspected:** `6d806125e91056fedb74b0644d77a273ee4b675f`
**Status:** BLOCKED / NOT ACCEPTED

## Five due-date groups
The canonical Home projection in `lib/main.dart` currently builds five groups:
1. `overdue` — «تاریخ‌گذشته»
2. `today` — «امروز»
3. `tomorrow` — «فردا»
4. `future` — «آینده»
5. `no_date` — «فاقد زمان»

The five grouping buckets exist. Their Persian labels are semantically aligned with the requested «گذشته، امروز، فردا، آینده، بدون زمان» but are not text-identical.

## Filter dimensions
`lib/home/home_filter_ui.dart` currently declares only:
`time, project, category, tags`.
The Home cards and `_homeFilterActive` logic include these four dimensions; Center is absent. This is not a complete REV10 Home filter implementation.

## Required remaining work
- Add a real Center filter to the Home UI and selection state.
- Wire selection through Center model/store/repository to SQL-backed relationships.
- Apply Center selection to the actual Home task projection; do not merely display a chip/card.
- Preserve REV10 OR-within-dimension and AND-across-dimensions semantics.
- Persist and restore the selected filter state where the current product contract requires it.
- Add tests for selecting, combining, clearing, reopening and filtering by Center.
- Validate all five due-date groups together with Center, Project, Category and Tag filters.

## Decision
Five time groups: IMPLEMENTED IN SOURCE, not separately accepted end-to-end.
Center filter: NOT IMPLEMENTED in canonical Home.
Overall REV10 Home filter acceptance: NOT ACCEPTED.


---

## 5. Additional architecture discrepancy — 2026-11-19 / ۲۸ آبان ۱۴۰۵
The live Home route in `lib/main.dart` does render five groups: overdue, today, tomorrow, future and no_date. However, the separate `HomeGroupingService._timeGroups` implementation returns only four groups and merges tomorrow into future. The service is not referenced by `main.dart`; retain one canonical grouping implementation and align/remove the stale duplicate only with regression coverage.
The Home filter UI still has exactly four dimensions: Time, Project, Category and Tags. Center is not wired into Home state, active chips or SQL-backed task projection. Five groups therefore do not equal completion of the Center filter requirement.


---

## LIVE SOURCE CORRECTION — 2026-12-03 — supersedes the old source-status conclusion

The 2026-11-19 audit above is a historical snapshot of SHA `6d806125e91056fedb74b0644d77a273ee4b675f`. Its statement that Center is absent must not be used as current status.

On candidate `cd90754f81bece22ed9e95a70368fe5f63e09ee7`, live source inspection confirms:
- `lib/home/home_filter_ui.dart` declares Time, Center, Project, Category and Tags.
- `lib/main.dart` renders all five in RTL order; Center has selection state, searchable picker, active chip, “بدون مرکز”, apply/clear behavior and a predicate on the real visible Task list.
- `test/home/home_filter_contract_test.dart` covers five due-date groups; multi-Center OR + multi-Tag OR + cross-dimension AND; clear; no-Center; and Persian Center search.
- `HomeGroupingService._timeGroups` returns overdue, today, tomorrow, future and no_date (five groups), not four.

**Current classification:** Home five-filter implementation PRESENT IN SOURCE; targeted widget-test coverage PRESENT; exact-SHA test execution and device/visual acceptance NOT YET VERIFIED. This correction does not claim Home acceptance PASS.
