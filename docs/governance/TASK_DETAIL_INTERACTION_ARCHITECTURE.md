# ARVIN — Task Detail Interaction Architecture
## Binding Product UI Contract — DEC-026

**Owner authority:** Explicit Product Owner instruction in the conversation dated 2026-12-25.  
**Scope:** Arvin Task Details page; its connected Task Editor interactions only where needed to provide consistent quick presets.  
**Status:** APPROVED / BINDING. Source implementation and verification are tracked separately.

## 1. Three-pattern composition

The Task Details experience MUST combine all three patterns as one coherent architecture:

1. **Single-Column Focus Detail View — page skeleton**
   - One vertically flowing, mobile-first column.
   - No crowded tabs, multi-column desktop-style layouts, or modal maze.
   - Content order is stable, scannable, RTL-first and optimized for phone use, including compact Android screens.
   - The page scrolls as one continuous surface; fixed actions must respect Safe Area and available viewport height.

2. **Actionable Linear List / Action Rows — operational building blocks**
   - Scheduling and configuration details are represented by distinct, aligned rows rather than a collection of unrelated form controls.
   - In RTL, the semantic icon is on the right, the label and current value occupy the center, and a clear interaction affordance appears on the left where appropriate.
   - Each interactive row provides at least 48×48 dp hit area (including its effective tap target), visible focus/pressed states, readable labels and accessible semantics.
   - Rows cover applicable canonical Task fields such as due date/time, recurrence, reminders and files/attachments only where an existing canonical attachment capability exists.
   - Empty or unavailable data must be represented honestly; never fabricate a value or expose a nonfunctional row.

3. **Contextual Quick Presets — interaction behavior**
   - Tapping a supported Action Row opens a compact floating menu anchored to that row, with the most common choices first and a clear route to full/custom configuration.
   - Date, recurrence and reminder menus are contextual to their own row; do not create a global menu that duplicates a field's existing picker or nests two menus.
   - Presets must apply immediately and predictably, with an explicit custom choice that uses the existing canonical Persian/Jalali date-time and recurrence flows.
   - Preserve independent domain semantics: Task due date, TaskReminder, Recurrence/Occurrence and FollowUp event time are not interchangeable.
   - A cancelled or dismissed custom picker leaves the previous value unchanged.
   - Presets must not create duplicate reminders, duplicate events, parallel history, or hidden data mutations.

## 2. Floating visual system

Use the approved product-wide Floating UI standard where suitable: independent rounded surfaces, restrained soft elevation, consistent spacing, calm background, controlled depth and existing Arvin semantic/brand colors. Avoid excessive shadows, nested cards, decorative containers and cardizing every individual row. Rows should read as one clean list inside the single-column composition.

## 3. Preservation requirements

The redesign is presentation and interaction work, not permission to remove product capability or alter persistence semantics. Preserve:
- Task identity, title, description, taxonomy, priority, checklist and recurrence data.
- All TaskReminder records and legacy compatibility fields.
- Canonical FollowUp IDs, order, content, timestamps and edit behavior.
- The Task Timeline = Follow-up History contract (DEC-022); no second timeline/history store.
- Completion/reopen, report/PDF, navigation, Android Safe Area, RTL, Persian/Jalali dates and 24-hour Iran time.
- Existing edit capability unless a separate explicit owner decision changes it.
- SQLite as the sole canonical durable data and backup source; no parallel JSON/database/store.

No attachment model or attachment persistence path was found in the inspected Task model. Therefore an attachments row MUST remain absent/disabled until a canonical, SQLite-backed attachment capability is independently established; do not invent an in-memory or parallel attachment store to satisfy the visual pattern.

## 4. Implementation and acceptance

Implementation must reuse existing Task/TaskReminder/RecurrenceRule/FollowUp models, TaskStore and current date/time/recurrence pickers. Any direct preset write must pass through the existing canonical save and scheduler/calendar reconciliation paths. No duplicate picker, recurrence engine, reminder scheduler or persistence owner is allowed.

Required evidence:
- Widget tests for one-column layout, RTL row ordering, minimum 48×48 dp hit targets, row values/empty states, anchored contextual menus, each preset, custom picker, cancel preservation and no duplicate menu.
- Regression tests proving existing edit, checklist, FollowUp add/edit, timeline ordering, reminder list, recurrence, completion, report and navigation behavior remain intact.
- Exact-SHA Analyze, all quality shards, Debug/Release build, Device Smoke and applicable SQLite/persistence/Calendar/COMMAND 20-E/Governance gates.
- Visual review on a real Android phone at compact and regular sizes, including text scale, overflow, RTL and Safe Area.

**Decision status:** APPROVED / BINDING.  
**Code status at initial audit:** PARTIAL — the current page is already single-column and has floating cards, but does not yet implement the complete Action Row + contextual Quick Preset composition.  
**Verification:** NOT VERIFIED. This document does not claim implementation or acceptance.


## 5. State-Morphing Action Rows — DEC-029

The operational Action Row uses one unified content slot; the field name is semantic/accessibility metadata, not a second visible title beside the value.

- **Empty:** show a verb-first action label (for example «افزودن موعد» or «افزودن یادآور») in the secondary text color.
- **Filled:** replace that exact label in place with the selected value in the Arvin primary/accent color. A secondary caption may show the full Jalali date or the next scheduled occurrence.
- **Trailing/right in RTL:** retain the semantic category icon; its active tint follows the filled state.
- **Leading/left in RTL:** show a 48×48 dp clear action only when a value exists and the row has a safe canonical clear callback. Clearing restores the empty action label.
- **Re-edit:** tapping the row body in either state opens the same anchored contextual menu. Selecting a quick preset updates the canonical value; custom selection reuses the existing editor/picker. Dismissing custom selection preserves the previous value.
- **Reminder plurality:** the Task Details reminder row summarizes the next reminder and count. A quick preset edits the next reminder in place, preserving its stable ID, sequence, title, extension data and all other reminder records. The full editor remains the route for managing additional reminders.
- **Safe clear:** clearing reminders removes the selected Task's reminder collection and legacy compatibility date through the canonical Task update path, persists the migration tombstone (legacyTaskReminderMigrationVersion = 1) to prevent resurrection, and never resets the monotonic next sequence. Due-date clear also resets allDay; recurrence clear disables the existing rule while retaining its configuration/history metadata.
- No attachment row is introduced without a canonical attachment model and SQLite ownership.

The clear affordance must not trigger the parent row menu. Every clear and preset operation must preserve unrelated Task fields and pass through the existing TaskStore save, alarm rescheduling and linked-calendar reconciliation path.
