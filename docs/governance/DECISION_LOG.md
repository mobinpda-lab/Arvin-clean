# ARVIN — Decision Log
**تنها دفتر رسمی تصمیمات | مالک محصول: مبین | تاریخ تثبیت: 2026-12-06**

وضعیت‌ها: APPROVED=تصمیم صریح مالک؛ SUPERSEDED=تصمیم قدیمی جایگزین‌شده؛ IMPLEMENTED=تغییر در کد وجود دارد؛ VERIFIED=شاهد موفق روی SHA دقیق؛ PROPOSAL=فاقد مجوز اجرا؛ NEEDS OWNER DECISION=نباید حدس زده شود.

| ID | تاریخ/مرجع | تصمیم | وضعیت | مرز اجرا |
|---|---|---|---|---|
| DEC-001 | REV10 | آروین یک محصول مستقل Local-First و Offline-capable است. | APPROVED | داده اصلی محلی است. |
| DEC-002 | 2026-11-10 | Sync چنددستگاهی P2P/LAN/Cloud/Dropbox/Remote متوقف است. | APPROVED | طرح قبلی P2P فاز۱ و Cloud فاز۲ SUPERSEDED است. |
| DEC-003 | REV10 / تصمیم مالک | یک SQLite canonical، SQL-only و یک مالک برای هر Entity/Relation. | APPROVED | Storeهای قدیمی باید مهاجرت/تطبیق شوند؛ DB موازی ممنوع. |
| DEC-004 | 2026-10-10 | Project، Category و Tag جدا هستند؛ Group فقط مترادف Category است. | APPROVED | Group Entity/Store/Table ممنوع. |
| DEC-005 | 2026-11-14 و تأییدهای بعدی REV10 | Center↔Project و Project↔Category چندبه‌چند؛ Task→Center/Project/Category هرکدام اختیاری ۰..۱؛ Task↔Tag چندتایی. | APPROVED | Migration/Repository/UI/Backup هنوز جداگانه باید پذیرفته شوند. |
| DEC-006 | REV10 | Due Date، Reminder، Recurrence/Occurrence و Follow-up History مستقل‌اند. | APPROVED | از Follow-up تاریخی Reminder یا Calendar event مصنوعی نساز. |
| DEC-007 | REV10 | Follow-up تاریخچه Append-only است و Legacy fields تا Migration مصوب حفظ می‌شوند. | APPROVED | حفظ تاریخچه و سازگاری الزامی است. |
| DEC-008 | 2026-11-21 | Home پنج فیلتر Time/Center/Project/Category/Tag دارد؛ OR داخل هر بُعد و AND بین ابعاد. | APPROVED | مدل چهار فیلتر/گروه‌بندی قدیمی SUPERSEDED است. |
| DEC-009 | Issue #2974 / تصمیم جدید مالک | فونت رسمی UI فقط Vazirmatn؛ VazirHarf و System fallback مجاز نیستند. | APPROVED | وزن‌های 300/400/500/600/700 مطابق Architecture. |
| DEC-010 | 2026-11-21 | Primary Blue رسمی #4169A1 است و نباید بی‌اجازه تغییر کند. | APPROVED / OWNER-LOCKED | #4A4CAB در تعارض، SUPERSEDED است. |
| DEC-011 | REV10 UX | آیکون ساعت و تقویم در فرم Task کنار هم؛ استفاده از Universal Arvin Time Picker موجود. | APPROVED | Picker دوم ممنوع. |
| DEC-012 | REV10 | Checklist و Recurrence روی Task/SQLite canonical می‌مانند. | APPROVED | چک‌لیست آماده‌سازی روزانه اولویت بالا است؛ DB دوم ممنوع. |
| DEC-013 | REV10 | People، Follow-up، Reminder، Calendar، Home، Report Center، Note، Template و Backup/Restore اجزای یک محصول‌اند. | APPROVED | سطح UI جدا ممکن است؛ Data Core موازی نه. |
| DEC-014 | REV10 | Backup/Restore باید ID، metadata، NULL، Catalog، Relation، History و Rollback را حفظ کند. | APPROVED | A→B مستقل و رمزگذاری هنوز پذیرفته نشده‌اند. |
| DEC-015 | 2026-12-06 | فقط یک شاخه Canonical Development و یک PR رسمی برای Main. | APPROVED — دستور فعلی مالک | فقط #3495 و recovery-02/main-based-integration مجازند. |
| DEC-016 | REV10 | بدون تأیید صریح مالک: Main merge، Release، Deploy و تغییر DB واقعی ممنوع. | APPROVED | وضعیت فعلی NO-GO است. |
| DEC-017 | REV10 | NIRA از آروین مستقل است و در این مأموریت تغییر نمی‌کند. | APPROVED | محدوده فقط Arvin-clean. |
| DEC-022 | 2026-12-16 / Issue #3877 | خط زمانی هر کار دقیقاً همان سوابق پیگیری همان کار است؛ یک مفهوم و یک منبع. | APPROVED | P1؛ پیاده‌سازی/پذیرش هنوز باید با CI و تست اثبات شود. |

## تصمیمات جایگزین‌شده
- P2P فاز۱/Cloud فاز۲: با DEC-002 جایگزین شد.
- مدل تک‌والدی Center→Project و Project→Category: با DEC-005 جایگزین شد.
- Home چهار فیلتر: با DEC-008 جایگزین شد.
- فونت‌های چندگانه/VazirHarf/System fallback: با DEC-009 جایگزین شد.
- Primary #4A4CAB: با DEC-010 جایگزین شد.
- «Parallel by default»: با DEC-015 جایگزین شد.

## مواردی که نباید حدس زده شوند
- Sync آینده تا دستور جدید مالک متوقف می‌ماند.
- جزئیات نهایی کلید امضای Release و مقصد توزیع باید در فرایند تحت کنترل مالک مشخص شوند؛ هیچ Secret یا مقصدی حدس زده نمی‌شود.
- هر تغییر در Cardinality، فونت، رنگ، Home filters، معماری داده یا مسیر واحد توسعه به Decision ID و تأیید صریح جدید نیاز دارد.

هر تصمیم جدید باید ID، تاریخ، متن دقیق، مرجع اختیار، دامنه، تصمیم جایگزین‌شده، اثر معماری، تست‌ها و Migration/Rollback را ثبت کند. تاریخچه پاک نمی‌شود.


## DEC-018 — Owner authorization for autonomous completion and promotion — 2026-12-07

**Authority:** Mobin, Product Owner — explicit instruction in the current conversation.  
**Status:** APPROVED / OWNER-AUTHORIZED.  
**Supersedes:** Any earlier blanket statement that Merge/Release/Deployment are categorically unauthorized solely for lack of owner permission, including the operational restriction in DEC-016. DEC-016 remains the safety rule for the absence of explicit permission.

The Product Owner authorizes the Arvin execution agent to perform the development, testing, documentation, PR management, merge and release actions reasonably required to complete and deliver Arvin, without requesting a second permission solely for those action categories.

**Conditions that remain mandatory:**
1. No merge or release may be represented as safe until all required exact-SHA gates pass and the canonical acceptance matrix is satisfied.
2. Preserve Main and user data until migration, backup, restore, rollback, relation parity and integrity are proven.
3. Production signing credentials, certificate identity, release destination and any other owner-controlled secrets must come from the authorized owner-controlled GitHub configuration; never invent, expose or replace them.
4. The sole canonical route remains PR #3495 and `recovery-02/main-based-integration`. No parallel PR, force push, history rewrite or destructive branch cleanup.
5. Every promotion/release must be tied to the exact accepted SHA, with test, device, artifact, provenance and rollback evidence.
6. If a required gate fails, continue independent safe development and remediation; do not bypass the failed gate or label the product complete.

**Current application:** This authorization is effective immediately. It does not convert the current NO-GO evidence into PASS. The exact-SHA candidate must still pass acceptance before promotion.


## DEC-019 — Approved Home Task Card information hierarchy — 2026-12-15

**Authority:** Explicit Product Owner approval in the 2026-12-15 continuation.  
**Status:** APPROVED — product decision; implementation and verification are separate.  
**Canonical specification:** [HOME_TASK_CARD_DESIGN.md](HOME_TASK_CARD_DESIGN.md).

The Home Task Card has one fixed information order:
1. Task title.
2. Due date and time immediately below the title; for forgotten/overdue actions use the relevant task/action date and time. Hide the row when no valid time exists.
3. Latest action/follow-up title and text on one line.
4. Latest action/follow-up recorded date and time on its own line.
5. Next action title and text on one line.

The whole card background is colored according to the four Eisenhower-matrix states, with meaningful coordinated colors and readable contrast. Do not display a separate priority label/badge. Do not show Project, Meeting, Tag, Reminder or Checklist on the Home card.

Conditional rows with no valid display data are fully hidden; do not create empty placeholders. Keep the row order stable. This is a presentation-only decision: all omitted information, priority, reminders, checklist, full follow-up/action history, time metadata and other Task details remain intact in Task Details/history. Do not delete data, alter storage/model contracts, or create parallel action/follow-up systems. Preserve Home identity and structure.

Acceptance must cover the six scenarios in the canonical specification, including responsive sizes, incomplete information and proof that hidden card fields remain available in Task Details. Registration does not claim implementation, build, tests or final acceptance.


### DEC-019 — Implementation audit boundary (2026-12-15; not a new product decision)

The existing canonical Follow-up fields support a presentation-only binding: FollowUp.title plus note (falling back to result) for the latest action line; FollowUp.dateTime for its recorded timestamp; and the latest FollowUp.nextFollowUp for the next-action date/time. Independent TaskReminder data is not substituted for nextFollowUp.

The current Task model exposes TaskPriority.none/low/medium/high, which is a linear priority scale, not two independent Eisenhower dimensions. No approved mapping from these values to the four Eisenhower quadrants and card colors exists in the inspected repository. Do not infer it, alter TaskPriority semantics, or add urgency/importance storage without an explicit owner decision. Until then, the background-color portion of DEC-019 remains unimplemented.

The current Task/FollowUp model has no separate free-text next-action description field. The present card value is the scheduled next-action date/time from FollowUp.nextFollowUp; a separate text field would require a new product decision.


### DEC-019 — تکمیل فشردگی و رنگ‌بندی پیشنهادی کارت — 2026-12-15

**Authority:** تأیید صریح مالک محصول در ادامه گفتگوی 2026-12-15.  
**Status:** APPROVED — قواعد ظاهری کارت؛ پیاده‌سازی و پذیرش جداگانه‌اند.

- کارت‌ها جمع‌وجورتر شوند و فاصله‌های عمودی غیرضروری کاهش یابد.
- خط جداکننده و فاصله اضافی میان موعد کار و آخرین پیگیری حذف شود.
- ساختار پنج‌ردیفی و ترتیب مصوب DEC-019 تغییر نکند.
- روش رنگ‌بندی معنایی با پس‌زمینه ملایم و متن تیره تأیید شد: مهم/فوری `#FCE8E6`، مهم/غیرفوری `#E8EAFB`، غیرمهم/فوری `#FFF1D6`، غیرمهم/غیرفوری `#ECEEF3`.
- تأیید ظاهر و پالت به معنی تأیید نگاشت داده‌ای TaskPriority خطی به چهار ربع نیست. منطق اهمیت و فوریت و ذخیره‌سازی لازم همچنان نیازمند تصمیم مستقل مالک محصول است؛ تا آن زمان رنگ در کد حدس زده نشود.
- تمام قواعد قبلی UI/UX آروین معتبر می‌مانند؛ هیچ تصمیم قبلی بدون تأیید صریح جایگزین نمی‌شود.

## DEC-020 — Arvin comprehensive subject-management capability — 2026-12-15

**Authority:** Explicit Product Owner acceptance in the 2026-12-15 conversation.  
**Status:** APPROVED — product direction; architecture selection, implementation and verification remain separate.  
**Scope:** Arvin only. YadNegar remains a separate product and is not merged into Arvin.

### Approved product decisions

1. **Architecture investigation:** perform a source-backed comparison of evolving the existing Task-centered model versus introducing a distinct Subject entity. Select the least-complex durable architecture only after auditing current models, repositories, SQLite schema, migrations, relations, UI entry points, tests and backup/restore behavior. This approval does not preselect either architecture.
2. **Independent subjects:** a Subject must be creatable and maintainable without any Task, Note or Follow-up. It may contain only its own descriptive information/history and may remain without executable work indefinitely. Tasks and follow-ups may be associated later. Do not create artificial Tasks to represent empty subjects.
3. **Hybrid information architecture:** provide distinct user-facing sections for Tasks and Subjects, while keeping dashboard, global search and navigation/context links shared. A Subject detail experience should bring together its summary, notes, history, follow-ups, next action and related Tasks where supported by the selected architecture.

### Non-negotiable constraints

- Preserve the canonical Local-First / offline product direction and the single SQLite data core.
- No parallel database, shadow repository, second Task engine, duplicate Follow-up/History system or competing persistence owner.
- Preserve existing Task, Notebook, Checklist, Follow-up, Reminder, Project, Center, Category, Tag, IDs, NULL-vs-missing semantics, unknown fields and historical records.
- Do not begin schema changes or destructive migration until the architecture audit identifies canonical ownership, cardinality, migration path, rollback and acceptance tests.
- Existing approved product/UI decisions remain in force unless the Product Owner explicitly supersedes them.
- Decision approval is not implementation, verification or product acceptance.

### Required architecture audit outputs

- Current-state inventory of Task/Notebook/Follow-up/History and all related UI/storage paths.
- Comparison of Task evolution versus independent Subject, including data ownership, relationships, lifecycle, search/dashboard projections and migration/backup implications.
- Recommended canonical model with cardinality and single-writer/read-path definitions.
- Migration and rollback strategy preserving existing user data.
- Acceptance matrix covering subject-only lifecycle, adding/removing related Tasks, history/follow-up continuity, search/dashboard behavior, offline use and backup/restore.



## DEC-021 — Project as Arvin's canonical subject-management container — 2026-12-15

**Authority:** Product Owner's explicit acceptance in the 2026-12-15 continuation.  
**Status:** APPROVED — product/architecture direction; detailed schema, implementation and acceptance remain separate.  
**Supersedes:** DEC-020's open architecture-selection question only. DEC-020's approved subject capabilities and safety constraints remain in force.

### Decision
1. For the current Arvin scope, evolve the existing canonical **Project** into the user-facing subject-management container. Do not introduce a parallel Subject entity/table/store merely to represent the same concept.
2. “Subject” remains the product concept/use case; “Project” remains the current canonical entity and UI term unless a separate naming decision is approved.
3. A Project must be independently creatable and maintainable without Tasks, Notes or Follow-ups. It must support its own descriptive information and a detail experience; it must not require a synthetic Task.
4. Preserve DEC-005 cardinalities: Center↔Project is many-to-many; Project↔Category is many-to-many; Task→Center/Project/Category are each optional 0..1; Task↔Tag is 0..many. Center is not a mandatory parent of Project.
5. Reuse the existing canonical Notebook/Task data and relation ownership for project notes. Do not create a parallel notebook or note database.
6. Project Follow-up is not a second Follow-up engine. Existing Follow-up records remain Task-owned and may be projected into the Project timeline through their associated Task.
7. Project, Center and global timelines are read projections over canonical source records. They must not duplicate Task, Follow-up, Note, Reminder or Calendar records.
8. The Report Center remains an analysis/filter/export experience. Timeline and Report Center may share canonical source queries/projection primitives, but neither is the persistence owner or the other's source of truth.

### Timeline semantics and safety constraints
- A timeline must distinguish completed/historical events from future planned items (due dates, reminders and next actions); a planned item must never be presented as an event that already happened.
- Historical Task/Follow-up attribution must not silently move between Project timelines when a Task's current Project assignment changes. Before implementation, define and test event-time attribution (e.g. immutable event context or canonical assignment history); do not infer historical ownership from today's mutable assignment.
- Project-created independent events are a required design question for a truly independent subject timeline, but their persistence contract is **NOT YET APPROVED**. First audit for an existing canonical event mechanism. If none exists, propose the smallest append-only SQLite design, including edit/delete semantics, IDs, timestamps, backup/restore, migration and rollback, for explicit owner approval.
- A Note may appear in a timeline using its canonical identity and timestamp; do not copy its content into a second event record.
- A Project may be linked to multiple Centers. Center timeline projections must deduplicate the same canonical event by stable event identity while allowing it to be visible in each relevant Center context.

### Owner-approved implementation resolution — 2026-12-26

- Project timeline's first implementation slice is a read-only aggregation of Task-owned FollowUps only. The Persian UI title is **«خط زمانی پروژه»**; the Task history title is **«خط زمانی کار»**.
- At FollowUp creation, both `TaskStore.addFollowUp` and `FollowUpRepository.add` capture the Task's current `projectId` as `projectIdAtEvent` in that FollowUp's existing `extension_json` / `extensionData`. Edits preserve this event-time value immutably, even if a caller submits conflicting metadata. This does not add a table, event copy, repository, or migration.
- A present `projectIdAtEvent: null` means the event occurred while the Task had no Project. An absent key means an older/legacy event whose historical Project attribution is unknown. Never infer the missing value from the Task's current Project.
- A Project timeline scans canonical FollowUps across all Tasks and shows only entries explicitly attributed to that Project, including entries whose Task has since moved away. It deduplicates by stable FollowUp ID and orders newest-first with ID-descending tie-break. Opening an entry opens the owning Task's one canonical «خط زمانی کار».
- A Project referenced by any event-time FollowUp attribution cannot be permanently deleted after its Tasks move away; archive it instead. This prevents dangling historical Project identities.
- Legacy events without event-time attribution remain available in their Task timeline; the Project timeline explains why they are omitted. Reassignment does not change their historical attribution.
- Due dates, reminders, alarms, recurrence/occurrences and planned next actions remain future/planning data and are not Project history.
- Independent Project-created events, Center/global timelines and a global activity feed are outside this implementation slice. Independent Project event persistence remains NOT APPROVED until a separate canonical ownership and data-safety decision.

### Explicit non-decisions
- No new Subject entity/table/store.
- No new Project-specific Follow-up system.
- No Report Center conversion into a Timeline.
- No implementation/schema migration until canonical event ownership, historical attribution, cardinality, backup/restore and acceptance tests are specified.
- This decision does not claim any of these capabilities are implemented or accepted.

### Required acceptance
- Project-only lifecycle with zero Tasks/Notes/Follow-ups.
- Create/edit/archive/restore and safe deletion behavior preserving related canonical data.
- Project detail with description/information and canonical Notebook notes.
- Timeline ordering, event-type distinction, stable identity and deduplication.
- Task moved between Projects without historical Follow-up attribution silently changing.
- Center M2M and direct Task→Center projection without duplicate events.
- Planned due dates/reminders/next actions visibly distinguished from historical events.
- Search, Home/dashboard, Report Center and Backup/Restore parity.
- Offline use, sequential migration, rollback and file-backed persistence tests.




## DEC-022 — Task Timeline and Follow-up History are one concept — 2026-12-16

**Authority:** Explicit Product Owner clarification in the 2026-12-16 continuation.  
**Scope:** Arvin only.  
**Status:** APPROVED — product/domain/UI semantics. Existing persistence ownership and implementation must be verified separately.

### Decision

1. **“Task Timeline” and “Task Follow-up History” are two names for the same concept.** They must not be modeled, implemented, documented or presented as two separate features or histories.
2. The chronological history shown for a Task is its follow-up history; the follow-up history of that Task is its timeline. In Persian product language, «خط زمانی کار» و «سوابق پیگیری کار» مترادف و یک مفهوم‌اند.
3. Each follow-up is an individual historical event/entry associated with its owning Task. A Task may have multiple entries, ordered chronologically and shown together in that Task's one timeline/history.
4. A follow-up entry is not automatically a new Task. Recording a call, action, outcome, status update or waiting result adds to the original Task's history; it must not create a duplicate Task or a parallel history.
5. Do not create a separate TaskTimeline entity/table/store, a second Follow-up history, or duplicate event records solely to support the timeline UI. Reuse the canonical Follow-up records and their existing single persistence owner. A timeline is the chronological presentation/reading of that history, not another persistence owner.
6. Keep Task Due Date, Task Reminder, Recurrence/Occurrence and historical Follow-up entries semantically distinct. Future due dates/reminders are not historical follow-up events and must not be shown as actions that already happened.
7. Preserve append-only follow-up history: adding a new entry must not overwrite prior entries. Any correction/edit/delete behavior must follow existing approved data-integrity rules and must not silently erase history.

### Required verification before claiming implementation

- Audit current Task and Follow-up models, SQLite tables/migrations, repositories, services, forms, detail screens, Home, Calendar, reports and Backup/Restore.
- Prove one canonical persistence owner and one record identity per follow-up; no duplicate timeline/history store or duplicated writes.
- Verify multiple follow-ups remain attached to the correct Task and display in chronological order.
- Verify recording a follow-up does not create another Task.
- Verify due date, reminder, recurrence and future plans remain distinct from historical entries.
- Verify persistence across app restart and Backup/Restore, including stable IDs and no duplication.
- Update product terminology and acceptance tests so “Task Timeline” and “Follow-up History” are treated as synonyms, not independent acceptance features.

### Owner clarification and operational interpretation — 2026-12-16

- **One Task, one history:** «تعمیر کولر خانه» یک Task است؛ تماس شنبه، مراجعه دوشنبه، سفارش قطعه سه‌شنبه و تعمیر پنجشنبه چهار FollowUp مستقل زیر همان Task هستند. هیچ‌کدام به‌خودی‌خود Task جدید نیستند.
- **Task Timeline = Follow-up History:** این دو نام به یک تاریخچه اشاره می‌کنند؛ نه دو قابلیت، نه دو فهرست مستقل و نه دو persistence path.
- **Latest Follow-up:** کارت «آخرین پیگیری» فقط خلاصه رکورد اول از همان تاریخچه مرتب‌شده است؛ منبع داده یا تاریخچه جداگانه نیست.
- **Canonical ordering:** همه نماهای Task از ترتیب یکسان استفاده می‌کنند: جدیدترین FollowUp ابتدا؛ در timestamp مساوی، شناسه پایدار به ترتیب نزولی برای نتیجه قطعی.
- **Append/edit semantics:** افزودن، یک FollowUp تازه به همان Task اضافه می‌کند و سابقه‌های قبلی را نگه می‌دارد. ویرایش مجاز سابقه موجود همان ID را حفظ می‌کند؛ append-only به معنی ممنوعیت ویرایش مصوب نیست.
- **Future is not history:** Task Due Date، Task Reminder، Recurrence/Occurrence، FollowUp.nextFollowUp و FollowUp.reminderDate برنامه/زمان‌بندی آینده‌اند و نباید به‌عنوان اقدام انجام‌شده وارد Task Timeline شوند. خود FollowUp.dateTime زمان اقدام تاریخی ثبت‌شده است.
- **Legacy:** فیلد قدیمی followUpDate به‌تنهایی سابقه واقعی نمی‌سازد و نباید به‌عنوان آخرین پیگیری یا خط زمانی جعل شود.
- **Scope boundary:** DEC-022 درباره تاریخچه یک Task است. Project/Center/global timelineها همچنان projectionهای تجمیعی تحت DEC-021 هستند و نباید با Task Timeline یا ذخیره‌سازی جدید اشتباه شوند.
- **No duplication:** از TaskTimeline table/entity/store، تاریخچه موازی، event copy یا repository دوم خودداری شود؛ منبع canonical همان Task.followUps[] و مالک persistence موجود است.

**Execution tracking:** [Issue #3877](https://github.com/mobinpda-lab/Arvin-clean/issues/3877), P1 / High, only through PR #3495 on `recovery-02/main-based-integration`.

**Non-claim:** This decision does not assert that the current code already satisfies the contract. Source audit and exact-SHA tests are required.


## DEC-023 — Reference-led unified visual language — 2026-12-19

**Authority:** Explicit Product Owner instruction and supplied Home reference image in the 2026-12-19 continuation.  
**Status:** APPROVED — visual direction; implementation and exact-SHA/device verification are separate.

### Approved visual contract
- Home uses a bright blue header treatment with white title/actions and a white rounded search surface.
- Shared page canvas moves to a very light ice-blue surface; content cards use clean white surfaces, restrained borders and soft elevation.
- The Home reference's color roles, rounded geometry, compact spacing, icon treatment and bottom-navigation selection treatment should be reused consistently across Task Details, Settings/profile-like pages and the remaining product sections.
- The official brand token remains **Primary Blue #4169A1** under DEC-010. A brighter Home/header blue is a separately named presentation role and must not redefine or replace the locked Primary Blue token.
- Meaningful semantic colors for task state, follow-up, reminder, project, category and tag remain distinct; no random or monochrome color application.
- Official Vazirmatn typography and existing data/behavior contracts remain unchanged.

### Subject-type filter placement
- The subject/task-type choice (including پیگیری‌دار / بدون پیگیری) is accessed from the three-line Home menu, under the explicit label «فیلتر نوع موضوع».
- Do not add a duplicate subject-type control to the Home content area.
- Existing approved Home filter dimensions Time, Center, Project, Category and Tag remain governed by DEC-008; this decision does not remove or redefine those filters.

### Safety and acceptance
- Visual-only changes must not change Task, Follow-up, Reminder, Due Date, Project, Category, Tag, SQLite or Backup/Restore semantics.
- Verify Home at compact and regular screen sizes, menu access and filter behavior, Task Details, Settings, bottom navigation, contrast, RTL and all existing UI regression tests.
- DEC-019's unresolved Eisenhower mapping remains separate; do not infer a mapping from the screenshot or linear TaskPriority.


## DEC-024 — REV7.1 exact palette precedence — 2026-12-19

**Authority:** Explicit Product Owner correction with the supplied Home reference and extracted palette values.  
**Status:** APPROVED — supersedes only the conflicting color-role wording in DEC-023.

- The Home header, Task Details header and shared primary actions use the official **Primary Blue #4169A1**. Sampled image colors #298AEF and #4B52B4 are not primary brand replacements.
- Shared canvas: Ice Blue #F0F5FC; card/surface: White #FFFFFF; Soft Blue #E5EDF8; Light Neutral #F4F6F9; Main Text #27364B.
- Notebook Orange: #C76B16. Eisenhower semantic tokens: P1 #DC2626, P2 #D97706, P3 #2563EB, P4 #80829C. Do not infer quadrant mapping from linear TaskPriority; DEC-019 still applies.
- Reference-only accents may be used only for their semantic status roles: red #E85B5B, amber #D99024, green #31CE9A, violet #7976F1. Details reference surfaces: violet #E1E4FC, teal #DDF1EE, amber #FDF0D5, red #F9D7D8, timeline #BCBED0.
- Reference shadow sample #403A86EF is a shadow color, never a fill or brand color.
- The existing type filter remains reachable from the three-line menu only; five independent Home filter dimensions remain intact.
- Apply the shared tokens across Home, Task Details, Settings and other product pages. Preserve data, navigation, follow-up timeline, reminder and RTL behavior.

- **Implementation detail:** semantic Home/Details accents are centralized as statusRed #E85B5B, statusAmber #D99024, statusGreen #31CE9A and statusViolet #7976F1. The Details timeline connector uses #BCBED0; its pastel status surfaces use the approved violet/teal/amber/red values.


## DEC-025 — استاندارد یکپارچه انتخاب تاریخ و ساعت فارسی — 2026-12-22

**Authority:** دستور صریح مالک محصول برای پیاده‌سازی کامل مشخصات نهایی انتخاب تاریخ و ساعت در تمام بخش‌های مرتبط آروین.  
**Scope:** Arvin only.  
**Status:** APPROVED — مشخصات محصولی؛ پیاده‌سازی و پذیرش فنی جداگانه ارزیابی می‌شوند.

### تصمیم

1. تمام فیلدهای تاریخ و ساعت مرتبط باید از یک تجربه رسمی و مشترک استفاده کنند؛ ساخت انتخاب‌گر موازی ممنوع است.
2. انتخاب تاریخ با تقویم شمسی، میانبرهای دیروز/امروز/فردا/پس‌فردا/آخر هفته/هفته آینده/تاریخ دلخواه و پنل مشترک انتخاب ماه و سال انجام می‌شود.
3. انتخاب ساعت با رابط عقربه‌ای فارسی ۲۴ ساعته، حلقه بیرونی ۱ تا ۱۲، حلقه داخلی ۱۳ تا ۲۳ و جایگاه ۰۰، انتخاب دقیقه با گام پنج‌دقیقه‌ای و ورود عددی دقیق ۰۰ تا ۵۹ انجام می‌شود.
4. تاریخ بدون ساعت یک مقدار معتبر مستقل است. «بدون ساعت» یا تأیید مستقیم بدون انتخاب ساعت، تاریخ را بدون ساعت ذخیره می‌کند؛ لغو یا بستن پنجره هیچ تغییری در مقدار قبلی ایجاد نمی‌کند.
5. تاریخ و ساعت در ذخیره‌سازی از هم جدا هستند. مقدار بدون ساعت نباید به‌عنوان ساعت واقعی ۰۰:۰۰ ذخیره شود. ساعت واقعی نیمه‌شب، اگر صریحاً انتخاب شده باشد، همچنان مقدار معتبر ۰۰:۰۰ است.
6. موعد کار، یادآور، زمان پیگیری بعدی و زمان ثبت رویداد پیگیری مستقل می‌مانند؛ یکپارچگی رابط کاربری نباید داده یا منطق آن‌ها را یکی کند.
7. یادآور بدون ساعت، تاریخ بدون ساعت را حفظ می‌کند. ساعت اجرای اعلان از تنظیم پیش‌فرض قابل تنظیم آروین گرفته می‌شود و نباید به‌عنوان ساعت انتخاب‌شده کاربر در داده یادآور ذخیره شود.
8. کار زمان‌دار پس از گذشت لحظه تعیین‌شده عقب‌افتاده می‌شود؛ کار تمام‌روز پس از پایان روز انتخاب‌شده؛ کار تکمیل‌شده هرگز عقب‌افتاده نیست.
9. ساعت‌های محصول بر مبنای ساعت ایران و IranClock (UTC+03:30 / Asia/Tehran) تفسیر می‌شوند. هر تغییر در قرارداد منطقه زمانی باید مستقل و با آزمون جابه‌جایی منطقه زمانی بررسی شود.

### مرز تصمیم

این تصمیم فقط بخش‌هایی را در بر می‌گیرد که واقعاً تاریخ یا ساعت را نمایش می‌دهند یا امکان انتخاب/ویرایش آن را دارند. بخش‌های نامرتبط UI و منطق مستقل داده‌ها نباید به‌صورت ناخواسته تغییر کنند.

### پذیرش

پیاده‌سازی باید در ثبت/ویرایش کار، Quick Capture، تقویم، پیگیری، یادآور، تکرار، گزارش‌ها و تنظیمات زمان مرتبط یکسان باشد؛ داده‌های قدیمی را حفظ کند؛ مهاجرت و Backup/Restore را پوشش دهد؛ و با تست‌های دقیق روی همان SHA و بررسی واقعی Android تأیید شود.


## DEC-026 — ترکیب الزام‌آور سه‌گانه در صفحه مشخصات کار — 2026-12-25

**Authority:** دستور صریح مالک محصول در گفتگوی 2026-12-25.  
**Status:** APPROVED / BINDING — قانون طراحی و تعامل؛ پیاده‌سازی و پذیرش جداگانه‌اند.  
**Scope:** صفحه مشخصات کار آروین و تعاملات ویرایش مرتبط.  
**Canonical specification:** `TASK_DETAIL_INTERACTION_ARCHITECTURE.md`.

صفحه مشخصات کار باید سه الگو را به‌صورت هماهنگ و هم‌زمان اجرا کند: (۱) Single-Column Focus Detail View به‌عنوان اسکلت تک‌ستونی و موبایل‌محور؛ (۲) Actionable Linear List / Action Rows برای اطلاعات و تنظیمات عملیاتی، با آیکون سمت راست در RTL و حداقل هدف لمس ۴۸×۴۸ dp؛ و (۳) Contextual Quick Presets به‌شکل منوی شناور متصل به همان ردیف، با انتخاب‌های رایج و مسیر تنظیم سفارشی.

این تصمیم در کنار استاندارد Floating UI و DEC-025 اجرا می‌شود. موعد کار، یادآور، تکرار/نوبت اجرا و رویداد پیگیری از نظر معنا و داده مستقل می‌مانند. منوی عمومی تکراری، منوی تو‌در‌تو، انتخاب‌گر موازی، تغییر پنهانی داده یا حذف قابلیت موجود ممنوع است. ویرایش و تاریخچه پیگیری، چک‌لیست، یادآورها، گزارش، تکمیل کار، RTL، تقویم شمسی، ساعت ۲۴ساعته و SQLite باید حفظ شوند.

ممیزی اولیه منبع نشان داد صفحه فعلی از قبل تک‌ستونی است و چند کارت شناور دارد، اما چیدمان کامل Action Row و Quick Presetهای زمینه‌ای را ندارد. مدل Task فعلی نیز مسیر canonical پیوست فایل ندارد؛ بنابراین ردیف فایل تا زمان وجود قابلیت ذخیره‌سازی canonical و SQLite-backed نباید جعل یا به‌صورت نمایشی اضافه شود.

**وضعیت:** تصمیم مصوب و الزام‌آور؛ پیاده‌سازی ناقص/در انتظار؛ پذیرش فنی انجام نشده است. هیچ ادعای تکمیل یا PASS ایجاد نمی‌شود.


## DEC-027 — استاندارد مادر طراحی و تعامل آروین — 2026-12-25

**Authority:** دستور صریح مالک محصول؛ سند «استاندارد جامع طراحی نرم‌افزارهای یادنگار و آروین»، مورخ ۴ دی ۱۴۰۵.  
**Status:** APPROVED / BINDING — قانون مادر محصول.  
**Canonical specification:** `docs/governance/PRODUCT_UI_DESIGN_STANDARD.md`.

این استاندارد بر تمام صفحات و جریان‌های رابط آروین حاکم است: Home، فهرست، جزئیات، ثبت/ویرایش، تنظیمات، پنل‌های انتخاب، اعلان و تأیید. اسکلت تک‌ستونی برای جریان‌های وظیفه‌محور، Action Row برای تنظیمات واقعی و Quick Preset زمینه‌ای همراه مسیر سفارشی، قواعد پایه‌اند. Floating یک زبان بصری/رفتاری است و به معنی کارت‌سازی همه اجزا نیست.

هدف لمسی ۴۸×۴۸ dp الزام محصولی است و از حداقل ۲۴×۲۴ پیکسل CSS در WCAG 2.2 SC 2.5.8 سخت‌گیرانه‌تر است؛ این دو معیار نباید با هم اشتباه گرفته شوند. RTL واقعی، تم روشن/تاریک، حالت‌های خالی/بارگذاری/خطا، Safe Area، صفحه‌کلید، اسکرول، خوانایی متن ترکیبی و آزمون روی دستگاه واقعی اجباری‌اند.

هیچ قابلیت، ردیف یا پنل نمایشی بدون مالک داده و مسیر canonical مجاز نیست. ذخیره‌سازی SQLite/TaskStore، هویت Task، FollowUp، Reminder، Recurrence، تاریخچه، مهاجرت و Backup/Restore باید حفظ شوند. موعد کار، یادآور، تکرار و رویداد پیگیری از نظر معنایی مستقل‌اند. DEC-025 مرجع تاریخ/ساعت و DEC-026 قرارداد تخصصی صفحه مشخصات کار باقی می‌مانند.

**مرز اجرا:** استاندارد مصوب است؛ اجرای هر بخش باید در Acceptance Matrix با وضعیت مستقل ثبت و با تست و شواهد همان SHA تأیید شود. این تصمیم به‌تنهایی ادعای تکمیل محصول ایجاد نمی‌کند.


## DEC-028 — تکمیل چیدمان کارت کار صفحه اصلی با قرارداد فشرده و وضعیت لایه‌بالا — 2026-12-27

**Authority:** دستور صریح مالک محصول برای اجرای استاندارد کارت‌های یادنگار در آروین.  
**Status:** APPROVED / BINDING.  
**Canonical scope:** فقط کارت‌های کار در صفحه اصلی؛ تکمیل‌کننده DEC-019 و بدون تغییر مدل، ذخیره‌سازی، منطق یا قابلیت‌های موجود.

- عنوان در قالب «عنوان کار» و مقدار عنوان Task در همان ردیف نمایش داده می‌شود. مدل canonical آروین در این برش نوع مستقل تماس/جلسه/دارو ندارد؛ notebookKind، دسته، پروژه یا متن پیگیری نباید به‌عنوان نوع Task حدس زده شوند. اگر نوع رسمی در آینده به مدل canonical افزوده شد، برچسب فقط از همان فیلد صریح تعیین می‌شود.
- تاریخ/ساعت موعد بلافاصله زیر عنوان، با قلم کوچک‌تر و آیکون فشرده نمایش داده می‌شود؛ تاریخِ تمام‌روز همچنان بدون ساعت ساختگی می‌ماند.
- آیکون وضعیت/موعد کوچک و کم‌حجم است؛ اندازه هدف تعاملی موجود و رفتارهای آن نباید برای کوچک‌کردن ظاهر قربانی شوند.
- وضعیت موعد گذشته با کادر دارای پس‌زمینه و متن، در لایه بالاتر کارت نمایش داده می‌شود. این کادر صرفاً presentation است و هیچ داده یا وضعیت تازه‌ای ذخیره نمی‌کند.
- «زودتر از موعد» در مدل فعلی آروین معنای مصرف واقعی در برابر برنامه دارو ندارد؛ چنین وضعیت یا داده‌ای ساخته نمی‌شود. وضعیت مرتبط در این صفحه همان موعد گذشته است.
- تمام ردیف‌های اختیاری فقط هنگام وجود داده معتبر ساخته می‌شوند؛ حذف ردیف، فاصله یا جایگاه رزروشده باقی نمی‌گذارد. ترتیب اطلاعات مصوب DEC-019 و تمام جزئیات/قابلیت‌های صفحه اختصاصی حفظ می‌شوند.

**Acceptance:** ردیف عنوان، موعد، آخرین پیگیری، تاریخ پیگیری و اقدام بعدی در داده کم/زیاد؛ موعد گذشته و عادی؛ عدم وجود فضای خالی؛ RTL، عرض کم، تم روشن/تاریک و حفظ داده در Task Details. پیاده‌سازی و تأیید exact-SHA دو وضعیت جدا هستند.


## DEC-029 — ردیف اقدامی با جایگزینی درجا و پاک‌سازی امن — 2026-12-28

**Authority:** دستور صریح مالک محصول در گفتگوی 2026-12-28.  
**Status:** APPROVED / BINDING.  
**Scope:** Action Rowهای عملیاتی صفحه مشخصات کار آروین و تعاملات سریع متصل به آن.  
**Canonical specification:** TASK_DETAIL_INTERACTION_ARCHITECTURE.md, Section 5.

- هر ردیف فقط یک جایگاه محتوایی دارد: در حالت خالی عبارت فعل‌محور مانند «افزودن موعد» و در حالت پر مقدار انتخاب‌شده نمایش داده می‌شود؛ عنوان فیلد در کنار مقدار تکرار نمی‌شود.
- مقدار پر با رنگ فعال و در صورت نیاز زیرمتن تاریخ شمسی/جزئیات تکمیلی نمایش داده می‌شود. آیکون معنایی در راست RTL باقی می‌ماند.
- دکمه پاک‌سازی ۴۸×۴۸ dp در سمت چپ RTL فقط برای مقدار موجود و عملیات دارای مسیر ذخیره canonical نمایش داده می‌شود. لمس بدنه ردیف در هر دو حالت، منوی شناور همان ردیف را برای انتخاب/ویرایش باز می‌کند.
- موعد با پاک‌سازی، dueDate را خالی و allDay را false می‌کند. پاک‌سازی تکرار فقط active را false می‌کند و پیکربندی/metadata قانون را نگه می‌دارد.
- ردیف یادآور چندگانه، تعداد و نزدیک‌ترین نوبت را نشان می‌دهد؛ انتخاب سریع، نزدیک‌ترین یادآور را با حفظ ID، sequence، title و extension data ویرایش می‌کند. یادآورهای دیگر مستقل باقی می‌مانند و مدیریت آن‌ها در فرم کامل حفظ می‌شود.
- پاک‌سازی یادآورها از مسیر canonical، همه رکوردهای TaskReminder و تاریخ سازگاری legacy را پاک می‌کند، marker مهاجرت را روی ۱ نگه می‌دارد تا داده قدیمی دوباره ظاهر نشود، و شمارنده sequence را هرگز عقب نمی‌برد.
- موعد، یادآور، تکرار و FollowUp از نظر معنا مستقل‌اند. هیچ منبع داده، Picker، scheduler یا Store موازی ایجاد نمی‌شود. ذخیره، reschedule آلارم و reconciliation تقویم از مسیر فعلی حفظ می‌شود.
- ردیف فایل/پیوست تا زمان وجود مالکیت canonical و SQLite-backed همچنان ممنوع است.

**Acceptance:** A-44 در ACCEPTANCE_MATRIX.md. پیاده‌سازی، اجرای تست روی SHA دقیق و بررسی واقعی دستگاه سه وضعیت مستقل‌اند؛ این تصمیم به‌تنهایی VERIFIED ایجاد نمی‌کند.


## DEC-030 — مرزبندی معنایی و چرخه‌عمر انواع چک‌لیست — 2026-12-28

**Authority:** شفاف‌سازی مالک محصول در گفتگوی 2026-12-28، با حفظ تصمیمات و قابلیت‌های canonical پیشین.  
**Status:** APPROVED / BINDING برای مرزبندی Task Checklist و Recurring Task Checklist.  
**Scope:** Task checklist، checklist هر occurrence تکرار، و Notebook checklist موجود.

### 1. چک‌لیست عمومی متصل به Task
- چک‌لیست یک ویژگی اختیاری روی همان Task موجود است، نه نوع مستقل Task و نه Reminder.
- افزودن، ویرایش، حذف، مرتب‌سازی و تغییر وضعیت موارد باید از فرم ایجاد/ویرایش و جزئیات همان Task در دسترس باشد.
- وضعیت باید از مسیر TaskStore/SQLite canonical ذخیره و پس از بستن/بازکردن برنامه و Backup/Restore حفظ شود.
- این چک‌لیست می‌تواند کنار Task عادی یا Task دارای FollowUp/Reminder/Recurrence وجود داشته باشد؛ اما وجود آن به‌تنهایی Reminder، زمان‌بندی یا occurrence نمی‌سازد.

### 2. چک‌لیست اجرای Task تکرارشونده
- تعریف/قالب موارد از وضعیت اجرای هر occurrence جداست.
- هر occurrence شناسه زمان‌بندی canonical و وضعیت تیک مستقل دارد؛ نوبت جدید از وضعیت تیک نوبت قبلی ارث نمی‌برد.
- snapshot موارد هر occurrence باید در مرز معتبر ایجاد/ثبت آن occurrence تثبیت شود؛ بازکردن دیرهنگام یک occurrence گذشته نباید قالب جدید را به گذشته تعمیم دهد.
- ویرایش قالب فقط بر occurrenceهای آینده اثر دارد؛ snapshot و نتیجه occurrenceهای گذشته تغییر نمی‌کنند.
- خاموش‌کردن یا پایان تکرار، تاریخچه occurrence و checklist آن را حذف نمی‌کند.
- از Recurrence/Occurrence، TaskStore و Backup/Restore canonical موجود استفاده شود؛ Task کپی، Reminder engine، scheduler، repository یا history موازی ساخته نشود.

### 3. چک‌لیست Notebook
- Notebook checklist با `NotebookItemKind.checklist` یک نوع آیتم Notebook موجود است؛ با Task checklist و snapshot چک‌لیست occurrence یکی نیست.
- رفتار، شناسه و مسیر Notebook فعلی حفظ شود؛ اصلاح UI نباید باعث انتقال/کپی ناخواسته داده بین این سه مفهوم شود.
- سابقه #850 و #1139 درباره نمایش و تعامل checkbox در Notebook باید در ممیزی فعلی دوباره بررسی شود؛ سابقه قدیمی به‌تنهایی اثبات نمی‌کند نقص هنوز وجود دارد.

### مرزهای معماری و وضعیت
- این سه کاربرد از نظر معنا و چرخه‌عمر جدا هستند، اما تا حد امکان زیرساخت و ذخیره‌سازی canonical موجود را استفاده می‌کنند.
- حفظ داده‌های قدیمی، IDها، ترتیب، وضعیت‌های خالی/غیرفعال، JSON ناشناخته و سازگاری Backup/Restore الزامی است؛ Migration مخرب یا حذف داده بدون اثبات parity ممنوع است.
- ثبت این تصمیم به‌تنهایی IMPLEMENTED یا VERIFIED ایجاد نمی‌کند. معیارهای پذیرش در A-45 ثبت شده‌اند.
- سابقه اصلی Task checklist: PR #2197 (MERGED). تصمیم معماری موجود: DEC-012. سابقه Notebook: #850 و #1139. این شماره‌ها متعلق به Arvin-clean هستند؛ Issueهای #2701 و #2706 متعلق به YadNegar هستند و مرجع آروین نیستند.
