> **اعلان حاکمیتی — 2026-12-06:** این سند برای تاریخچه/شواهد حفظ شده است. مرجع فعال اکنون [../governance/DECISION_LOG.md](../governance/DECISION_LOG.md) است. در هر تعارض، Control Plane جدید اولویت دارد. تاریخچه زیر حفظ شده، اما تصمیمات فعال فقط در Decision Log جدید هستند.

---

# ARVIN-DEC-OWNER-001 — OWNER-LOCKED REV10 BASELINE

| Field | Value |
|---|---|
| Decision ID | ARVIN-DEC-OWNER-001 |
| Authority | Mobin — Product Owner |
| Date | 2026-11-21 |
| Status | APPROVED / OWNER-LOCKED |
| Scope | Global Product Governance |
| Canonical Product Baseline | REV10 |
| Canonical Primary Name | Primary Blue |
| Exact Primary HEX | `#4169A1` |
| Change Permission | Explicit, subsequent Product Owner decision only |
| Historical Record | Immutable; retain this entry and mark SUPERSEDED only if a later explicit owner decision replaces it |

**Exact decision:** REV10 is the canonical product baseline. Primary Blue is permanently fixed at `#4169A1` under the current owner decision. No refactor, theme change, design-system cleanup, proposal, PR, test, or implementation detail may rename or silently replace this token. All consumers must resolve the brand primary from the single canonical source `lib/arvin_colors.dart`. Contrast variants may exist only as separately named semantic variants; they must not redefine the canonical Primary Blue token.

**Enforcement:** `ArvinColors.primaryName` must equal `Primary Blue`; `ArvinColors.primary` must equal `Color(0xFF4169A1)`. The dedicated governance validation and regression test enforce these invariants. A change requires a new Decision ID, date, exact text, owner authority and explicit supersession link. This entry must not be deleted or rewritten.

---
## REV10 — Home filter semantics clarified

- The five Home filter dimensions are Time, Center, Project, Category and Tag.
- Taxonomy hierarchy is Center → Project → Category → Task.
- Multi-select values within one dimension combine with OR; selections across different dimensions combine with AND.
- Time filtering prioritizes overdue work before the other due-date groups.
- The approved Home model retains five due-date groups. The historical four-mode grouping UI from PR #1901 is superseded.

# REV10 — 2026-11-17 CONSOLIDATION CLARIFICATIONS

- The current Home contract is the REV10 five-dimension filter model, including Center. The older four-mode Home grouping proposal from PR #1901 is SUPERSEDED and must not be reintroduced.
- Legacy Task Follow-up fields remain preserved for compatibility under the current approved decision. Retirement or conversion to inert metadata requires a separate explicit decision and a verified migration plan.
- No new product semantics are introduced by this consolidation addendum. Approved M2M relationship decisions remain separate from implementation acceptance; no migration is accepted until exact-SHA evidence proves the complete path.

---

## 2026-11-14 — implementation status for approved M2M decision

The approved relationship contract remains unchanged: Center↔Project and Project↔Category are Many-to-Many; Task→Center/Project/Category are independently optional 0..1; Task↔Tag is Many-to-Many.

**Status separation:** the v20 schema/migration and corresponding tests are IMPLEMENTED on the PR #3463 development branch. Historical parity and full D01–D05 acceptance are NOT VERIFIED/NOT ACCEPTED on a single current SHA. Canonical Store/UI integration and production Backup/Restore integration remain incomplete. The approval of the architecture must not be interpreted as acceptance or release authorization.


# REV10 — CURRENT OWNER DECISION REGISTER ADDENDUM (2026-11-14)

## ARVIN-DEC-2026-11-14-CENTER-PROJECT-CATEGORY-M2M

| Field | Decision |
|---|---|
| Status | APPROVED — explicit Product Owner confirmation, 2026-11-14 |
| Center ↔ Project | Many-to-Many; zero-to-many links from either side |
| Project ↔ Category | Many-to-Many; zero-to-many links from either side |
| Task → Center / Project / Category | Each independently optional, zero or one direct assignment |
| Task ↔ Tag | Many-to-Many |
| Supersedes | REV10 single-parent Center→Project and Project→Category rules; unresolved Project↔Category scoping in ADR-2026-10-10 |
| Data safety | Preserve IDs, valid existing links, Task assignments and history; never guess missing Category↔Project links |
| Implementation | APPROVED decision; schema, migration, UI and verification remain NOT VERIFIED |

The canonical model is a relationship graph, not a mandatory single-parent tree. Task may remain standalone. Removing a link must not delete either endpoint. See docs/ADR/ADR-2026-11-14-CENTER-PROJECT-CATEGORY-M2M.md.

Historical decisions remain preserved and must be marked SUPERSEDED, not erased.

---

# REV9 — CURRENT OWNER DECISION REGISTER ADDENDUM (2026-11-10)

## ARVIN-DEC-2026-11-10-LOCAL-FIRST — LOCAL-FIRST / SYNC SUSPENDED

| Field | Decision |
|---|---|
| Status | APPROVED — explicit latest Product Owner direction |
| Product architecture | Arvin is a standalone LOCAL-FIRST product; essential business features work locally and offline |
| Durable data | Local SQL remains the sole source of truth for persistent product data |
| Multi-device synchronization | SUSPENDED — no Local P2P, LAN, Cloud, Dropbox, remote sync, pairing, conflict engine or sync automation |
| Reopening | Requires a separate explicit Mobin authorization |
| Supersedes | Earlier Local P2P Phase 1 / Cloud Phase 2 planning rows and sync implementation proposals |
| Preservation | Historical specs and decisions remain; do not delete or treat as active authorization |

**Safe rule:** local-first product capabilities may continue only within their separately authorized product scope. Synchronization work is not active and must not be started, implemented, tested as a feature, or placed on an active delivery roadmap without new owner authorization.

---

## Historical REV8 typography authority reconciliation — source review 2026-11-10

A material source conflict remains open; do not silently treat the current code or a test name as proof of product approval.
- Direct owner instruction located in prior conversation on 2026-09-06: standardize all projects on **VazirHarf v34.003**, replace every Vazirmatn reference including documentation; the owner supplied the source revision `3cbc943b9fb9107baa77008b3e96b3c3e40e9ed8`.
- The current ledger below contains later APPROVED Vazirmatn entries dated 2026-11-05 and 2026-11-08, but the inspected rows provide no Decision ID or linked primary owner message. A later direct owner instruction superseding 2026-09-06 was not independently located in the conversation evidence available to this audit.
- Therefore the conflict is **NEEDS OWNER-SOURCE RECONCILIATION**; do not declare either later ledger entry fully source-verified. Do not delete historical records.
- Current implementation on the audited source tree is Vazirmatn in `pubspec.yaml`, `lib/theme/app_fonts.dart`, and `lib/core/theme/arvin_theme.dart`; the PDF renderer/tests also assert Vazirmatn. This is implementation evidence, not product approval.
- No font code/assets/tests were changed in REV8. A font migration must be a separate technical wave after the governing decision is resolved.

---

# Product Decisions Register
Canonical register for durable product decisions. Detailed implementation and historical evidence live in IMPLEMENTATION_LOG.md and root CHANGELOG.md.

## Approved
| Decision | Status | Basis / boundary |
|---|---|---|
| Canonical relationship graph is Center↔Project M2M and Project↔Category M2M; Task direct links are independently optional; Task↔Tag is M2M | APPROVED — 2026-11-14 | See ARVIN-DEC-2026-11-14-CENTER-PROJECT-CATEGORY-M2M. The former single-parent interpretation is SUPERSEDED; «مرکز» remains the approved Persian term. |
| Official UI font baseline is Vazirmatn | APPROVED | Every UI element uses Vazirmatn except the two exact owner-approved sacred Arabic phrases recorded below. |
| PR #3052 stays OPEN / DRAFT / UNMERGED; main untouched; release NO-GO | APPROVED | Binding governance constraints for the active delivery stream. |
| Earlier Phase 1 local-network P2P / future Cloud Phase 2 direction | SUPERSEDED — HISTORICAL | Earlier approved direction retained for traceability. Superseded by Mobin's 2026-11-10 LOCAL-FIRST standalone-product decision: all multi-device sync (P2P/LAN/Cloud/Dropbox/remote) is SUSPENDED until separately authorized. |
| Task due date, independent TaskReminder, recurrence and historical FollowUp remain separate concepts | APPROVED | Canonical product/data semantics; no conflation or parallel storage. |
| Task Templates are reusable definitions stored in the existing G1 Drift database, separate from executable Tasks; execution state and Follow-up history are excluded, while reusable recurrence pattern (frequency, interval, count, active, tracking level) and Reminder time definitions are retained; source execution dates/history are excluded | APPROVED | Owner directive for Issue #823; contract and non-destructive G1 v11 migration are recorded in `TASK_TEMPLATE_DATA_CONTRACT.md`. Source-context IDs are provenance snapshots only, not automatic project reassignment. |
| Report Center completed-follow-up report remains available through unified Filters rather than a separate top-level action | IMPLEMENTED | The change and tests are recorded at SHA 9b52d43; current HEAD must be rerun before claiming current-SHA verification. |

| Quick Capture visual redesign with four canonical priority chips; add description input bound to Task.description | APPROVED | Owner decision 2026-11-04. UI-only priority treatment; retain TaskPriority high/medium/low/none and existing persistence semantics. No P1–P4 visible codes; use Persian labels and helper captions. Existing center/project/category/tag, date, reminder and recurrence flows remain intact. |

## Proposals — not approved for implementation
| Proposal | Status | Required review |
|---|---|---|
| QR-code pairing | PROPOSED | Threat model, authenticated identity, secure key exchange, expiry, replay and revocation. |
| Six-digit PIN pairing | PROPOSED | Entropy, expiry, rate limiting, peer identity, secure channel and recovery. |
| Last-Write-Wins with tombstones | PROPOSED | Domain conflict matrix, causality/versioning, deletion retention and no silent data loss. |
| Choosing a conflict winner using device-local clocks | PROPOSED / NOT APPROVED | Clock skew and deterministic tie-break analysis plus explicit owner approval. |

## Decisions awaiting owner clarification
| Topic | Status | Safe behavior until decision |
|---|---|---|
| Quick Capture empty-title feedback: two visible presentations (inline + SnackBar) or one clear inline presentation | BLOCKED | Preserve current implementation and all existing assertions. Do not change UX or test acceptance until owner decides. |
| Official typography: Vazirmatn for every UI element, with Naskh allowed only for the two owner-approved Arabic sacred phrases «بسم‌الله الرحمن الرحیم» and «أُفَوِّضُ أَمْرِی إِلَى اللَّهِ» (UI spelling may omit diacritics) | APPROVED | Explicit owner decision, 2026-11-05. No Persian UI text or other element may use Naskh; both phrases are the only exceptions. |

## Status vocabulary
PROPOSED = candidate only; APPROVED = explicit owner decision; IN_PROGRESS = work underway; IMPLEMENTED = code exists; VERIFIED = exact-SHA evidence proves acceptance; BLOCKED = cannot proceed safely; SUPERSEDED = replaced but retained historically; REJECTED = explicitly declined.


## ممیزی زنده CI — ۱۴۰۵/۰۸/۱۳ (2026-11-04)

- SHA ممیزی: `3f849eefed2afe08c3d3662cf66d9c488388e737`؛ شاخه مجاز PR #3052.
- Build & Analyze [41852047631](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/41852047631): Analyze PASS و شش شارد test-0 تا test-5 همگی PASS؛ test-3 نیز PASS. فقط برای همین SHA معتبر است.
- Follow-up file-backed SQLite [41852047684](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/41852047684): PASS، شامل persistence و close/reopen diagnostic.
- Device Smoke [41852048093](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/41852048093): Preparation PASS؛ Boot و Navigation در حال اجرا؛ Quick Capture، Reminder/Vazirmatn، Follow-up Persistence، Calendar Segmented View و Task Lifecycle در صف. هفت سناریو تکمیل نشده؛ نتیجه نهایی NOT VERIFIED.
- Calendar Provider [41852047809](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/41852047809): اجرای instrumentation/provider acceptance در حال انجام؛ نتیجه NOT VERIFIED.
- Review APK [41852047701](https://github.com/mobinpda-lab/Arvin-clean/actions/runs/41852047701): ساخت staging APK در حال انجام؛ Artifact هنوز موجود نیست، پس لینک دانلود/تأیید APK NOT VERIFIED.
- اصلاح test-3 در این SHA: scrollUntilVisible قبل از pumpAndSettle و assertion اجرا می‌شود؛ Finder و assertion حفظ شده و تست تضعیف نشده است.
- PR #3052 هنگام ممیزی OPEN / DRAFT / UNMERGED؛ main تغییر نکرد؛ Vazirmatn و فیلدهای canonical Task حفظ؛ Release: BLOCKED — RELEASE: NO-GO.
- این snapshot فقط وضعیت runهای SHA ممیزی‌شده را ثبت می‌کند؛ commit مستندات SHA تازه‌ای می‌سازد و PASSهای قبلی را به SHA تازه منتقل نمی‌کند.

تصمیمات محصولی مصوب در این checkpoint تغییر نکردند؛ این ثبت فقط ثبات Vazirmatn، استقلال Reminder/Follow-up/Task due date و حفظ فیلدهای Task را یادآوری می‌کند.


## Module-Core-Logic v1.0 — live code crosswalk (۱۴۰۵/۰۸/۱۴ — 2026-11-05 02:38 Asia/Tehran)
**Status:** IN_PROGRESS / NOT VERIFIED as complete module acceptance.  
**Reviewed source SHA:** `4021c84ceb14faf4f6559379cf67dd94955bffe4`.  
**Source-text qualification:** the verbatim Module-Core-Logic v1.0 text previously emitted was not available in the retrieved conversation context. This entry records a source-backed crosswalk for the core invariants named in the execution request; it does not claim a line-by-line validation of unavailable wording and is not a new parallel module specification.

| Core invariant | Source-backed finding | Disposition |
|---|---|---|
| Task Due Date is independent from Reminder | `Task.dueDate` is a separate Task field; `TaskReminder.date` and reminder IDs are stored separately. Calendar projections/tests distinguish `task-due:` from `task-reminder-item:`. | IMPLEMENTED; exact-SHA source/tests support separation. |
| Follow-up timestamp source | `FollowUp.dateTime` is serialized to JSON and SQL `follow_ups.date_time`. `completedAt` is a getter alias to `dateTime`, not a second persisted Follow-up timestamp. | IMPLEMENTED; representation is aligned only if the module treats `dateTime` as canonical. |
| Legacy-field preservation | Task model/store/schema still retain and write `followUpEnabled`, `followUpDate`, and legacy `reminderDate`; FollowUp model/store/schema still retain `reminderDate` and `nextFollowUp`. | IMPLEMENTED for compatibility/preservation; retirement of active legacy schema/fields is NOT IMPLEMENTED. |
| Duplicate Reminder prevention | Delivery-state identity prevents re-delivery of an already delivered stable Reminder identity. However, `TaskStore.addTaskReminder` appends a new ID without an idempotency/deduplication key, and `FollowUpReminderDeliveryService.due` currently does not filter `TaskReminder.isEnabled == false`. | PARTIALLY IMPLEMENTED. Disabled reminders can enter the delivery candidate path; repeated add operations are not proven idempotent. No logic change made in this audit. |
| Stop Alarm cycle | `_stopAlarm` cancels only the active notification ID and closes the overlay; it does not complete or mutate the Task. Complete is a separate action. Snooze mutates only the selected Reminder ID, reschedules, then cancels the active notification. | IMPLEMENTED in source; focused test and file-backed evidence exist on the reviewed SHA. |
| Follow-up from Alarm | Alarm Overlay opens `FollowUpEntryPage(taskId: task.id, allowAddingReminder: false)`; the Follow-up is added to history only after explicit save. | IMPLEMENTED in source. |
| Alarm ID 42002 | `followUpReminderAlarmId = 42002` is the AndroidAlarmManager one-shot scheduler ID. Notification IDs are normally a stable-key hash; 42002 is only the hash-zero fallback in the notification service. | CLARIFICATION REQUIRED if the module calls 42002 the ID of every notification. The scheduler ID is fixed; per-notification IDs are not. |
| SQLite persistence and migration | G1 schema version is 8. File-backed persistence/Alarm Overlay close-reopen workflow passed on the reviewed SHA. Schema installation is transactional and the inspected additions are additive; legacy columns remain. | Persistence test PASS on this SHA; legacy-schema retirement/migration acceptance BLOCKED. |
| Real user DB / backup safety | No actual user database row/value inventory or verified backup/restore snapshot was inspected in this audit. | NOT VERIFIED; no destructive migration is authorized. |

**Required follow-up before module acceptance:** correct/test the disabled-reminder delivery filter and add idempotent Reminder creation protection under a separately authorized implementation task; decide the precise scope of legacy-field preservation versus eventual schema retirement; verify real DB contents and backup/rollback before any destructive migration.
## Uniform UI design tokens — owner directive (2026-11-05 09:56 Asia/Tehran — ۱۴۰۵/۰۸/۱۴)
**Status:** APPROVED — canonical visual token update. This later explicit owner instruction supersedes the earlier palette values recorded in historical UI references and style-lock snapshots; those historical records remain evidence, not the active token source.
| Token | Value | Usage |
|---|---|---|
| Primary purple | `#3F3D56` | Primary actions, active navigation and selected brand states |
| Header purple | `#2D2B42` | App/page headers and AppBar foreground contrast |
| Light background | `#F7F8FC` | Main light-theme canvas |
| Card background | `#FFFFFF` | Standard card surfaces |
| Card radius | `16px` | Shared card containers |
| Card shadow | black 4%, blur 10, offset (0,4) | Soft card elevation |
| Font | `Vazirmatn` | All app UI except the two exact owner-approved sacred Arabic phrases; no other font-family exception |
- Canonical implementation entry point: `lib/core/theme/arvin_theme.dart`; `ArvinColors` remains the semantic compatibility palette and maps shared primary/background/surface tokens to the new values.
- Shared Flutter `CardThemeData` and app-bar theme use the new light card/header tokens. Shared Home shell, navigation, radio/project selector and recurrence chip surfaces consume the central token aliases.
- Priority semantics stay unchanged: P1=high/red, P2=medium/blue, P3=low/amber, P4=none/neutral. User-facing labels remain Persian «اولویت ۱» … «اولویت ۴»; do not render literal English P1–P4 unless a later explicit UI decision authorizes it.
- Status chips retain their existing semantic states/colors; visual/selection order remains Center → Project → Category → Tags, with contextual icons and separate existing semantic accent colors; this order does not imply single-parent ownership. No entity/model or priority enum remapping is authorized.
- **Coverage status:** foundation implemented; exhaustive conversion of every custom BoxDecoration/card-like surface across all screens and physical visual acceptance remain IN_PROGRESS / NOT VERIFIED. Do not describe the entire app as uniformly migrated until the cross-screen inventory and visual tests pass.
- Governance unchanged: PR #3052 OPEN / DRAFT / UNMERGED; main untouched; no merge/release; BLOCKED — RELEASE: NO-GO.

### Target-surface card rollout update — 2026-11-05 10:03 Asia/Tehran — ۱۴۰۵/۰۸/۱۴
- The shared 16px card surface, white surface, centralized border and 4%/10px/4px shadow were applied to Task Details read-only/edit card wrappers, Task Editor reminder/checklist outer cards, Quick Capture cards/sheet canvas, and Calendar reminder cards. Task List card material already uses 16px radius and now inherits the new shared surface tokens through ArvinColors.
- This is a targeted pass over the four requested screen families, not proof that every decorative panel in every secondary screen has been migrated. Remaining custom panels and physical screenshot acceptance stay IN_PROGRESS / NOT VERIFIED.

 
## TaskHomeScreen — owner-approved final contract (2026-11-05 13:02 Asia/Tehran — ۱۴۰۵/۰۸/۱۴)
**Status:** APPROVED — canonical Home product decision. Full fourteen-point specification: `task_home_screen_spec.md`.
- Header RTL positions: hamburger/drawer right, centered Bismillah calligraphy + «آروین» + subtitle, general filter funnel left. No Home notification bell and no standalone header search icon.
- Independent search field immediately below the header; placeholder «جستجو در کارها...».
- One horizontally scrollable RTL row: Time → Center → Projects → Categories → Tags → Sort icon. The sort icon is independent and is not a sixth filter.
- Multi-select semantics: OR within each filter category; AND across different categories.
- Default sort key is Follow-up Date; undated Follow-ups remain last; priority and stable Task ID are deterministic tie-breakers. Past group retains its existing dedicated overdue ordering.
- Due Date alone classifies the groups Past, Today, Tomorrow, Future and Timeless. Follow-up Date sorts; Reminder Date triggers alarms only and is excluded from Home grouping/sorting.
- Dated group headers show dynamic Persian weekday + Jalali date; groups are collapsible and show a calendar icon and count badge.
- Task cards use a clean white surface, right-side circular completion control in RTL, Persian title, compact Center/Project/Category/Tag metadata and an optional real Follow-up badge.
- Purple Add FAB at bottom-right; five bottom tabs only: Home, Calendar, Notebook, Reports, More. «اقدام بعدی» is not a primary tab.
- No KPI/statistical dashboard and no standalone «کارهای من» Home tab/header.
- Existing tests/assertions are immutable under this execution request. Any test/analyzer result must be tied to the exact SHA.
- Implementation note: the two approved sacred phrases use the exact-text `AppFonts.familyForText` whitelist and Android's system serif/Naskh fallback; no bundled Naskh font asset is currently present. Physical glyph-level rendering remains NOT VERIFIED until device inspection.
- Governance unchanged: PR #3052 OPEN / DRAFT / UNMERGED; no main edits, merge or release; BLOCKED — RELEASE: NO-GO.


## مصوبه قطعی مالک محصول — فونت و استثنای خط نسخ — ۱۴۰۵/۰۸/۱۴ (2026-11-05)

- فونت پایه و اجباری تمام اجزا، متون، اعداد، دکمه‌ها، برچسب‌ها و سربرگ‌های اپلیکیشن **Vazirmatn** است؛ فقط دو عبارت مقدسِ بند بعد استثنا هستند.
- فقط دو عبارت «بسم‌الله الرحمن الرحیم» و «أُفَوِّضُ أَمْرِی إِلَى اللَّهِ» (یا نمایش بدون اعراب «افوض امری الی الله») مجازند با خط نسخ هنری رندر شوند.
- هیچ متن یا عنصر دیگری مجاز به استفاده از فونت/خط جایگزین نیست. استثنا فقط به محدوده همان دو عبارت محدود است و متن پیرامونی Vazirmatn می‌ماند.
- این تصمیم، پرسش قبلی درباره استثنای بسم‌الله را می‌بندد و برای هر دو عبارت مجوز صریح صادر می‌کند.

## Calendar UI/UX — owner-approved canonical contract — 2026-11-05 — ۱۴۰۵/۰۸/۱۴
**Status:** APPROVED — CANONICAL. Full fourteen-section specification: `docs/project-continuity/calendar_ui_ux_spec.md`.
- Header: sacred phrase «أُفَوِّضُ أَمْرِي إِلَى اللَّهِ» centered, replacing the Calendar title; search icon right; full Persian Today-date pill and «برو به تاریخ» picker adjacent at top-left. Help button removed.
- The full-date pill is a Today shortcut; the adjacent picker is a separate date-navigation action.
- Selected-date bar: bold prominent Jalali date centered; Gregorian date right; Hijri lunar date left.
- Four mutually exclusive view segments above the grid: «روزانه»، «هفتگی»، «ماهانه»، «سالانه»; default «هفتگی».
- Seven-column Saturday-to-Friday RTL calendar grid; each date cell shows bold primary Jalali date plus smaller Gregorian and Hijri lunar dates.
- Five content filters are strictly below the grid and above the agenda, in order: «همه»، «تقویم آروین»، «تقویم گوشی»، «یادآورها»، «انجام‌نشده».
- Agenda is scoped to the selected day and filtered by content category; Task/Event/Reminder cards must not overlap.
- Hijri adjustment options: +1 day, −1 day, Official Iranian Calendar Match.
- Architectural invariant: view modes are above the grid; content filters are below the grid. These are separate control groups.
- Details not specified by the owner approval remain unspecified; preserve existing behavior rather than inventing new rules. No runtime implementation is implied by this documentation decision.
- Existing calendar/provider/data/persistence contracts remain unchanged. PR #3052 OPEN / DRAFT / UNMERGED; main untouched; **BLOCKED — RELEASE: NO-GO**.


## مصوبه یکپارچه UI/UX سه‌صفحه‌ای — ۱۴۰۵/۰۸/۱۴ (2026-11-05)

| Decision | Status | Canonical reference / boundary |
|---|---|---|
| Home Screen: پنج فیلتر سریع RTL با منطق OR درون هر فیلتر و AND بین فیلترها؛ مرتب‌سازی مستقل و پیش‌فرض بر اساس Follow-up Date؛ پنج گروه زمانی بر اساس Due Date | APPROVED | `docs/project-continuity/task_home_screen_spec.md`; فقط presentation/sorting، بدون mutation داده. |
| Task Master-Detail: فرم واحد نمایش/ویرایش inline با ۱۱ بخش ثابت و حفظ موقعیت اسکرول | APPROVED | `docs/project-continuity/task_detail_ui_ux_spec.md`; قرارداد کامل در سند canonical. |
| Calendar: هدر سه‌ناحیه‌ای، عبارت مرکزی اعراب‌گذاری‌شده، نمایش سه‌گانه تاریخ، چهار حالت نمایش، پنج فیلتر محتوایی و معماری سه‌لایه تقویم | APPROVED | `docs/project-continuity/calendar_ui_ux_spec.md`; تنظیم قمری فقط بر تاریخ قمری نمایشی اثر دارد. |
| زبان طراحی مشترک سه صفحه | APPROVED | الهام از Microsoft To Do، کارت‌های سفید گوشه‌گرد، پس‌زمینه روشن، رنگ‌های معنایی، فارسی RTL و Vazirmatn؛ تنها دو عبارت قرآنی مصوب در ردیف تایپوگرافی مجاز به خط نسخ هستند. |

**حدود مصوبه:** این ثبت، تصمیم محصولی و مرجع UX است؛ مجوز تغییر کد اجرایی، تست، Golden Test، schema، Provider یا انتشار نیست. نگاشت «زمان اجرا» و assignment مسئول به داده canonical باید پیش از پیاده‌سازی ممیزی شود؛ تا اثبات منبع واقعی، NOT VERIFIED است. PR #3052 باید OPEN / DRAFT / UNMERGED بماند؛ main بدون تغییر؛ Release: BLOCKED — RELEASE: NO-GO.


## مجوز اجرایی تکمیلی مالک محصول — ۱۴۰۵/۰۸/۱۴ (2026-11-05)

- دستور تجمعی جدید مالک محصول، اجرای runtime code، migration و تست روی شاخه مجاز PR #3052 را صریحاً مجاز کرده است؛ محدودیت قدیمی «صرفاً مستندسازی / بدون runtime» برای این بسته اجرایی دیگر مانع کار نیست.
- قرارداد Task Template در `docs/project-continuity/TASK_TEMPLATE_DATA_CONTRACT.md` ثبت و در G1 v11 پیاده‌سازی شده است. تاریخ‌های اجرای قبلی، وضعیت تکمیل، Follow-up history و شناسه‌های Reminder به الگوی جدید منتقل نمی‌شوند؛ ساعت Reminder، تنظیم checklist، تعریف recurrence و People references حفظ می‌شوند.
- People فقط افراد مرتبط‌اند؛ مسئول مستقل در مدل canonical موجود اثبات نشده و همچنان NOT VERIFIED است. کارت مسئول نباید از Task.people نقش مسئول بسازد.
- فیلد canonical برای «زمان اجرا» در Task تأیید نشده است؛ کارت متادیتا باید «نامشخص» نشان دهد و از createdAt یا dueDate حدس نزند.
- فونت رسمی تمام اجزای رابط، متن‌ها، اعداد، دکمه‌ها و سربرگ‌ها Vazirmatn است. تنها دو عبارت «بسم‌الله الرحمن الرحیم» و «أُفَوِّضُ أَمْرِی إِلَى اللَّهِ» (یا نگارش UI بدون اعراب «افوض امری الی الله») مجازند با خط نسخ هنری رندر شوند؛ هیچ متن یا جزء دیگری استثنا نیست. این مصوبه صریح مالک محصول است.
- اجرای کد و تست روی شاخه مجاز انجام شده، اما تا اجرای تست‌ها و CI روی exact final SHA، وضعیت «پیاده‌سازی‌شده اما تأییدنشده» است. PR #3052 باید OPEN / DRAFT / UNMERGED بماند؛ main تغییر نمی‌کند؛ **BLOCKED — RELEASE: NO-GO**.


## تصمیم قطعی و جایگزین‌کننده قرارداد تایپوگرافی — ۱۴۰۵/۰۸/۱۴ (2026-11-05)
این تصمیم، تمام استثناها و تفسیرهای قبلی مربوط به فونت متنی عبارات مقدس، serif سیستم، Naskh fallback و Amiri را لغو می‌کند:
- تمام متن‌های UI، بدون استثنا، فقط با خانواده محلی Vazirmatn رندر می‌شوند؛ هیچ فونت متنی ثانویه، fallback متنی، فونت سیستمی یا خانواده دیگر مجاز نیست.
- «بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ» در مرکز هدر Home، بالای عنوان آروین، به‌صورت SVG اختصاصی وکتوری قرار می‌گیرد؛ عرض هدف موبایل ۱۸۰ تا ۲۳۰ پیکسل، مقیاس‌پذیر در تبلت، رنگ سرمه‌ای تیره برند، بدون سایه و پس‌زمینه سنگین، همراه semantics دسترس‌پذیری متنی.
- «وَأُفَوِّضُ أَمْرِي إِلَى اللَّهِ» در سربرگ تقویم نیز فقط به‌صورت SVG اختصاصی نسخ هنری/اصیل استفاده می‌شود؛ هیچ Text widget با فونت استثنایی برای آن باقی نمی‌ماند.
- هر دو SVG باید از pathهای برداری واقعی تشکیل شوند؛ SVG دارای عنصر <text> و متکی به فونت خارجی، تصویر raster جاسازی‌شده، یا تبدیل خودکار به‌عنوان وکتور اصیل پذیرفته نیست.
- مرجع تصویری خوشنویسی تأییدشده در سوابق قابل بازیابی این ممیزی یافت نشد. طراحی path نهایی که ادعای تطابق دقیق با مرجع کند، تا دریافت/دسترسی به همان تصویر **NOT VERIFIED** می‌ماند. این محدودیت مجوز جایگزینی با خوشنویسی حدسی نیست.
- پذیرش: تست ساختاری وجود دو SVG و semantics، آزمون حالت روشن/تاریک و اندازه‌های گوشی/تبلت، بررسی عدم overflow و افت فریم، سپس Build و Device Smoke روی یک SHA واحد.
- این قرارداد در اولویت بالاتر از هر ثبت قبلی است. Vazirmatn تنها فونت متنی محصول باقی می‌ماند.
- PR #3052 باید OPEN / DRAFT / UNMERGED بماند؛ main بدون تغییر؛ **BLOCKED — RELEASE: NO-GO** تا اعتبارسنجی بیلد پایدار و پذیرش مالک محصول.


## STD-GOV-AIPOS-v1.0 — 2026-11-05
- UI text everywhere uses Vazirmatn only. No Amiri, system serif, Naskh font, secondary family or text fallback is allowed.
- Bismillah in Home and Tafweez in Calendar are dedicated transparent SVG path artworks, navy #1A2B4C, not text widgets; each has one accessible semantic label and no duplicate screen-reader announcement.
- Exact approved reference images are required for final calligraphy approval. If unavailable, matching is NOT VERIFIED; do not claim a guessed design matches.
- Home taxonomy display order: Center > Project > Category > Task (display order only; not parent cardinality). The current global filter dimension order is Time → Center → Project → Category → Tag. Filter controls use checkboxes; selections within one dimension are OR, dimensions combine with AND. Time filter prioritizes Overdue.
- Calendar retains three separate layers: view-mode/navigation, date-grid selection/projection, and selected-date agenda/content projection. Persistence and source filters remain separate.
- PR #3052 remains OPEN/DRAFT/UNMERGED; main untouched; release NO-GO.


## Decision register additions / checkpoint — ۱۴۰۵/۰۸/۱۵ — ۱۰:۰۱ (Asia/Tehran) / 2026-11-06
| Decision | Status | Evidence / boundary |
|---|---|---|
| Product relationship graph: Center↔Project M2M; Project↔Category M2M; Task direct links optional; Task↔Tag M2M | APPROVED / IMPLEMENTATION IN PROGRESS | Owner-approved 2026-11-14 graph; UI ordering is separate from relationship cardinality. Canonical stores and consumers remain unverified. |
| Completed Follow-up report is selected only inside the comprehensive Report Filters sheet; no separate top-level button | APPROVED / IMPLEMENTED | Source: `lib/report_center_page.dart`; regression: `test/report_center_page_test.dart` verifies the standalone action is absent and the unified filter path works. Exact-SHA full acceptance remains tied to current CI. |
| Official UI font is Vazirmatn; the two owner-designated sacred phrases are SVG vectors and must not introduce a secondary font | APPROVED | Font policy is binding. SVG implementation status must be recorded only against actual SVG assets and rendering tests; do not infer it from approval. |
| Calendar architecture uses three local layers | APPROVED | Architecture decision only; implementation/acceptance remain separate statuses and must be backed by source plus exact-SHA tests. |
| Local-network P2P synchronization precedes cloud synchronization | APPROVED (direction) | Phase 1 local P2P; Phase 2 cloud. Pairing, cryptographic and conflict-resolution details remain unapproved until their security review and owner decision. |
| Quick Capture empty-title feedback remains compact inline error plus floating SnackBar | IMPLEMENTED | Source and the original visible-feedback widget assertions are present; no test weakening. Full Smoke gate remains incomplete. |

The governance vocabulary remains: PROPOSED, APPROVED, IN_PROGRESS, IMPLEMENTED, VERIFIED, BLOCKED, SUPERSEDED, REJECTED. These statuses are not interchangeable; implementation does not imply verification.


---

## ابلاغ Master و وضعیت اجرایی — ARVIN-DIR-1405/08/16-02-MASTER
**ثبت: ۱۴۰۵/۰۸/۱۶ | شاخه مجاز PR #3052**

- PRODUCT FIRST: نقص محصول در کد محصول رفع می‌شود؛ هیچ آزمونی حذف، Skip یا تضعیف نمی‌شود. اصلاح Finder فقط برای قرارداد واقعاً منسوخ و با حفظ پوشش رفتاری مجاز است.
- فونت یگانه رابط: **Vazirmatn**؛ بررسی `pubspec.yaml`، `lib/theme/app_fonts.dart` و `lib/theme/font_registry.dart` فقط همین خانواده را نشان می‌دهد.
- تم روشن فیروزه‌ای: Primary `#078B91`، Header `#066F75`، Soft `#DDF7F5`، Background `#F0FAF9`، Border `#D9ECEA`. رنگ‌های خطا/اولویت و وضعیت برای معنای وضعیت حفظ می‌شوند.
- SVG بسم‌الله با عرض نمایشی `210dp` حفظ شده؛ آزمون عرض ۲۱۰dp اضافه شده است.
- ترتیب فیلترهای Home: زمان ← مرکز ← پروژه ← دسته ← برچسب؛ مرتب‌سازی جدا و پس از پنج فیلتر است؛ Wrap راست‌به‌چپ و بدون پیمایش افقی.
- «پیگیری‌های انجام‌شده» فقط از بخش «نوع گزارش» در پنل فیلترها انتخاب می‌شود؛ دکمهٔ بالای صفحه وجود ندارد و آزمون آن را کنترل می‌کند.
- Calendar: محتوای سلول ماه درون سلول مقیاس می‌شود و هدف لمس حداقل ۴۸dp حفظ می‌شود؛ ارتفاع اضافهٔ نمای هفتگی کاهش یافته است.
- Task Editor و Quick Capture برای ۳۶۰/۳۹۰/۴۱۲dp، کیبورد باز/بسته و متن بزرگ پوشش آزمون دارند؛ کنترل‌های اولویت Quick Add حداقل ۴۸dp هستند.
- ایجاد مرکز/دسته/برچسب در Quick Capture دیگر کنترل متن موقت را پیش از پایان انیمیشن Sheet آزاد نمی‌کند؛ Sheetها قابل پیمایش‌اند.
- کامیت‌های کد/آزمون: `9de8f221`, `7125e828`, `895c7ad`, `21606a9`, `9946f15`, `4a64d50`, `4f65800`.
- Build روی SHA قبلی `21606a9f3050337d57c0ada2ca4c14c2febe907f` به‌علت توکن تعریف‌نشدهٔ `ArvinTheme.primarySoft` در Analyze/Visual و شاردها شکست کامپایل داشت؛ Follow-up Persistence run `42339727992` نیز به همان علت شکست خورد. توکن مرکزی در commit `4a64d50` تعریف شد؛ نتایج SHA قدیمی به SHA جدید منتقل نمی‌شوند.
- آخرین کد/آزمون پیش از این ثبت: `4f65800612bd0cce95448f39eee67d683e0e6504`. اجرای اختصاصی این SHA هنوز در فهرست GitHub ظاهر نشده؛ هیچ PASS برای آن ادعا نمی‌شود.
- فایل مستقل Master در پیوست‌های این گفتگو یا جست‌وجوی Library پیدا نشد؛ این یادداشت بر متن ابلاغ‌شده در گفتگو متکی است، نه بر ادعای مطالعهٔ فایل پیوست‌نشده.
- PR #3052 باید OPEN / DRAFT / UNMERGED بماند؛ `main` بدون تغییر؛ Merge و انتشار ممنوع. Device Smoke و پذیرش نصب واقعی هنوز مانع‌اند.
- **BLOCKED — RELEASE: NO-GO** تا Build، تمام شاردها، Provider، Persistence، Device Smoke و پذیرش گوشی واقعی روی یک SHA واحد PASS شوند.


## پیوست اصلاحیه Master — ۱۴۰۵/۰۸/۱۶

- کامیت تکمیلی محصول پس از ثبت قبلی: `f255dfdf9e25a600886c5ff07b990f20c3fa6475`.
- سطح خالی کارت‌های فیلتر و لهجهٔ سربرگ پنل فیلتر نیز به توکن فیروزه‌ای/سطح خنثی مشترک منتقل شد؛ رنگ‌های برند غیر فیروزه‌ای در کنترل‌های فیلتر باقی نماند.
- آخرین کد پیش از این به‌روزرسانی اسناد: `f255dfdf9e25a600886c5ff07b990f20c3fa6475`. نتیجهٔ CI این SHA تا لحظهٔ ثبت این پیوست هنوز قابل تأیید نیست؛ PASS از SHAهای قبلی به آن منتقل نمی‌شود.
- PR #3052 OPEN / DRAFT / UNMERGED؛ main بدون تغییر؛ بدون Merge/انتشار؛ **BLOCKED — RELEASE: NO-GO**.

## تصمیم بنیادین زمان کار / موعد — ARVIN-DIR-1405/08/16-02-MASTER
**وضعیت تصمیم: APPROVED | وضعیت پیاده‌سازی در checkpoint ثبت: NOT VERIFIED**

- تاریخ، ساعت و موعد ورودی تسک یک مفهوم واحد با عنوان «زمان کار / موعد» هستند؛ مقدار ذخیره‌شده همان Task.dueDate و تنها Deadline تسک است. فیلد موعد موازی یا تکراری در Quick Capture و Task Details مجاز نیست.
- Task با ساعت، در لحظه عبور از dueDate معوق می‌شود. Task تمام‌روز با پایان روز محلی انتخاب‌شده معوق می‌شود؛ زمان نیمه‌شب صرفاً شناسه روز است و نباید به‌عنوان ساعت نمایشی تلقی شود.
- ورود زمان در فرم‌های ثبت و ویرایش، یک جریان پیوسته است: تقویم شمسی ← تأیید تاریخ ← انتخاب‌گر ۲۴ساعته. لغو هر مرحله باید مقدار قبلی را بدون تغییر نگه دارد.
- کنار فیلد زمان کار، کنترل دایره‌ای ساعت نقش ضامن تمام‌روز/بدون ساعت را دارد. انتخاب آن مرحله ساعت را رد می‌کند؛ تغییر از تمام‌روز به زمان‌دار باید انتخاب ساعت معتبر داشته باشد.
- یادآور مستقل همچنان موجودیت جداگانه‌ای از Deadline است؛ زمان آن نباید با Task.dueDate یا تاریخچه FollowUp ادغام شود. فرم‌های یادآور نیز باید از همان جریان پیوسته تاریخ ← ساعت و کنترل تمام‌روز استفاده کنند.
- ویجت مشترک باید در Quick Capture، Task Editor/Task Details و فرم‌های یادآور استفاده شود. چیدمان Wrap و کم‌ارتفاع باید عرض‌های ۳۶۰، ۳۹۰ و ۴۱۲dp، صفحه‌کلید باز و مقیاس متن بزرگ را بدون RenderFlex overflow پشتیبانی کند.
- مدل موجود dueDate و allDay مبنای سازگاری داده است؛ هیچ فیلد ذخیره‌سازی موازی مانند deadline اضافه نشود. مهاجرت داده یا حذف فیلدهای legacy بدون ممیزی و پشتیبان‌گیری مجاز نیست.
- آزمون‌های لازم: توالی تاریخ/ساعت، لغو مرحله دوم، تمام‌روز، تبدیل تمام‌روز به زمان‌دار، مرز پایان روز محلی، Overdue، حفظ Reminder مستقل، حفظ داده و ماتریس اندازه/IME. هیچ تست یا assertion حذف، Skip یا تضعیف نمی‌شود.
- این تصمیم، قرارداد محصول را تعیین می‌کند و به‌تنهایی به معنی پیاده‌سازی یا پذیرش نیست. وضعیت اجرایی باید فقط با commit و CI روی SHA دقیق به IMPLEMENTED / VERIFIED ارتقا یابد.

## اصلاحیهٔ تعاملی زمان کار و یادآور — ۱۴۰۵/۰۸/۱۶
**تصمیم مالک: APPROVED | پیاده‌سازی: INCOMPLETE / NOT VERIFIED**

- در دیالوگ ساعت گرد، گزینهٔ قابل مشاهدهٔ «بدون ساعت» باید داخل همان دیالوگ باشد؛ انتخاب آن نتیجهٔ صریح All-Day برگرداند، نه ساعت ساختگی ۰۰:۰۰. لغو دیالوگ یا تقویم مقدار قبلی را تغییر نمی‌دهد.
- مسیر مشترک هر ورودی زمان‌دار: تقویم شمسی → تأیید روز → دیالوگ ساعت گرد. انتخاب «بدون ساعت» در دیالوگ ساعت، همان روز را با پرچم All-Day ذخیره می‌کند.
- Deadline تسک فقط Task.dueDate به‌همراه Task.allDay است؛ برای موعد ساعت‌دار، گذشتن از لحظهٔ انتخابی Overdue است؛ برای All-Day، پایان روز محلی ایران مرز Overdue است. کار تکمیل‌شده هرگز در گروه معوق قرار نمی‌گیرد.
- Reminder از Deadline مستقل می‌ماند. TaskReminder.isAllDay موجود است و باید در UI یادآورهای مستقل استفاده شود. برای legacy Task.reminderDate پرچم مستقل All-Day در مدل فعلی وجود ندارد؛ تا تعریف/مهاجرت سازگار و آزمون زمان اعلان، مقدار یا ساعت پیش‌فرض ساختگی به آن تحمیل نشود.
- رنگ‌های تعاملی مصوب در کد فعلی: Primary #078B91، Header #066F75، Soft #DDF7F5، Background #F0FAF9، Border #D9ECEA؛ فونت Vazirmatn. وکتورهای خوشنویسی برند نباید بازطراحی یا جایگزین شوند.
- فیلترهای پنج‌گانه با ترتیب RTL زمان، مرکز، پروژه، دسته، برچسب؛ OR در هر گروه و AND بین گروه‌ها. «گذشته» حفظ می‌شود.
- وقتی FollowUp.waitingForResponse روشن است، شخص/اشخاص به همان FollowUp متصل می‌شوند؛ گزارش اشخاص فقط از پیگیری‌های فعالِ منتظر پاسخ و شناسه‌های همان FollowUp استفاده می‌کند.

## تکمیل کنترل زمان مشترک — ۱۴۰۵/۰۸/۱۶
- دیالوگ ساعت گرد یک نتیجهٔ نوع‌دار دارد: انتخاب ساعت واقعی، انتخاب صریح «بدون ساعت»، یا لغو (null). «بدون ساعت» دیگر با ۰۰:۰۰ یا لغو اشتباه گرفته نمی‌شود.
- در فرم Task Details، انتخاب موعد پیوسته است: تقویم شمسی → دیالوگ ساعت گرد؛ «بدون ساعت» داخل همان دیالوگ قرار دارد. مقدار قبلی در صورت لغو هر مرحله حفظ می‌شود.
- یادآورهای مستقل TaskReminder نیز با همان جریان تاریخ → ساعت و گزینهٔ داخلی «بدون ساعت» تنظیم می‌شوند؛ ذخیرهٔ All-Day با TaskReminder.isAllDay انجام می‌شود و اعلان تمام‌روز طبق قرارداد planner در ساعت ۰۹:۰۰ محلی زمان‌بندی می‌شود.
- Quick Capture برای موعد سفارشی از همان انتخاب صریح All-Day استفاده می‌کند و Task.allDay را ثبت می‌کند.
- سازگاری ساعت‌های صرفاً زمان‌محور (پشتیبان‌گیری/فیلتر گزارش) از طریق wrapper قبلی حفظ شده است.
- شکاف باقیمانده: legacy Task.reminderDate و FollowUp.reminderDate هنوز پرچم All-Day مستقل ندارند؛ این دو نباید با ساعت ساختگی یا حدس تغییر داده شوند. جریان و قرارداد مهاجرت آن‌ها هنوز تکمیل نشده است.
- آزمون‌های جدید برای نتیجهٔ All-Day دیالوگ و ذخیرهٔ موعد تمام‌روز در Task Details و Quick Capture افزوده شدند؛ حذف/Skip/کاهش آزمون انجام نشد.
- پیاده‌سازی: aec5dcc61b86ed15a8666cfb7a4b0e73a8e3e6b8، اصلاح سازگاری: 26e635265593a10afc43759c6457220ccb8f084a.
- این تغییرات هنوز Build/Calendar/Device Smoke روی HEAD فعلی را نگذرانده‌اند؛ **BLOCKED — RELEASE: NO-GO**.

## یادآور پیگیری تمام‌روز — تکمیل جریان مستقل، ۱۴۰۵/۰۸/۱۶
- میانبر «افزودن یادآور» در فرم ثبت پیگیری اکنون یک کنترل واحد دارد: تقویم شمسی → دیالوگ ساعت گرد → انتخاب ساعت یا «بدون ساعت» داخل دیالوگ.
- انتخاب All-Day با TaskReminder.isAllDay ذخیره می‌شود؛ تاریخ در مدل بدون ساعت ساختگی نگهداری می‌شود و planner زمان اعلان تمام‌روز را ساعت ۰۹:۰۰ محلی قرار می‌دهد.
- TaskStore.addTaskReminder پارامتر اختیاری isAllDay دارد؛ فراخوانی‌های قدیمی بدون تغییر رفتار قبلی باقی می‌مانند.
- برای یادآور تمام‌روز، اعتبارسنجی آینده‌بودن بر مبنای زمان اعلان ۰۹:۰۰ انجام می‌شود.
- آزمون موجود به قرارداد کنترل واحد به‌روزرسانی و آزمون ذخیره All-Day اضافه شد؛ تستی حذف یا Skip نشده است.
- کد: d969728523d402a72647f608e635dd1c42ed54ab. CI و اجرای دستگاه برای این تغییر هنوز در انتظارند.

## اصلاحات پذیرش رابط و رنگ — ۱۴۰۵/۰۸/۱۶
- پنج فیلتر تعاملی زمان/مرکز/پروژه/دسته/برچسب از توکن اصلی فیروزه‌ای یکسان استفاده می‌کنند؛ رنگ‌های خطا/وضعیت مستقل و معنایی باقی می‌مانند.
- نوار انتخاب روز Calendar از رنگ بنفش قدیمی به سطح فیروزه‌ای مصوب DDF7F5 متصل است.
- SVG خوشنویسی تفویض Calendar در تم روشن رنگ برند اصلی #1A2B4C را حفظ می‌کند؛ تم تاریک از onSurface استفاده می‌کند. فایل/مسیر SVG تغییر نکرده است.
- مرتب‌سازی Home پس از پنج فیلتر و در سمت چپ نوار (پایان ترتیب RTL) قرار می‌گیرد.
- ارتفاع ماهانه Calendar با حفظ حداقل ۴۸dp برای هر ردیف، برای ماه شش‌ردیفه در محدودهٔ ۲۸۸ تا ۳۲۰dp قراردادگذاری شد؛ محدودیت قبلی کمتر از ۲۸۰dp با حداقل شش ردیف ۴۸dp ناسازگار بود.
- آزمون Home Quick Capture اکنون در نمای واقعی ۳۹۰×۸۴۴ اجرا می‌شود و پیش از لمس، دکمه را قابل‌مشاهده می‌کند؛ assertion ذخیره و حفظ تاریخچه تغییر نکرده است.
- این تغییرات آزمون را Skip یا حذف نمی‌کنند؛ انتظارهای رنگی قدیمی به پالت مصوب به‌روزرسانی شده‌اند.


## اصلاحیه قرارداد All-Day یادآورهای legacy و همسان‌سازی Selectorها — ۱۴۰۵/۰۸/۱۶
**تصمیم اجرایی:** انتخاب «بدون ساعت» برای فیلدهای قدیمی Task و FollowUp باید وضعیت صریح All-Day را نگه دارد؛ نیمه‌شب به‌تنهایی نشانه All-Day نیست.
- مدل Task اکنون فیلد مستقل `reminderAllDay` دارد و مدل FollowUp نیز `reminderAllDay` دارد. هر دو در JSON ذخیره/بازیابی می‌شوند؛ کلید فقط وقتی تاریخ یادآور وجود دارد نوشته می‌شود.
- مهاجرت legacy `Task.reminderDate`، مقدار صریح `reminderAllDay` را به `TaskReminder.isAllDay` منتقل می‌کند. ساعت ۰۰:۰۰ از روی حدس All-Day نمی‌شود.
- ویرایش یادآور قدیمی Task از جریان تقویم شمسی → ساعت گرد استفاده می‌کند و «بدون ساعت» داخل دیالوگ ساعت انتخاب می‌شود.
- ویرایش FollowUp قدیمی نیز کنترل یادآور مستقل خود را دارد؛ انتخاب All-Day با `FollowUp.reminderAllDay` ذخیره می‌شود. Repository، ویرایش Task و projection گزارش این وضعیت را حفظ می‌کنند.
- سلکتورهای مرکز/پروژه/دسته از Sheet مشترک Home با انتخاب تک‌گزینه‌ای و گزینه ایجاد مورد جدید استفاده می‌کنند؛ برچسب از همان Sheet با انتخاب چندگانه و امکان افزودن استفاده می‌کند. رنگ، شکل pill و Wrap RTL با فیلترهای Home هم‌راستا شده‌اند.
- فیلترهای پنج‌گانه Home از راست به چپ به ترتیب زمان، مرکز، پروژه، دسته، برچسب نمایش داده می‌شوند؛ آزمون ترتیب بصری نیز حفظ شده است.
- تست‌های مهاجرت Task، JSON مربوط به FollowUp، ویرایش All-Day در Task و FollowUp و تعامل Selectorها افزوده/به‌روزرسانی شده‌اند؛ تستی حذف یا Skip نشده است.
- این اصلاحیه جایگزین یادداشت‌های قدیمی این سند دربارهٔ نبود پرچم All-Day در فیلدهای legacy می‌شود. وضعیت پذیرش همچنان فقط با CI روی SHA نهایی و تست گوشی ارتقا می‌یابد.


## Owner-approved Focus / My Day contract — 2026-11-08
| Decision | Status | Basis / boundary |
|---|---|---|
| Separate System Today from manually curated “کارهای برگزیده امروز” (Focus / My Day) | APPROVED | System Today is derived from local dueDate (today + overdue open work); Focus is explicit local-day membership and expires at the next local day. A Task may be both. See `ARVIN_FOCUS_MY_DAY_HOME_UX_CONTRACT_2026-11-08.md`. |
| Focus membership through both Task swipe directions | APPROVED | Independent left/right settings; toggle current local-day membership through canonical Task persistence; preserve all existing actions and unrelated Task fields. |
| Home filter menu, card and five-filter/header redesign | APPROVED | Exact wording/order, compact RTL five-filter row, OR within each dimension / AND across dimensions, 48dp targets, simplified cards and Detail-only card navigation are defined in the 2026-11-08 contract. |
| Home visual/system baseline in the 2026-11-08 cumulative directive | APPROVED | Vazirmatn, two SVG sacred phrases, #3A86EF and nine-color palette, three calendar layers, Quick Capture/date-time/All-Day and Person consistency; detailed acceptance is in the linked contract. |

**Implementation status:** APPROVED does not mean IMPLEMENTED or VERIFIED. At the audited baseline SHA `2eb76c3e0d20e0330bda7793a10944f37feb02c5`, no Focus model field/action was found in the focused source inspection. Exact-SHA tests, staging artifact and physical SM-A528B/DS acceptance are still required. PR #3052 remains OPEN / DRAFT / UNMERGED; release remains BLOCKED — RELEASE: NO-GO.

## Final owner-approved Home, funnel, Task-card, Person, and Follow-up decisions — 2026-11-08

**Status:** APPROVED PRODUCT CONTRACT. Implementation and acceptance remain separate and must be evidenced on the exact candidate SHA.

| Decision | Status | Binding product rule |
|---|---|---|
| General Home funnel | APPROVED | Keep the global funnel icon separate at the physical upper-left. Its menu contains exactly 13 items in this order: امروز؛ کارهای برگزیده امروز؛ فاقد زمان؛ بایگانی؛ سطل زباله؛ پیگیری‌دار؛ بدون پیگیری؛ انجام‌شده؛ انجام‌نشده؛ فوری-مهم؛ غیرفوری-مهم؛ فوری-غیرمهم؛ غیرفوری-غیرمهم. |
| Five quick filters | APPROVED | Preserve one RTL row: زمان، مرکز، پروژه، دسته، برچسب. No «همه» chip; no horizontal scrolling; minimum 48dp. Keep sort separate. |
| Follow-up-bearing Task | APPROVED | «پیگیری‌دار» means at least one persisted historical Follow-up record linked to the Task. «بدون پیگیری» is the inverse. Task due date, TaskReminder, legacy flags, future Next Follow-up, and an enabled toggle do not count as a Follow-up record. |
| Filter logic | APPROVED | OR within one selected dimension; AND across dimensions. Inline-created values are persisted and immediately selected. Active-count badges belong to filter controls, not Task cards. |
| Follow-up date filters | APPROVED | Home and Reports expose امروز، دیروز, and محدودهٔ تاریخی دلخواه. Filter by the Follow-up record's canonical historical timestamp (FollowUp.dateTime); never substitute Task due date or Reminder date. |
| Home Task-card badge removal | APPROVED | Remove decorative status/follow-up badges and redundant metadata from Home cards. Retain title, category, compact Eisenhower priority dot, centered bold task date, and conditional current-day Focus marker. Do not restore textual Center/Project/Tag previews. |
| Task Details summary badges | APPROVED | Remove the redundant status/follow-up badge from the top summary area. Keep canonical status and priority in the main Task identity section; this is removal of duplication, not removal of Task state. |
| Unified Person Entity | APPROVED | One canonical Person directory with stable IDs. Follow-up links store canonical Person IDs (FollowUp.personIds); selecting/creating a Person from «منتظر پیگیری دیگران» links that ID. Reports Person filtering covers linked Tasks and Follow-up records. A related Person is not automatically an assignee; require a real canonical assignment relation. |
| Follow-up Hero card | APPROVED | Task Details prominently shows the latest historical Follow-up: action/title, note/result, actual record timestamp, applicable «در انتظار پاسخ» state, and elapsed time calculated from FollowUp.dateTime. Empty state: «هنوز پیگیری ثبت نشده است». Keep the newest-first historical timeline. No future scheduling inside Follow-up. |
| Protected Home visual detail | APPROVED | Preserve the separate upper-left funnel icon and the line/detail at the upper-right corner of the approved visual reference. Do not remove or redesign either. |
| Implementation conformance | REQUIRED | All screens, filter predicates, data relations, and reports must match the approved contracts exactly. No parallel models/stores and no screen-specific semantic divergence. No test deletion, skipping, weakening, bypass, or artificial permissiveness. |

### Canonical boundaries and precedence

- The 13-item funnel is distinct from the five quick-filter row. The funnel does not replace the quick filters; sort is not a sixth filter.
- Follow-up records are historical only. Future reminders belong to independent TaskReminder records. Follow-up history, Task due date, recurrence, and Reminder schedules remain independent.
- Person identity is canonical and shared across Task, Follow-up, and Reports. Do not infer a Task assignee from a general related-person link.
- The Follow-up Hero card is a projection of the latest persisted Follow-up record, not a separate data store or a future-action scheduler.
- Where older Home specifications show a different filter list, card badges, or metadata previews, this 2026-11-08 owner-approved contract supersedes those older descriptions for the Home redesign. Historical text remains for audit context, not as the active implementation target.

### Documentation-only change and GitHub governance

This registration changes documentation only. No application source, Task/Person/Follow-up model, database schema, migration, test file, workflow, APK, or release configuration is authorized or changed by this record.

- Repository: mobinpda-lab/Arvin-clean
- Authorized branch only: fix/recovery-calendar-device-smoke-2026-10-31
- PR #3052 must remain **OPEN / DRAFT / UNMERGED** and **BLOCKED**.
- main must remain untouched. No merge, Ready-for-Review transition, publication, or release.
- No tests may be deleted, skipped, weakened, bypassed, or relaxed to simulate acceptance.
- This approval is a product specification, not an implementation or test PASS.
- Release remains **BLOCKED — RELEASE: NO-GO**.



## SVG asset ownership clarification — 2026-11-08

This clarification resolves an asset-to-screen attribution error and does not introduce a new visual placement decision:

- **Home header:** `assets/images/branding/bismillah.svg` — «بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ», displayed with the product name «آروین» in the approved Home header composition.
- **Calendar screen:** `assets/images/branding/tafweez.svg` — «وَأُفَوِّضُ أَمْرِي إِلَى اللَّهِ». This vector belongs to the Calendar section, not the Home header.
- Do not swap, duplicate, or cross-assign these two artworks. Do not infer or prescribe any new exact placement, alignment, size, or positioning for the Calendar vector without an approved visual reference.
- Preserve all other previously approved Home, Calendar, typography, and product decisions. This is a documentation-only correction, not evidence of an application implementation.

## کارهای برگزیدهٔ امروز و یکپارچگی فیلترهای پیگیری — 2026-11-08

- «امروزِ تقویمی» و «کارهای برگزیدهٔ امروز» دو مفهوم مستقل‌اند. امروز تقویمی بر اساس موعد canonical و تاریخ محلی دستگاه است؛ انتخاب تمرکزی امروز فقط با اقدام صریح کاربر ایجاد/برداشته می‌شود و باید پایدار بماند.
- موعد امروز، انتخاب خودکار برای فهرست تمرکزی ایجاد نمی‌کند. isFavorite نیز جایگزین انتخاب روزانه نیست.
- در حالت «پیگیری‌دار»، فیلتر زمان باید روی FollowUpRecord.completedAt (timestamp canonical رکورد) اعمال شود، نه Task.dueDate.
- فیلترهای پنج‌گانه در تمام سطوح مرور مرتبط باید قرارداد مشترک داشته باشند: زمان، مرکز، پروژه، دسته، برچسب؛ OR داخل هر بُعد و AND بین ابعاد؛ استفادهٔ مجدد از ReusableMultiSelectFilterBottomSheet.
- Task، FollowUpRecord و Person از نظر داده، شمارش و نمایش مستقل می‌مانند. فیلتر رکوردی نباید Task تکراری بسازد؛ شمارش کار بر پایهٔ شناسهٔ یکتای Task است؛ شخص از persons و personIds canonical resolve می‌شود.
- سلسله‌مراتب مرکز > پروژه > دسته > کار حفظ می‌شود. مالکیت tafweez.svg فقط برای تقویم است.
- ممیزی SHA `c4444930d1b8053d2081ad3ccd35b40cd0190888` و شکاف‌های احرازشده در `docs/project-continuity/ARVIN_TODAY_FOCUS_AND_FOLLOW_UP_FILTER_CONTRACT_2026-11-08.md` ثبت شده است. این ثبت تصمیم‌ها به معنی پیاده‌سازی یا قبولی آزمون نیست.



## Persian Teal brand system — 2026-11-09
- **APPROVED:** Persian Teal (#0F766E) is the default brand accent, with a deeper teal header. The accent system must remain multicolor: time/brand teal, reminder amber, project violet, category blue and tag green.
- Eisenhower priority semantics remain four distinct colors: P1 red, P2 orange/amber, P3 blue, P4 neutral gray. Navigation destinations keep independent icon colors.
- The app continues to use Vazirmatn globally. Card surfaces remain matte with transparent surface tint and a subtle 0.8dp border.
- Existing saved legacy blue selections are no longer a supported palette entry; unsupported stored selections fall back to the new Persian Teal default through the existing theme preference loader.
- This entry records the initial theme-token implementation only. Global filter rollout, Task Details layout, Quick Capture redesign, reminder-source audit, and full CI recovery remain separate acceptance gates.


# REV7.2 Owner Decision Register Addendum — 2026-11-10

## ARVIN-DEC-2026-11-10-001 — Task Details always-editable auto-save

- Product Approval: APPROVED.
- Decision authority: Mobin, Product Owner & Product Director, explicit REV7.2 directive.
- Decision: remove the independent edit form and standalone Edit Mode; keep Task Details continuously editable; automatically persist each permitted field change through the existing TaskStore/Repository path; serialize/coordinate writes; do not expose partially committed state; confirmed changes must survive navigation away; do not introduce a parallel model or store. Adding a Follow-up and completing a Task remain independent operations.
- Implementation: PARTIAL. The reviewed Task Details source has immediate title save, queued Task mutation, field-specific persistence, reminder persistence and checklist persistence paths. This does not establish that every permitted field is covered or that every navigation/interrupt path is durable.
- Verification: PARTIAL. Build 42763952581 is historical on SHA b789343c9699ca440d043d71d47db3dcdfafa57c (79 failed test executions). Current Build 42795405617 on SHA 9846f10850031c63964fdc81ae0ab1cdb3028517 has 78 distinct failed test labels. The earlier claim that missing task-detail-inline-edit-toggle was a failure is incorrect: test/task_detail_master_screen_test.dart explicitly asserts that this key is absent (findsNothing). Current Task Details/Follow-up/checklist failures are listed in audit/TEST_INVENTORY.md. Full auto-save acceptance remains NOT VERIFIED.
- Source evidence: lib/task_detail_page.dart; lib/services/task_store.dart; test/task_detail_master_screen_test.dart; exact SHA b789343c9699ca440d043d71d47db3dcdfafa57c.
- This decision supersedes any earlier independent-edit-mode direction. Historical records remain retained.

## Active source-of-truth and status contract

- Product Approval values: APPROVED / SUPERSEDED.
- Implementation values: IMPLEMENTED / PARTIAL / MISSING / BLOCKED.
- Verification values: VERIFIED / PARTIAL / NOT VERIFIED.
- Historical statuses in older register rows remain as historical vocabulary and are not silently rewritten. New REV7.2 entries use the three-axis contract above.
- Reminder product requirement: a four-state Reminder model is required by the owner brief. The four state names and transition semantics are not defined by the inspected TaskReminder model; do not infer them. Product Approval applies to the requirement, not to any invented state mapping.

## Design authority snapshot

- Active Brand Primary: Blue #4169A1, supported by lib/core/theme/arvin_theme.dart at b789343c9699ca440d043d71d47db3dcdfafa57c.
- Historical Persian Teal #008080 remains in the secondary accent palette; it is not the current brand primary. Historical #3A86EF remains a historical design reference and is not promoted to primary.
- The existing code's primaryGlow/brandGlow is #404169A1. This differs from the historical sample shadow value discussed in earlier governance; record the discrepancy rather than silently changing tokens.


## REV8 evidence reconciliation — 2026-11-10

- No new product decision is introduced by REV8. ARVIN-DEC-2026-11-10-001 remains APPROVED.
- Auto-Save implementation remains PARTIAL; current exact-head Build has Task Details, Follow-up and checklist failures. Do not reinterpret the missing Edit Mode key as a failure: the relevant test expects it to be absent.
- Current Build 42795405617 on SHA 9846f10850031c63964fdc81ae0ab1cdb3028517 has 78 unique failing test labels, not the historical 79 on b789.
- Active brand primary remains Blue #4169A1 under the latest explicit owner direction. Persian Teal and #3A86EF entries remain historical records; no historical entry is deleted.
- Four-state Reminder remains a product requirement, but state names/transitions are not defined by the inspected model. Do not infer them; request explicit Mobin definition before implementation.
- Full evidence: audit/SHA_RECONCILIATION.md, audit/TEST_INVENTORY.md and audit/CONFLICT_REGISTER.md.


## WAVE 4 REV8 — reaffirmed and newly recorded decisions (2026-11-10)

- **SQL-ONLY remains FINAL / CANONICAL:** SQL is the sole permanent source of truth for all product entities, relations, histories and operational states. JSON is limited to Backup, Import/Export, transfer and temporary payload boundaries.
- Recurrence rules, Occurrences and per-Occurrence checklist state are separate relational owners; they must not be collapsed into a Task JSON envelope.
- Project order is durable and represented by a relational ordinal.
- Unknown Project fields must be preserved during migration and ordinary Project updates; an ID match alone never establishes content parity.
- No legacy source may be physically retired before all owner-defined parity, round-trip, backup/restore, rollback, independent-test and Mobin-acceptance gates pass.
- **Reminder four-state contract remains DECISION REQUIRED.** Names, transitions, terminal behavior, snooze and re-enable semantics must not be guessed.


---

## REV9 decision ledger addendum — 2026-11-10

| ID | Decision / rule | Status | Authority and reconciliation |
|---|---|---|---|
| REV9-001 | REV9 is the active unified product, design and governance charter. | APPROVED | Latest owner-supplied REV9; supersedes REV8 as active master while REV8 is retained as archive. |
| REV9-002 | SQL is the sole durable product-data source of truth; JSON is limited to backup, import/export, transfer and temporary payloads. | APPROVED | REV9 §26–28; preserve prior matching SQL-only decisions. |
| REV9-003 | Brand primary is REV9 Primary Blue #4169A1; semantic colors must not replace brand primary; old teal-primary direction is superseded where conflicting. | APPROVED | REV9 §33; do not erase the historical teal decision. |
| REV9-004 | Final UI font: Vazirmatn vs VazirHarf. | NEEDS OWNER DECISION | REV9 §32 explicitly reopens this conflict. Issue #2974 / PR #2918 / #2975 / #2932 contain earlier Vazirmatn approval records; retain them as HISTORICAL/SUPERSEDED for current resolution, do not silently choose. |
| REV9-005 | Minimum interactive hit target 48dp × 48dp across current and future modules. | APPROVED | REV9 §31; 40dp historical controls are implementation gaps, not compliant evidence. |
| REV9-006 | Five Follow-up completion loops (person roles, Waiting For/Next Action, Staleness, Resolution Note/Proof, Quick Export). | PROPOSAL | REV9 §11; requires audit and explicit approval before implementation. |
| REV9-007 | Commitment as a central domain concept/new model. | PROPOSAL | REV9 §4 explicitly does not authorize a new table/model. Inspect existing SQL schema first. |
| REV9-008 | Five product evolution waves 0–4. | PRODUCT SCOPE | REV9 §42; preserve REV8 engineering execution waves separately as historical/engineering sequencing. |
| REV9-009 | Exact four-state Reminder machine/transitions. | NEEDS OWNER DECISION | REV9 §12; no inferred states or transitions. |
| REV9-010 | Product and technical status must remain separate (Decision / Implementation / Verification). | APPROVED | REV9 §40; no implementation/verification claims from product approval alone. |

The full REV9 clauses remain in `MASTER_GOVERNANCE.md`; prior decisions and supersession history remain in this file.


## COMMAND 07-A.2.34 — typography decision resolution (2026-11-13)

The Product Owner's explicit command issued 2026-11-13 resolves REV9-004 without deleting the historical REV9 ambiguity record:
- **Decision: APPROVED — Vazirmatn is the sole official and default Arvin product font.**
- **System Default** is an optional user preference only; it is not a second branded font.
- VazirHarf is not an authorized official font. Preserve source/provenance and historical assets as evidence; do not register or package it as the active product font.
- Required weights: 300, 400, 500, 600, 700.
- A centralized Theme owns typography. Acceptance still requires light/dark, RTL, Persian/Latin mixed text, half-space, digits, Jalali dates, small-screen, preference persistence, PDF embedding/rendering and APK asset/hash verification.
- This decision supersedes the unresolved status in REV9-004 for current implementation. It does not retroactively convert historical font evidence into current-SHA acceptance.


---

## REV10 owner-authorized decision reconciliation — 2026-11-13

| ID | Decision | Status | Supersession / implementation boundary |
|---|---|---|---|
| REV10-001 | Latest explicit Product Owner decisions outrank REV9 and older operational documents. | APPROVED | REV9 remains a verbatim archive; REV10 is the active master. |
| REV10-002 | Arvin is Local-First / SQL-Only with one canonical durable database. | APPROVED | Preserve valid REV9 SQL-only requirements; no parallel permanent JSON or database. |
| REV10-003 | Single-parent Center→Project and Project→Category ownership. | SUPERSEDED — 2026-11-14 | Replaced by ARVIN-DEC-2026-11-14-CENTER-PROJECT-CATEGORY-M2M; preserve this row as historical decision evidence only. |
| REV10-004 | Task Center, Project and Category links are each 0..1; Tags are 0..N. | APPROVED | Do not force Task project/category links to NOT NULL; enforce cross-parent consistency at SQL level. |
| REV10-005 | Entity Management Center manages Center, Project, Category, Tag and Person coherently. | APPROVED | Distinct entity tables and identities remain separate; all durable operations use canonical SQL services. |
| REV10-006 | Global filter order is Time, Center, Project, Category, Tag. | APPROVED | SUPERSEDES the older four-dimension Home filter contract and any Branch-as-fifth-filter instruction. |
| REV10-007 | Task Details is single-column with Center → Project → Category → Tag ordering and direct Auto-Save. | APPROVED | Independent Edit Mode remains retired; no silent save failures or lost concurrent writes. |
| REV10-008 | Person selection must be a real Person entity and persisted SQL relationship. | APPROVED | Static display text is not evidence of a persisted relationship. |
| REV10-009 | Equivalent activities across Centers need stable shared identity and independent execution records. | APPROVED | Task title alone is not a stable identity; do not merge Task execution state. |
| REV10-010 | Templates support selected hierarchy scope and independent Deep Clone. | APPROVED | New IDs, fresh unchecked checklists, no copied execution history or reused Follow-up/Reminder IDs. |
| REV10-011 | D01–D05 are independent SQLite migration/recovery acceptance gates. | APPROVED | A snapshot or JSON copy does not substitute for physical SQLite backup/restore or injected rollback/recovery. |
| REV10-012 | Regression fixes must preserve valid tests and classify root cause. | APPROVED | No deleting, skipping, bypassing or weakening valid tests to obtain green CI. |
| REV10-013 | Vazirmatn is the sole official/default Arvin font; System Default is optional. | APPROVED | SUPERSEDES REV9-004's NEEDS OWNER DECISION and prior VazirHarf-as-official-font directions; preserve history/assets as historical evidence. |
| REV10-014 | Continuous development is authorized within the stated autonomy boundary. | APPROVED | Ordinary implementation, tests, controlled migrations, commits and PRs allowed; merge/release/deployment and irreversible operations remain restricted. |
| REV10-015 | Acceptance is Single SHA and requires exact checkout/workflow/job/artifact evidence. | APPROVED | No historical PASS transfers to a later SHA. |
| REV10-016 | Main merge, release and deployment are not authorized. | APPROVED | Development PRs remain unmerged unless Mobin later explicitly authorizes promotion. |

### REV10 unresolved decisions — do not infer
- Template relative-date behavior must be checked against the canonical Option A decision record before clone implementation.
- Entity-specific permanent-delete, duplicate merge and archival dependency policies require evidence or explicit owner resolution.
- Person-role cardinality and role semantics beyond real Person relationships remain unresolved where no approved record exists.
- Shared activity identity lifecycle/equivalence and report denominator definitions must be documented before implementation/reporting.
- Category normalization, Persian/Arabic character equivalence and Project reassignment after Template instantiation remain unresolved.
- Ambiguous legacy relationships must be preserved as exceptions, not guessed.

REV10 approval does not imply implementation or verification. Exact-SHA source, test and workflow evidence remain mandatory.

## 2026-11-14 — M2M implementation and historical test coverage clarification

The approved cardinalities remain: Center↔Project M2M; Project↔Category M2M; Task→Center/Project/Category independently optional 0..1; Task↔Tag M2M. Single-parent mandatory ownership and parent-mutation assertions are superseded, not copied into the new model. Their valid safety intent is preserved through junction uniqueness, cross-path Task guards, endpoint deletion restrictions, relationship-only unlinking and migration parity tests. This clarification does not declare implementation or acceptance complete; all tests and gates require exact-SHA evidence.


## ONE PATH CONSOLIDATION — decision status (2026-11-17)

No product decision in REV10 is changed by this consolidation checkpoint. The approved Center↔Project and Project↔Category many-to-many relationships, optional Task→Center/Project/Category links, Task↔Tag, shared activity identity, independent Center execution, and cross-Center reporting remain the target contract.

Implementation acceptance remains separate from decision approval. The live Main schema is v7; the v19/v20 candidate chain is not yet integrated or accepted on the Main-based delivery branch. No production migration may run until the complete v7→v19→v20 dependency chain, data parity, rollback/retry, file-backed fixtures, and Backup/Restore gates are proven.

The canonical delivery candidate is PR #3495. NIRA remains separate and must not become an Arvin runtime dependency.


---

## OWNER DIRECTION — COMMAND 60-R.1 design-token preservation — 2026-11-19 / ۲۸ آبان ۱۴۰۵

The Product Owner explicitly instructed that the ArvinColors changes already made in the COMMAND 60-R UI candidate be preserved. The current candidate values are:
- Primary: `#078B91`
- Primary dark / header: `#066F75`
- Primary soft: `#DDF7F5`
- Background: `#F0FAF9`
- Border: `#D9ECEA`
- Dark primary: `#78D4D0`
- Dark surface: `#1D2B2F`

These values supersede the older indigo color literals as the preservation target for the pending Design System integration. Keep `ArvinColors` as the sole color-token authority; do not create a second palette. This owner direction does not mean PR #3548 is accepted: its exact-head Build failed all six test shards and its Home Device Smoke failed. Port and validate the approved token values through canonical PR #3495 without discarding existing product behavior.

The current design-token candidate covers spacing, radii, motion, touch targets and typography. A central Components token layer and a full cross-page audit remain incomplete.

The existing Settings font-size preference is retained as-is: it is persisted by `AppSettingsService` and applied through the root `MediaQuery.textScaler`. Do not remove, reset or rebuild it as a parallel setting.


---

## 2026-11-23 — Backup protection policy review — PROPOSED / NEEDS PRODUCT OWNER APPROVAL

| Field | Value |
|---|---|
| Status | PROPOSED — NEEDS EXPLICIT APPROVAL FROM MOBIN; NOT AN APPROVED PRODUCT DECISION |
| Observed implementation | Plaintext backup is the default; encryption is an explicit per-backup opt-in |
| Proposed policy scope | Portable local Backup/Restore; this entry does not authorize a change to the current behavior |
| Decision owner | Mobin — Product Owner |
| Review trigger | Before changing the default, enforcing encryption, or changing restore compatibility |

**Observed behavior:** `BackupPage.encryptBackup` defaults to `false`. When encryption is enabled, the UI requires a non-empty passphrase and matching confirmation. `ArvinBackupService` writes the existing plaintext v1 document when no passphrase is supplied and wraps the same document in the versioned authenticated-encryption envelope when a passphrase is explicitly supplied.

**Security implications:** plaintext backup files contain user data without confidentiality protection. They must be treated as sensitive files and stored/shared accordingly. Optional encryption uses the current Argon2id + AES-256-GCM envelope; loss of the passphrase makes that encrypted backup unrecoverable. Arvin does not store the passphrase.

**Compatibility and Restore:** the current decoder accepts legacy/plaintext v1 documents and encrypted envelopes when the correct passphrase is supplied. This proposal does not convert existing files, change the v1 document format, force encryption, or remove plaintext restore. Any future mandatory-encryption proposal must separately specify handling of existing plaintext files, old app versions, forgotten passphrases, restore UX, and recovery/support paths.

**Approval boundary:** this is a record of observed implementation plus a proposal for owner review. It must not be cited as Mobin's approval. Until an explicit owner decision is recorded, preserve the current plaintext-default / optional-encryption behavior and its compatibility tests.

**Review criteria:** owner choice of default, threat model and sensitivity warning, passphrase-loss recovery expectations, backward/forward restore compatibility, migration of existing files, and exact-SHA Backup/Restore evidence.


## Final owner decision reconciliation — 2026-11-27
- Last reviewed: 1405/09/06 — 2026-11-27 (Asia/Tehran). Reviewed base SHA: 5c8530d53632cffad778baf436d0e35c5eed08dc. Main SHA: 45e4202b03a434459e4c021a04efa7e8396359db.
- Product status: NOT ACCEPTED. Release: NO-GO.
- Binding newest decisions: Home has five dimensions in exact order Time, Center, Project, Category, Tag; OR within each dimension and AND between dimensions. PR #3622's four-filter behavior is superseded.
- Primary Blue remains #4169A1. PR #3567's #078B91 cannot replace the Primary token.
- Current database target is v7→v9. Historical v19/v20 branches are evidence only and must not be imported blindly.
- Reminder is independent of Due Date and must expose Stop, Follow-up, Snooze and Complete. Issue #3646 remains NOT ACCEPTED until all four behaviors and device restrictions are verified.
- Blockers: migration source-stage proof, unknown/NULL preservation, M2M runtime integration, independent Backup/Restore, Home Center UI, Reminder window, Calendar and PDF acceptance.
- Historical sources: #3384/#3463 migration chain; #3567/#3569 design and Home proposals; #3622 four-filter proposal; #3613/#3616/#3620/#3625/#3633/#3634/#3639 data safety chain.
- Next: apply owner contracts to source/tests without guessing unresolved Reminder platform semantics; preserve every legacy field until a safe migration is accepted.


## Home implementation checkpoint — 2026-11-27
- Last reviewed: 1405/09/06 (2026-11-27). Reviewed base SHA: a05c74496f390038afb424e4cf7d53b4427ba648. Product status: NOT ACCEPTED; Release: NO-GO.
- Implemented on the canonical branch: Home's five filter cards in owner order Time→Center→Project→Category→Tag; horizontal RTL scrolling; CenterStore-backed Center catalog; multi-select Center filter with OR semantics; unassigned Center option; active filter chips and clear behavior.
- Cross-dimension filtering remains AND-combined in Home.visible. Center is filtered against Task.centerId; this does not create another storage source.
- Remaining contract gap: Project and Category pickers are still single-select. The full OR-within-each-dimension contract is not yet implemented for all dimensions.
- Verification pending: widget test added/updated, but no Arvin Build run was associated with exact SHA a05c744... at last poll. Run 45915055641 is only Zero Dollar Environment Smoke and remains PENDING.
- Blockers: v7→v9 migration and real DB parity; CenterStore startup/device acceptance; Project/Category multi-select; Reminder #3646; full CI and Device Smoke.
- Historical conflicts remain resolved in favor of owner: #3622 four-filter is superseded; #3567 teal is not Primary. No semantic contract was silently changed.


## FINAL-UNIFICATION LIVE SNAPSHOT — 2026-11-27

**Snapshot source SHA:** `c76c9023d3959ec344bfd693e4f3b62685329eee` (before the subsequent audit-document-only commits).  
**Main:** `45e4202b03a434459e4c021a04efa7e8396359db` — read-only.  
**Canonical route:** PR #3495, OPEN / DRAFT / UNMERGED; branch `recovery-02/main-based-integration`; audit-document update parent `8f86407272a32a46b252ce8b53c21c3caff6a5f3`. At snapshot source SHA, PR had 698 commits, 356 changed files, 86,650 additions and 2,634 deletions; 698 ahead / 0 behind.

**Product baseline:** REV10 + latest owner directive; Flutter package `1.0.1+2`; Main schema v7; canonical branch schema v9; Primary Blue `#4169A1`; Vazirmatn; Home dimensions Time / Center / Project / Category / Tag; OR within dimension, AND across dimensions; Center↔Project and Project↔Category M2M.

**Exact-SHA evidence on snapshot source SHA only:**
- Governance Validation `45915411571`: SUCCESS.
- Flutter Analyze, Debug APK and Release APK jobs: SUCCESS.
- Device Smoke `45915411489`: SUCCESS, 7/7 lanes.
- Follow-up File Persistence `45915411504`: SUCCESS.
- Build `45915411506`: overall IN_PROGRESS at inspection; six test shards FAILED, 1,140 passed / 32 failed; trace JSONL evidence job still running.
- COMMAND 20-E `45915411562`: IN_PROGRESS; storage-persistence passed, complete-evidence pending.

Shard totals: test-0 272/6 failed; test-1 173/4; test-2 199/5; test-3 128/4; test-4 153/7; test-5 215/6. Observed failure families: Home/Center initialization timeouts, Backup/Restore timeouts, `Reentrant call to runAsync() denied`, RTL swipe `pumpAndSettle timed out`, and passphrase expected `memory-only-secret` but actual null. These failures have not yet been root-cause-resolved; no tests were weakened or removed.

Issue #3646 / COMMAND 97-R remains OPEN / NOT ACCEPTED. Stop, Follow-up, Snooze and Complete semantics are defined in the Issue, but the dedicated four-action UI and device acceptance are not proven.

**Acceptance:** NOT ACCEPTED. **Release:** NO-GO. These results are tied to the stated source SHA and do not transfer to later commits. The following audit-document commits do not constitute a product fix or acceptance. Main remains unchanged; no merge, release, deployment, branch deletion, PR closure, force push or production-data migration was performed.


## REV10.1 — Owner-approved Task Details and Floating Reminder UX decisions (2026-11-29)

**Decision source:** `ARVIN-MASTER-CHARTER-REV10.1-UX-ADDENDUM`, explicitly supplied by Product Owner in the 2026-11-29 continuation.  
**Scope:** Task Details composition and the Floating Reminder presentation/actions only. REV10 remains the parent charter; unrelated REV10 decisions are not replaced.

### Approved product decisions
- Task Details is one coordinated composition: Single-Column Focus Detail View (structure) + Actionable Linear List / Action Rows (field interactions) + Contextual Quick Presets (field-specific quick actions). These are not parallel pages.
- Each field action changes only its own semantic value. Custom selection remains available. Due Date, Reminder, Recurrence and Follow-up remain independent.
- Existing canonical Task/Reminder/Follow-up stores and services remain the only persistence owners. No parallel model, store, repository, service, scheduler or database.
- Floating Reminder visual layout follows the owner's supplied reference, styled with Arvin tokens, RTL and Vazirmatn. It displays the same Task and active Reminder identity and project information only when real project data exists.
- Exactly four ordered actions: Stop Alarm, Follow-up, Snooze, Complete.
- Stop affects only current alarm audio; Follow-up opens the canonical Add Follow-up flow; Snooze reschedules the same Reminder without duplication; Complete completes the same Task through the canonical Task path. Persistence success must precede success UI.
- Android restrictions must be respected. If a true full-screen/overlay surface is unavailable, use the supported notification entry route and document the limitation rather than claiming universal overlay support.

### Implementation and verification status at the time of registration
- Task Details source exists at `lib/task_detail_page.dart` and contains canonical Follow-up history/reminder display, but the inspected source contains no Quick Preset implementation. Full three-pattern acceptance is **NOT VERIFIED**.
- The current reminder notification service at `lib/follow_up_reminder_notification_service.dart` posts a high-importance notification with Task ID payload. The delivery projection is in `lib/services/follow_up_reminder_delivery_service.dart`. Issue #3646 records that no dedicated four-action floating/full-screen UI or validated overlay flow was found in its latest source audit. Floating Reminder is **NOT IMPLEMENTED / NOT ACCEPTED** pending fresh source and device proof.
- No Android device acceptance for these new requirements is claimed.

### Governance
- This addendum does not approve Main modification, merge, release, deployment, destructive data operations or history rewrite.
- Product decision approval is not implementation or verification. Keep all three statuses separate.


## 2026-12-03 — implementation reconciliation (no semantic change)

The approved REV10 Home contract remains five independent dimensions in this exact RTL order: Time → Center → Project → Category → Tags; OR among selections within a dimension and AND across dimensions. This checkpoint does not change the product decision.

A live source audit at candidate `cd90754f81bece22ed9e95a70368fe5f63e09ee7` corrects stale supporting reports: `lib/main.dart` contains all five filter cards, Center selection/search/active chips/clear behavior, “بدون مرکز”, and Center filtering in the actual visible Task projection. The current Home widget test includes Center+Tag OR/AND behavior, Center search, clear and no-Center scenarios. Exact-SHA acceptance is still pending; implementation presence is not acceptance.

The separate `HomeGroupingService` source also returns five time groups (overdue, today, tomorrow, future, no_date). The older 2026-11-19 statement that it merges Tomorrow into Future is superseded as a current-source claim. Do not change runtime code to match stale documentation.
