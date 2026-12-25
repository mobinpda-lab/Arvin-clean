import 'package:flutter/material.dart';

import 'arvin_colors.dart';

import 'models/goal_project.dart';
import 'models/center.dart' as domain;
import 'models/recurrence.dart';
import 'models/task.dart';
import 'services/iran_clock.dart';
import 'services/persian_date_formatter.dart';
import 'services/quick_capture_service.dart';
import 'services/task_project_assignment_service.dart';
import 'widgets/arvin_roll_box.dart';
import 'widgets/arvin_date_time_picker.dart';
import 'widgets/persian_date_picker.dart';

/// Compact Persian quick-capture surface backed by the canonical parser.
///
/// This widget owns no persistence. When [onCaptured] is supplied, every
/// canonical [Task] is handed to the caller for persistence and the dialog
/// remains open for the next entry. Without it, the legacy single-capture
/// behavior is preserved and the task is returned through Navigator.pop.
class QuickCaptureDialog extends StatefulWidget {
  const QuickCaptureDialog({
    super.key,
    this.service = const QuickCaptureService(),
    this.idFactory,
    this.now,
    this.onCaptured,
    this.onFullForm,
    this.projects = const <ProjectPlan>[],
    this.initialProjectId,
    this.centers = const <domain.Center>[],
    this.initialCenterId,
    this.onProjectChanged,
    this.knownCategories = const <String>[],
    this.knownTags = const <String>[],
    this.onCreateCategory,
    this.onCreateTag,
    this.onCreateProject,
  });

  final QuickCaptureService service;
  final String Function()? idFactory;
  final DateTime Function()? now;
  final Future<void> Function(Task task)? onCaptured;
  final Future<bool> Function(Task draft)? onFullForm;
  final List<ProjectPlan> projects;
  final String? initialProjectId;
  final List<domain.Center> centers;
  final String? initialCenterId;
  final ValueChanged<String?>? onProjectChanged;
  final List<String> knownCategories;
  final List<String> knownTags;
  final Future<String?> Function(String name)? onCreateCategory;
  final Future<String?> Function(String name)? onCreateTag;

  /// Canonical Project creation; no Quick Capture-owned persistence.
  final Future<String?> Function(String title)? onCreateProject;

  @override
  State<QuickCaptureDialog> createState() => _QuickCaptureDialogState();
}

class _QuickCaptureDialogState extends State<QuickCaptureDialog> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _titleFocus = FocusNode();
  String? _error;
  bool _backHandling = false;
  bool _saving = false;
  DateTime? _dueDate;
  bool _dueAllDay = false;
  DateTime? _reminderDate;
  bool _reminderAllDay = false;
  bool _reminderFollowsDueTime = true;
  bool _checklistEnabled = false;
  final List<String> _checklistItems = <String>[];
  RecurrenceRule? _recurrence;
  final TextEditingController _recurrenceIntervalController =
      TextEditingController(text: '1');
  String? _projectId;
  String? _centerId;
  late List<domain.Center> _knownCenters;
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _tagsController = TextEditingController();
  final List<String> _selectedTags = <String>[];
  late List<ProjectPlan> _knownProjects;
  late List<String> _knownCategories;
  late List<String> _knownTags;

  @override
  void initState() {
    super.initState();
    _projectId = widget.initialProjectId;
    _centerId = widget.initialCenterId;
    _knownCenters = List<domain.Center>.of(widget.centers);
    _knownCategories = List<String>.of(widget.knownCategories);
    _knownTags = List<String>.of(widget.knownTags);
    _knownProjects = List<ProjectPlan>.of(widget.projects);
  }

  Future<void> _handleBack() async {
    if (_backHandling || !mounted) return;
    _backHandling = true;
    try {
      final primaryFocus = FocusManager.instance.primaryFocus;
      if (primaryFocus != null) {
        primaryFocus.unfocus();
        return;
      }
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } finally {
      _backHandling = false;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _titleFocus.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    _tagsController.dispose();
    _recurrenceIntervalController.dispose();
    super.dispose();
  }

  void _syncAutomaticReminder() {
    if (!_reminderFollowsDueTime) return;
    if (_dueDate == null || _dueAllDay) {
      // An all-day due date has no real clock time to copy into an alarm.
      _reminderDate = null;
      _reminderAllDay = false;
    } else {
      _reminderDate = _dueDate;
      _reminderAllDay = false;
    }
  }

  void _setDueDate(DateTime? value, {bool allDay = false}) {
    setState(() {
      _dueDate = value;
      _dueAllDay = value != null && allDay;
      _syncAutomaticReminder();
    });
  }

  Task? _buildDraft() {
    final createdAt = widget.now?.call() ?? DateTime.now();
    final task = widget.service.capture(
      _controller.text,
      id: widget.idFactory?.call() ?? createdAt.microsecondsSinceEpoch.toString(),
      createdAt: createdAt,
    );
    if (task == null) return null;
    task.description = _descriptionController.text.trim();
    task.centerId = _centerId;
    _syncAutomaticReminder();
    task.dueDate = _dueDate;
    task.allDay = _dueDate != null && _dueAllDay;
    task.reminderDate = null;
    task.taskReminders = _reminderDate == null
        ? <TaskReminder>[]
        : <TaskReminder>[
            TaskReminder(
              id: 'quick-capture-reminder-${task.id}',
              title: 'یادآور',
              date: _reminderDate!,
              isAllDay: _reminderAllDay,
              sequence: 1,
            ),
          ];
    task.nextReminderSequence = _reminderDate == null ? 1 : 2;
    task.recurrence = _recurrence;
    task.checklistEnabled = _checklistEnabled;
    task.checklist = List<String>.of(_checklistItems);
    final category = _categoryController.text.trim();
    task.category = category.isEmpty ? null : category;
    final manualTags = _tagsController.text
        .split(RegExp(r'[,،#\\s]+'))
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toSet();
    task.tags = {...task.tags, ..._selectedTags, ...manualTags}.toList(growable: false);
    return task;
  }

  Future<String?> _addChecklistItem() async {
    var enteredItem = '';
    final item = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('مورد چک‌لیست'),
        content: TextField(
          key: const ValueKey('quick-capture-checklist-item-input'),
          autofocus: true,
          textInputAction: TextInputAction.done,
          onChanged: (value) => enteredItem = value,
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value.trim()),
          decoration: const InputDecoration(
            hintText: 'مثلاً تماس با فروشنده',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('لغو'),
          ),
          FilledButton(
            key: const ValueKey('quick-capture-checklist-item-save'),
            onPressed: () => Navigator.of(dialogContext).pop(enteredItem.trim()),
            child: const Text('افزودن'),
          ),
        ],
      ),
    );
    final normalized = item?.trim();
    if (!mounted || normalized == null || normalized.isEmpty) return null;
    setState(() {
      _checklistItems.add('[ ] $normalized');
      _checklistEnabled = true;
    });
    return normalized;
  }

  Future<void> _submit() async {
    if (_saving) return;
    final task = _buildDraft();
    if (task == null) {
      setState(() => _error = 'عنوان برای ثبت کافی است');
      return;
    }
    final onCaptured = widget.onCaptured;
    if (onCaptured == null) {
      Navigator.of(context).pop(task);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      widget.onProjectChanged?.call(_projectId);
      await onCaptured(task);
      if (!mounted) return;
      _controller.clear();
      _descriptionController.clear();
      setState(() => _saving = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) FocusScope.of(context).requestFocus(_titleFocus);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'ثبت انجام نشد؛ متن و انتخاب‌ها حفظ شدند';
      });
    }  }


  Future<void> _openFullForm() async {
    if (_saving) return;
    final draft = _buildDraft();
    if (draft == null) {
      setState(() => _error = 'عنوان برای ادامه کافی است');
      return;
    }
    final onFullForm = widget.onFullForm;
    if (onFullForm == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      widget.onProjectChanged?.call(_projectId);
      final saved = await onFullForm(draft);
      if (!mounted) return;
      if (saved) {
        _controller.clear();
        _descriptionController.clear();
      }
      setState(() => _saving = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'باز کردن فرم کامل انجام نشد؛ متن و انتخاب‌ها حفظ شدند';
      });
    }
  }

  String _dateLabel(DateTime? value, {bool hasTime = true}) {
    if (value == null) return 'بدون موعد';
    return hasTime
        ? const PersianDateFormatter().formatDateTime(value)
        : const PersianDateFormatter().formatDateLabel(value);
  }

  DateTime _now() => widget.now?.call() ?? IranClock.now();

  DateTime _dateTimeShortcut(String shortcut) {
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);
    if (shortcut == 'today-later') {
      return DateTime(today.year, today.month, today.day, 17);
    }
    if (shortcut == 'tomorrow') {
      return DateTime(today.year, today.month, today.day + 1, 9);
    }
    if (shortcut == 'next-week') {
      final daysUntilSaturday =
          (DateTime.saturday - today.weekday + DateTime.daysPerWeek) %
              DateTime.daysPerWeek;
      final daysToNextWeek = daysUntilSaturday == 0 ? 7 : daysUntilSaturday;
      return DateTime(today.year, today.month, today.day + daysToNextWeek, 9);
    }
    throw ArgumentError.value(shortcut, 'shortcut');
  }

  String _dateTimeShortcutLabel(String shortcut) {
    final value = _dateTimeShortcut(shortcut);
    final label = switch (shortcut) {
      'today-later' => 'امروز بعداً',
      'tomorrow' => 'فردا',
      'next-week' => 'هفته آینده',
      _ => throw ArgumentError.value(shortcut, 'shortcut'),
    };
    return '$label (${const PersianDateFormatter().formatTime(value.hour, value.minute)})'
        ' • ${const PersianDateFormatter().formatDateLabel(value)}';
  }

  Future<ArvinDateTimeSelection?> _pickCustomDue() {
    final initial = _dueDate ?? _now();
    return showArvinDateTimePicker(
      context: context,
      initialDate: initial,
      firstDate: ArvinPersianDateLimits.firstDate,
      lastDate: ArvinPersianDateLimits.lastDate,
      initialTime: TimeOfDay.fromDateTime(initial),
      initialHasTime: _dueDate != null && !_dueAllDay,
      helpText: 'انتخاب موعد کار',
      timeHelpText: 'زمان انجام کار',
    );
  }

  Future<ArvinDateTimeSelection?> _pickCustomReminder() {
    final initial = _reminderDate ?? _dueDate ?? _now();
    return showArvinDateTimePicker(
      context: context,
      initialDate: initial,
      firstDate: ArvinPersianDateLimits.firstDate,
      lastDate: ArvinPersianDateLimits.lastDate,
      initialTime: TimeOfDay.fromDateTime(initial),
      initialHasTime: _reminderDate != null && !_reminderAllDay,
      helpText: 'انتخاب زمان یادآور',
      timeHelpText: 'زمان یادآوری',
    );
  }

  Future<RecurrenceRule?> _pickCustomRecurrence() async {
    final controller = TextEditingController(text: _recurrence?.interval.toString() ?? '1');
    var frequency = _recurrence?.frequency ?? RecurrenceFrequency.daily;
    try {
      return await showDialog<RecurrenceRule>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('تکرار سفارشی'),
          content: Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StatefulBuilder(
                  builder: (context, setDialogState) => ArvinRollBox<RecurrenceFrequency>(
                    key: const ValueKey('quick-capture-custom-recurrence-frequency'),
                    label: 'واحد تکرار',
                    valueLabel: switch (frequency) {
                      RecurrenceFrequency.minutes => 'دقیقه',
                      RecurrenceFrequency.hours => 'ساعت',
                      RecurrenceFrequency.daily => 'روز',
                      RecurrenceFrequency.weekly => 'هفته',
                      RecurrenceFrequency.monthly => 'ماه',
                      RecurrenceFrequency.yearly => 'سال',
                      RecurrenceFrequency.oncePerDay => 'روز',
                    },
                    icon: Icons.repeat_rounded,
                    color: ArvinColors.primary,
                    items: const [
                      ArvinRollItem(value: RecurrenceFrequency.minutes, label: 'دقیقه', icon: Icons.schedule_rounded),
                      ArvinRollItem(value: RecurrenceFrequency.hours, label: 'ساعت', icon: Icons.access_time_rounded),
                      ArvinRollItem(value: RecurrenceFrequency.daily, label: 'روز', icon: Icons.today_outlined),
                      ArvinRollItem(value: RecurrenceFrequency.weekly, label: 'هفته', icon: Icons.view_week_outlined),
                      ArvinRollItem(value: RecurrenceFrequency.monthly, label: 'ماه', icon: Icons.calendar_month_outlined),
                      ArvinRollItem(value: RecurrenceFrequency.yearly, label: 'سال', icon: Icons.event_repeat_outlined),
                    ],
                    onSelected: (value) {
                      if (value != null) setDialogState(() => frequency = value);
                    },
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'تعداد', hintText: 'مثلاً ۵'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('لغو')),
            FilledButton(
              onPressed: () {
                final interval = int.tryParse(controller.text.trim());
                if (interval == null || interval < 1) return;
                Navigator.pop(dialogContext, RecurrenceRule(frequency: frequency, interval: interval));
              },
              child: const Text('ثبت'),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  String _recurrenceLabel() {
    if (_recurrence == null) return 'تکرار';
    final unit = switch (_recurrence!.frequency) {
      RecurrenceFrequency.daily => 'روز',
      RecurrenceFrequency.weekly => 'هفته',
      RecurrenceFrequency.monthly => 'ماه',
      RecurrenceFrequency.yearly => 'سال',
      RecurrenceFrequency.oncePerDay => 'روز',
      RecurrenceFrequency.minutes => 'دقیقه',
      RecurrenceFrequency.hours => 'ساعت',
    };
    final formatter = const PersianDateFormatter();
    final interval = formatter.toPersianDigits(_recurrence!.interval.toString());
    return 'هر $interval $unit';
  }
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleBack();
      },
      child: KeyedSubtree(
        key: const ValueKey('quick-capture-dialog'),
        child: _buildContent(context),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 10, 16, bottomInset + 12),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ArvinColors.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'ثبت سریع کار',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: ArvinColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('quick-capture-input'),
                controller: _controller,
                focusNode: _titleFocus,
                autofocus: true,
                enabled: !_saving,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'عنوان',
                  hintText: 'عنوان کار را وارد کنید',
                  helperText: 'عنوان برای ثبت کافی است',
                  errorText: _error,
                  filled: true,
                  fillColor: ArvinColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: ArvinColors.border),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (widget.onCaptured == null)
                TextField(
                  key: const ValueKey('quick-capture-description'),
                controller: _descriptionController,
                enabled: !_saving,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'توضیحات (اختیاری)',
                  filled: true,
                  fillColor: ArvinColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
              if (widget.onCaptured == null) const SizedBox(height: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ArvinRollBox<String>(
                    key: const ValueKey('quick-capture-center-rollbox'),
                    label: 'مرکز',
                    valueLabel: _centerId == null
                        ? 'مرکز'
                        : (_knownCenters
                                .where((center) => center.id == _centerId)
                                .isEmpty
                            ? 'مرکز'
                            : _knownCenters
                                .singleWhere((center) => center.id == _centerId)
                                .name),
                    icon: Icons.business_outlined,
                    color: ArvinColors.primary,
                    emptyLabel: 'بدون مرکز',
                    items: _knownCenters
                        .where((center) =>
                            !center.isArchived || center.id == _centerId)
                        .map((center) => ArvinRollItem<String>(
                              value: center.id,
                              label: center.isArchived
                                  ? '${center.name} (بایگانی‌شده)'
                                  : center.name,
                              icon: Icons.business_outlined,
                              color: center.isArchived
                                  ? ArvinColors.textSecondary
                                  : ArvinColors.primary,
                            ))
                        .toList(),
                    onSelected: (value) {
                      final selectedProject = _knownProjects.where(
                        (project) => project.id == _projectId,
                      );
                      final invalidatesProject = value != null &&
                          selectedProject.isNotEmpty &&
                          !selectedProject.single.centerIds.contains(value);
                      setState(() {
                        _centerId = value;
                        if (invalidatesProject) _projectId = null;
                      });
                      if (invalidatesProject) {
                        widget.onProjectChanged?.call(null);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: ArvinRollBox<String>(
                    key: const ValueKey('quick-capture-project-rollbox'),
                    label: 'پروژه',
                    valueLabel: _projectId == null                        ? 'پروژه'
                        : _knownProjects
                                .where((project) => project.id == _projectId)
                                .map((project) => project.title)
                                .isEmpty
                            ? 'پروژه'
                            : _knownProjects
                                .where((project) => project.id == _projectId)
                                .map((project) => project.title)
                                .first,
                    icon: Icons.folder_outlined,
                    color: ArvinColors.project,
                    emptyLabel: 'بدون پروژه',
                    createLabel: 'ایجاد جدید',
                    items: _knownProjects
                        .where((project) =>
                            (!project.isArchived || project.id == _projectId) &&
                            (_centerId == null ||
                                project.centerIds.contains(_centerId) ||
                                project.id == _projectId))
                        .map(
                          (project) => ArvinRollItem<String>(
                            value: project.id,
                            label: project.isArchived
                                ? '${project.title} (بایگانی‌شده)'
                                : project.title,
                            icon: Icons.folder_outlined,
                            color: project.isArchived
                                ? ArvinColors.textSecondary
                                : ArvinColors.project,
                          ),
                        )
                        .toList(),
                    onSelected: (value) => setState(() {
                      _projectId = value;
                    }),
                    onCreate: () async {
                      var draftName = '';
                      final value = await showModalBottomSheet<String>(
                        context: context,
                        isScrollControlled: true,
                        builder: (ctx) => Padding(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            16,
                            16,
                            16 + MediaQuery.viewInsetsOf(ctx).bottom,
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('پروژه جدید'),
                                TextField(
                                  autofocus: false,
                                  onChanged: (text) => draftName = text,
                                  decoration: const InputDecoration(labelText: 'نام پروژه'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(ctx, draftName.trim()),
                                  child: const Text('افزودن'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                      if (value == null || value.isEmpty) return null;
                      final createProject = widget.onCreateProject;
                      final createdId = createProject != null
                          ? await createProject(value)
                          : await TaskProjectAssignmentService()
                              .createProject(title: value)
                              .then((project) => project.id);
                      if (!mounted || createdId == null) return createdId;
                      final existing = _knownProjects
                          .where((project) => project.id == createdId)
                          .toList(growable: false);
                      if (existing.isEmpty) {
                        final refreshed =
                            await TaskProjectAssignmentService().loadProjects();
                        _knownProjects = List<ProjectPlan>.of(refreshed);
                      }
                      setState(() => _projectId = createdId);
                      return createdId;
                    },
                  ),),
                      const SizedBox(width: 8),
                      Expanded(child: ArvinRollBox<String>(
                    label: 'دسته',
                    valueLabel: _categoryController.text.trim().isEmpty ? 'دسته' : _categoryController.text.trim(),
                    icon: Icons.grid_view_rounded,
                    color: ArvinColors.tag,
                    emptyLabel: 'بدون دسته',
                    items: _knownCategories.map((v) => v.trim()).where((v) => v.isNotEmpty).map((v) => ArvinRollItem<String>(
                      value: v, label: v, icon: Icons.grid_view_rounded, color: ArvinColors.tag,
                    )).toList(),
                    onSelected: (v) => setState(() => _categoryController.text = v ?? ''),
                    onCreate: () async {
                      final controller = TextEditingController();
                      final value = await showModalBottomSheet<String>(
                        context: context, isScrollControlled: true,
                        builder: (ctx) => Padding(
                          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(ctx).bottom),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            const Text('دسته جدید'),
                            TextField(controller: controller, autofocus: true, decoration: const InputDecoration(labelText: 'نام')),
                            FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('افزودن')),
                          ]),
                        ),
                      );
                      controller.dispose();
                      if (value == null || value.isEmpty) return null;
                      final created = await widget.onCreateCategory?.call(value) ?? value;
                      if (!mounted) return created;
                      setState(() {
                        _categoryController.text = created;
                        if (!_knownCategories.contains(created)) _knownCategories.add(created);
                      });
                      return created;
                    },
                  ),),
                      const SizedBox(width: 8),
                      Expanded(child: ArvinTagRollBox(
                    tags: _knownTags,
                    selectedTags: _selectedTags,
                    onChanged: (values) => setState(() {
                      _selectedTags
                        ..clear()
                        ..addAll(values);
                      _tagsController.text = _selectedTags.join('، ');
                    }),
                    onCreate: () async {
                      final controller = TextEditingController();
                      final value = await showModalBottomSheet<String>(
                        context: context, isScrollControlled: true,
                        builder: (ctx) => Padding(
                          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(ctx).bottom),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            const Text('برچسب جدید'),
                            TextField(controller: controller, autofocus: true, decoration: const InputDecoration(labelText: 'نام')),
                            FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('افزودن')),
                          ]),
                        ),
                      );
                      controller.dispose();
                      if (value == null || value.isEmpty) return null;
                      final created = await widget.onCreateTag?.call(value) ?? value;
                      if (!mounted) return created;
                      setState(() {
                        if (!_selectedTags.contains(created)) _selectedTags.add(created);
                        if (!_knownTags.contains(created)) _knownTags.add(created);
                        _tagsController.text = _selectedTags.join('، ');
                      });
                      return created;
                    },
                  ),),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: PopupMenuButton<Object?>(
                                key: const ValueKey('quick-capture-due-rollbox'),
                                tooltip: 'میانبرهای تاریخ و ساعت',
                                onSelected: (value) async {
                                  if (value == 'custom') {
                                    final selected = await _pickCustomDue();
                                    if (!mounted || selected == null) return;
                                    _setDueDate(
                                      selected.toLegacyDateTime(),
                                      allDay: !selected.hasTime,
                                    );
                                  } else if (value is DateTime) {
                                    _setDueDate(value);
                                  }
                                },
                                itemBuilder: (context) => [
                                  PopupMenuItem<Object?>(
                                    key: const ValueKey('quick-capture-due-shortcut-today-later'),
                                    value: _dateTimeShortcut('today-later'),
                                    child: Text(_dateTimeShortcutLabel('today-later')),
                                  ),
                                  PopupMenuItem<Object?>(
                                    key: const ValueKey('quick-capture-due-shortcut-tomorrow'),
                                    value: _dateTimeShortcut('tomorrow'),
                                    child: Text(_dateTimeShortcutLabel('tomorrow')),
                                  ),
                                  PopupMenuItem<Object?>(
                                    key: const ValueKey('quick-capture-due-shortcut-next-week'),
                                    value: _dateTimeShortcut('next-week'),
                                    child: Text(_dateTimeShortcutLabel('next-week')),
                                  ),
                                  const PopupMenuItem<Object?>(
                                    key: ValueKey('quick-capture-due-shortcut-custom'),
                                    value: 'custom',
                                    child: Text('تاریخ و ساعت را انتخاب کنید'),
                                  ),
                                ],
                                child: Container(
                                  height: 48,
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  decoration: BoxDecoration(
                                    color: ArvinColors.time.withValues(alpha: .08),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: ArvinColors.time.withValues(alpha: .42),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.calendar_today_outlined,
                                        size: 19,
                                        color: ArvinColors.time,
                                      ),
                                      const SizedBox(width: 7),
                                      Expanded(
                                        child: Text(
                                          _dueDate == null
                                              ? 'موعد'
                                              : _dateLabel(_dueDate, hasTime: !_dueAllDay),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: ArvinColors.time,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 19,
                                        color: ArvinColors.time,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (_dueDate != null)
                              IconButton(
                                key: const ValueKey('quick-capture-clear-due'),
                                tooltip: 'حذف موعد',
                                visualDensity: VisualDensity.compact,
                                onPressed: _saving ? null : () => _setDueDate(null),
                                icon: const Icon(Icons.close_rounded, size: 18),
                                color: ArvinColors.time,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ArvinRollBox<RecurrenceRule?>(
                          label: 'تکرار',
                          valueLabel: _recurrenceLabel(),
                          icon: Icons.repeat_rounded,
                          color: ArvinColors.category,
                          emptyLabel: 'بدون تکرار',
                          items: const [
                            ArvinRollItem<RecurrenceRule?>(value: RecurrenceRule(frequency: RecurrenceFrequency.daily), label: 'هر روز', icon: Icons.today_outlined, color: ArvinColors.category),
                            ArvinRollItem<RecurrenceRule?>(value: RecurrenceRule(frequency: RecurrenceFrequency.weekly), label: 'هر هفته', icon: Icons.view_week_outlined, color: ArvinColors.project),
                            ArvinRollItem<RecurrenceRule?>(value: RecurrenceRule(frequency: RecurrenceFrequency.monthly), label: 'هر ماه', icon: Icons.calendar_month_outlined, color: ArvinColors.tag),
                            ArvinRollItem<RecurrenceRule?>(value: RecurrenceRule(frequency: RecurrenceFrequency.yearly), label: 'هر سال', icon: Icons.event_repeat_outlined, color: ArvinColors.time),
                          ],
                          createLabel: 'تکرار سفارشی',
                          onCreate: _saving ? null : _pickCustomRecurrence,
                          onSelected: (value) => setState(() => _recurrence = value),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ArvinRollBox<Object?>(
                          key: const ValueKey('quick-capture-reminder-rollbox'),
                          label: 'یادآور',
                          valueLabel: _reminderDate == null ? 'یادآور' : _dateLabel(_reminderDate, hasTime: !_reminderAllDay),
                          icon: Icons.notifications_none_outlined,
                          color: ArvinColors.reminder,
                          emptyLabel: 'بدون یادآور',
                          items: _dueDate != null && _dueAllDay
                              ? [
                                  ArvinRollItem<Object?>(
                                    value: ArvinDateTimeSelection(
                                      date: DateUtils.dateOnly(_dueDate!),
                                      time: null,
                                    ),
                                    label: 'همان روز موعد',
                                    icon: Icons.event_available_outlined,
                                    color: ArvinColors.reminder,
                                  ),
                                ]
                              : [
                                  ArvinRollItem<Object?>(value: _dueDate ?? _now(), label: 'همان زمان موعد', icon: Icons.notifications_active_outlined, color: ArvinColors.reminder),
                                  ArvinRollItem<Object?>(value: (_dueDate ?? _now()).subtract(const Duration(minutes: 15)), label: '۱۵ دقیقه قبل', icon: Icons.notifications_active_outlined, color: ArvinColors.reminder),
                                  ArvinRollItem<Object?>(value: (_dueDate ?? _now()).subtract(const Duration(hours: 1)), label: 'یک ساعت قبل', icon: Icons.notifications_active_outlined, color: ArvinColors.reminder),
                                  ArvinRollItem<Object?>(value: (_dueDate ?? _now()).subtract(const Duration(days: 1)), label: 'یک روز قبل', icon: Icons.notifications_active_outlined, color: ArvinColors.reminder),
                                  ArvinRollItem<Object?>(value: (_dueDate ?? _now()).subtract(const Duration(days: 7)), label: 'یک هفته قبل', icon: Icons.notifications_active_outlined, color: ArvinColors.reminder),
                                ],
                          createLabel: 'تاریخ و ساعت سفارشی',
                          onCreate: _saving ? null : _pickCustomReminder,
                          onSelected: (value) {
                            setState(() {
                              if (value is ArvinDateTimeSelection) {
                                _reminderDate = value.toLegacyDateTime();
                                _reminderAllDay = !value.hasTime;
                              } else {
                                _reminderDate = value is DateTime ? value : null;
                                _reminderAllDay = false;
                              }
                              _reminderFollowsDueTime = false;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      FilterChip(
                        key: const ValueKey('quick-capture-checklist-enabled'),
                        selected: _checklistEnabled,
                        avatar: const Icon(Icons.checklist_outlined),
                        label: const Text('چک‌لیست'),
                        onSelected: _saving
                            ? null
                            : (enabled) => setState(() => _checklistEnabled = enabled),
                      ),
                  if (_checklistEnabled) ...[
                    const SizedBox(height: 8),
                    ArvinRollBox<String>(
                      key: const ValueKey('quick-capture-checklist-rollbox'),
                      label: 'چک‌لیست',
                      valueLabel: _checklistItems.isEmpty
                          ? 'افزودن مورد'
                          : '${_checklistItems.length} مورد',
                      icon: Icons.checklist_outlined,
                      color: ArvinColors.time,
                      emptyLabel: 'چک‌لیست خالی',
                      items: _checklistItems
                          .map((item) => ArvinRollItem<String>(
                                value: item,
                                label: item,
                                icon: Icons.check_box_outline_blank,
                              ))
                          .toList(growable: false),
                      createLabel: 'افزودن مورد چک‌لیست',
                      onCreate: _saving ? null : _addChecklistItem,
                      onSelected: (_) {},
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      key: const ValueKey('quick-capture-cancel'),
                      onPressed: _saving ? null : () => Navigator.of(context).pop(),
                      child: const Text('لغو'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('quick-capture-full-form'),
                      onPressed: _saving ? null : _openFullForm,
                      child: const Text('فرم کامل'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('quick-capture-submit'),
                      onPressed: _saving ? null : _submit,
                      child: Text(_saving ? 'در حال ثبت…' : 'ثبت کار'),
                    ),
                  ),
                ],
              ),
              ],
            ),
            ],
          ),
        ),
      ),
    );
  }

}