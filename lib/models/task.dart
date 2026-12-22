import 'person_reference.dart';
import 'recurrence.dart';

String _storedDateOnly(DateTime value, {bool preserveDate = false}) {
  final date = preserveDate ? value : value.toLocal();
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

String _storedClockTime(DateTime value) {
  final local = value.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

/// Reads both the new date + optional-time contract and legacy ISO timestamps.
DateTime? _decodeStoredDateTime(
  Object? rawDate,
  Object? rawTime, {
  required bool hasSeparateTime,
  bool legacyAllDay = false,
}) {
  if (rawDate == null) return null;
  if (rawDate is! String) {
    throw const FormatException('Stored date must be a string');
  }
  final parsedDate = DateTime.tryParse(rawDate);
  if (parsedDate == null) {
    throw const FormatException('Stored date is invalid');
  }

  if (!hasSeparateTime) {
    return legacyAllDay
        ? DateTime(parsedDate.year, parsedDate.month, parsedDate.day)
        : parsedDate;
  }
  if (rawTime == null) {
    return DateTime(parsedDate.year, parsedDate.month, parsedDate.day);
  }
  if (rawTime is! String ||
      !RegExp(r'^([0-1][0-9]|2[0-3]):[0-5][0-9]enum TaskPriority { none, low, medium, high }

enum NotebookItemKind { note, checklist }

class FollowUp {
  final String id;
  final DateTime dateTime;
  final String? title;
  final String note;
  final String? result;
  final DateTime? reminderDate;
  final DateTime? nextFollowUp;
  final bool completed;
  final bool waitingForResponse;
  final List<String> personIds;
  final Map<String, dynamic> extensionData;

  const FollowUp({
    required this.id,
    required this.dateTime,
    this.title,
    this.note = '',
    this.result,
    this.reminderDate,
    this.nextFollowUp,
    this.completed = false,
    this.waitingForResponse = false,
    this.personIds = const <String>[],
    this.extensionData = const <String, dynamic>{},
  });

  /// Newest first; stable ID descending breaks equal-timestamp ties.
  static int compareNewestFirst(FollowUp a, FollowUp b) {
    final byDate = b.dateTime.compareTo(a.dateTime);
    if (byDate != 0) return byDate;
    return b.id.compareTo(a.id);
  }

  Map<String, dynamic> toJson() => {
        ...extensionData,
        'id': id,
        'dateTime': dateTime.toIso8601String(),
        if (title?.trim().isNotEmpty == true) 'title': title!.trim(),
        'note': note,
        'result': result,
        'reminderDate': reminderDate?.toIso8601String(),
        'nextFollowUp': nextFollowUp?.toIso8601String(),
        'completed': completed,
        'waitingForResponse': waitingForResponse,
        if (personIds.isNotEmpty) 'personIds': personIds,
      };

  factory FollowUp.fromJson(Map<String, dynamic> json) {
    return FollowUp(
      id: json['id'] as String? ?? '',
      dateTime: DateTime.parse(json['dateTime'] as String),
      title: (json['title'] as String?)?.trim().isEmpty == true
          ? null
          : (json['title'] as String?)?.trim(),
      note: json['note'] as String? ?? '',
      result: json['result'] as String?,
      reminderDate: json['reminderDate'] == null
          ? null
          : DateTime.tryParse(json['reminderDate'] as String),
      nextFollowUp: json['nextFollowUp'] == null
          ? null
          : DateTime.tryParse(json['nextFollowUp'] as String),
      completed: json['completed'] as bool? ?? false,
      waitingForResponse: json['waitingForResponse'] as bool? ?? false,
      personIds: (json['personIds'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .map((id) => id.trim())
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList(growable: false),
      extensionData: <String, dynamic>{
        for (final entry in json.entries)
          if (!const <String>{
            'id', 'dateTime', 'title', 'note', 'result', 'reminderDate',
            'nextFollowUp', 'completed', 'waitingForResponse', 'personIds',
          }.contains(entry.key))
            entry.key: entry.value,
      },
    );
  }
}

/// Temporary compatibility alias for the legacy Home load-only boundary.
/// Remove when HomePage stops using the legacy view model.
extension FollowUpLegacyDate on FollowUp {
  DateTime get date => dateTime;
}

/// Unified product model foundation:
/// an Item can behave as a simple note until follow-up is enabled.
/// These fields are additive and remain backward-compatible with legacy data.
class TaskReminder {
  const TaskReminder({
    required this.id,
    required this.title,
    required this.date,
    this.isAllDay = false,
    required this.sequence,
    this.isLegacyTaskReminder = false,
    this.extensionData = const <String, dynamic>{},
  });

  final String id;
  final String title;
  final DateTime date;
  final bool isAllDay;
  final int sequence;

  /// True when this reminder represents the legacy singular Task.reminderDate.
  /// It retains the old Calendar identity during migration.
  final bool isLegacyTaskReminder;

  /// Forward-compatible fields retained across SQLite and backup round-trips.
  final Map<String, dynamic> extensionData;

  TaskReminder copyWith({
    String? title,
    DateTime? date,
    bool? isAllDay,
    Map<String, dynamic>? extensionData,
  }) => TaskReminder(
        id: id,
        title: title ?? this.title,
        date: date ?? this.date,
        isAllDay: isAllDay ?? this.isAllDay,
        sequence: sequence,
        isLegacyTaskReminder: isLegacyTaskReminder,
        extensionData: extensionData ?? this.extensionData,
      );

  Map<String, dynamic> toJson() => {
        ...extensionData,
        'id': id,
        'title': title,
        'date': _storedDateOnly(date, preserveDate: isAllDay),
        'time': isAllDay ? null : _storedClockTime(date),
        'isAllDay': isAllDay,
        'sequence': sequence,
        if (isLegacyTaskReminder) 'isLegacyTaskReminder': true,
      };

  factory TaskReminder.fromJson(Map<String, dynamic> json) {
    const knownKeys = <String>{
      'id',
      'title',
      'date',
      'time',
      'isAllDay',
      'sequence',
      'isLegacyTaskReminder',
    };
    final hasSeparateTime = json.containsKey('time');
    final rawTime = json['time'];
    final legacyAllDay = json['isAllDay'] as bool? ?? false;
    final decodedDate = _decodeStoredDateTime(
      json['date'],
      rawTime,
      hasSeparateTime: hasSeparateTime,
      legacyAllDay: legacyAllDay,
    );
    if (decodedDate == null) {
      throw const FormatException('Task reminder date is required');
    }
    return TaskReminder(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      date: decodedDate,
      isAllDay: hasSeparateTime ? rawTime == null : legacyAllDay,
      sequence: (json['sequence'] as num?)?.toInt() ?? 1,
      isLegacyTaskReminder: json['isLegacyTaskReminder'] as bool? ?? false,
      extensionData: <String, dynamic>{
        for (final entry in json.entries)
          if (!knownKeys.contains(entry.key)) entry.key: entry.value,
      },
    );
  }
}

class Task {
  Task({
    required this.id,
    required this.title,
    this.description = '',
    this.createdAt,
    this.updatedAt,
    this.dueDate,
    this.allDay = false,
    this.followUpEnabled = false,
    this.followUpDate,
    this.tags = const [],
    this.category,
    this.centerId,
    this.projectId,
    this.categoryId,
    this.checklist = const [],
    bool? checklistEnabled,
    this.checklistOccurrences = const {},
    this.occurrenceHistory = const {},
    this.notebookKind,
    this.reminderDate,
    Iterable<TaskReminder> taskReminders = const [],
    this.nextReminderSequence = 1,
    this.legacyTaskReminderMigrationVersion = 0,
    this.priority = TaskPriority.none,
    this.archived = false,
    this.trashed = false,
    this.completed = false,
    this.completedAt,
    this.followUps = const [],
    this.recurrence,
    Iterable<PersonReference> people = const [],
    Map<String, dynamic> extensionData = const <String, dynamic>{},
  }) : checklistEnabled = checklistEnabled ??
            (checklist.isNotEmpty || notebookKind == NotebookItemKind.checklist),
        people = _normalizePeople(people),
        taskReminders = List<TaskReminder>.of(taskReminders),
        extensionData = Map<String, dynamic>.unmodifiable(
          Map<String, dynamic>.from(extensionData),
        );

  final String id;
  String title;
  String description;
  DateTime? createdAt;
  DateTime? updatedAt;
  DateTime? dueDate;
  /// True when the due date is intentionally date-only (All-Day).
  /// The timestamp remains for date identity; consumers must not present its time.
  bool allDay;
  bool followUpEnabled;
  DateTime? followUpDate;
  List<String> tags;
  String? category;
  /// Optional direct REV10 hierarchy links; independent from legacy project_items.
  String? centerId;
  String? projectId;
  final String? categoryId;
  List<String> checklist;
  /// Whether the Task editor checklist mode is enabled. Disabled checklists
  /// retain their rows so toggling the feature off never deletes user data.
  bool checklistEnabled;
  /// Per-occurrence checklist state for recurring Tasks. Keys are canonical
  /// scheduled occurrence ISO timestamps. Stored in the canonical Task model.
  Map<String, List<String>> checklistOccurrences;
  /// Per-occurrence execution history for recurring Tasks. Keys are canonical
  /// scheduled occurrence ISO timestamps. Stored in the canonical Task model.
  Map<String, Map<String, dynamic>> occurrenceHistory;
  NotebookItemKind? notebookKind;
  /// Legacy singular Task reminder retained for backward compatibility.
  DateTime? reminderDate;
  /// New independent reminders stored in the canonical Task JSON envelope.
  List<TaskReminder> taskReminders;
  /// Monotonic per-Task sequence; removed reminder numbers are never reused.
  int nextReminderSequence;
  /// Version 1 means legacy Task.reminderDate was considered for migration.
  /// Persisted even after deletion so a stale legacy field cannot resurrect it.
  int legacyTaskReminderMigrationVersion;
  TaskPriority priority;
  bool archived;
  bool trashed;
  bool completed;
  DateTime? completedAt;
  List<FollowUp> followUps;
  RecurrenceRule? recurrence;
  final List<PersonReference> people;
  /// Unknown and explicitly omitted optional JSON fields retained for forward compatibility.
  final Map<String, dynamic> extensionData;

  /// Canonical Task JSON keys. TaskStore uses this same contract when retaining
  /// fields from an older SQLite envelope, preventing stale known values from
  /// being mistaken for unknown metadata after an edit.
  static const Set<String> jsonFieldNames = <String>{
    'id', 'title', 'description', 'createdAt', 'updatedAt', 'dueDate', 'dueTime', 'allDay',
    'followUpEnabled', 'followUpDate', 'tags', 'category',
    'centerId', 'projectId', 'categoryId', 'checklist',
    'checklistEnabled', 'checklistOccurrences', 'occurrenceHistory',
    'notebookKind', 'reminderDate', 'taskReminders', 'nextReminderSequence',
    'legacyTaskReminderMigrationVersion', 'priority', 'archived', 'trashed',
    'completed', 'completedAt', 'followUps', 'recurrence', 'people',
  };

  static bool _isOmittedOptionalJsonField(String key, Object? value) {
    switch (key) {
      case 'centerId':
      case 'projectId':
      case 'categoryId':
        // Nullable hierarchy links still carry presence semantics: an explicit
        // JSON null must survive decoding and the next canonical save.
        return value == null;
      case 'notebookKind':
        return value == null || value is! String ||
            !NotebookItemKind.values.any((item) => item.name == value);
      case 'recurrence':
        return value == null || value is! Map;
      case 'taskReminders':
        return value == null || value is! List || value.isEmpty;
      case 'people':
        return value == null || (value is List && value.isEmpty);
      case 'checklistOccurrences':
      case 'occurrenceHistory':
        return value == null || (value is Map && value.isEmpty);
      case 'nextReminderSequence':
        return value == null || value is! num || value.toInt() <= 1;
      case 'legacyTaskReminderMigrationVersion':
        return value == null || value is! num || value.toInt() <= 0;
      case 'priority':
        return value == null || value == 'none' ||
            !TaskPriority.values.any((item) => item.name == value);
      default:
        return false;
    }
  }

  static Map<String, dynamic> _decodeExtensionData(
    Map<String, dynamic> json,
  ) => <String, dynamic>{
        for (final entry in json.entries)
          if (!jsonFieldNames.contains(entry.key) ||
              _isOmittedOptionalJsonField(entry.key, entry.value))
            entry.key: entry.value,
      };

  /// First completion records a timestamp; repeated completion is idempotent.
  /// Explicit reopening clears it so the next completion records a fresh time.
  void setCompleted(bool value, {DateTime? at}) {
    if (value == completed) return;
    completed = value;
    completedAt = value ? (at ?? DateTime.now()) : null;
  }

  /// True only for an item explicitly created as a Notebook simple note.
  /// Notebook membership is independent from follow-up state: adding a
  /// FollowUp must not remove an existing note from the Notebook.
  ///
  /// The id-based fallback keeps legacy Notebook notes (created before
  /// `notebookKind` was persisted) readable without classifying ordinary
  /// Task ids as notes.
  bool get isSimpleNote =>
      notebookKind == NotebookItemKind.note ||
      (notebookKind == null && id.startsWith('note-'));

  bool get isNotebookItem => isSimpleNote || isNotebookChecklist;

  bool get isNotebookChecklist =>
      notebookKind == NotebookItemKind.checklist;

  static List<PersonReference> _normalizePeople(
    Iterable<PersonReference> values,
  ) {
    final next = List<PersonReference>.of(values);
    final seen = <String>{};
    for (final person in next) {
      if (!seen.add(person.id)) {
        throw ArgumentError.value(
          person.id,
          'people',
          'Duplicate Person id on Task',
        );
      }
    }
    return List<PersonReference>.unmodifiable(next);
  }

  static Map<String, List<String>> _decodeChecklistOccurrences(Object? raw) {
    if (raw == null) return <String, List<String>>{};
    if (raw is! Map) {
      throw const FormatException('Task checklistOccurrences must be a map');
    }
    final result = <String, List<String>>{};
    for (final entry in raw.entries) {
      if (entry.key is! String || entry.value is! List) {
        throw const FormatException('Invalid recurring checklist occurrence');
      }
      result[entry.key as String] =
          (entry.value as List).whereType<String>().toList();
    }
    return result;
  }

  static Map<String, Map<String, dynamic>> _decodeOccurrenceHistory(Object? raw) {
    if (raw == null) return <String, Map<String, dynamic>>{};
    if (raw is! Map) {
      throw const FormatException('Task occurrenceHistory must be a map');
    }
    final result = <String, Map<String, dynamic>>{};
    for (final entry in raw.entries) {
      if (entry.key is! String || entry.value is! Map) {
        throw const FormatException('Invalid recurring occurrence history');
      }
      result[entry.key as String] =
          Map<String, dynamic>.from(entry.value as Map);
    }
    return result;
  }

  static List<PersonReference> _decodePeople(Object? raw) {
    if (raw == null) return const <PersonReference>[];
    if (raw is! List) {
      throw const FormatException('Task people must be a list');
    }

    final people = <PersonReference>[];
    final seen = <String>{};
    for (final rawPerson in raw) {
      if (rawPerson is! Map) {
        throw const FormatException('Invalid Task Person reference');
      }

      late final Map<String, dynamic> personJson;
      try {
        personJson = Map<String, dynamic>.from(rawPerson);
      } catch (_) {
        throw const FormatException('Invalid Task Person reference');
      }

      final person = PersonReference.fromJson(personJson);
      if (!seen.add(person.id)) {
        throw const FormatException('Duplicate Person id on Task');
      }
      people.add(person);
    }
    return people;
  }

  Map<String, dynamic> toJson() => {
        ...extensionData,
        'id': id,
        'title': title,
        'description': description,
        'createdAt': createdAt?.toIso8601String(),
        'updatedAt': updatedAt?.toIso8601String(),
        'dueDate': dueDate == null
            ? null
            : _storedDateOnly(dueDate!, preserveDate: allDay),
        'dueTime': dueDate == null || allDay
            ? null
            : _storedClockTime(dueDate!),
        'allDay': dueDate != null && allDay,
        'followUpEnabled': followUpEnabled,
        'followUpDate': followUpDate?.toIso8601String(),
        'tags': tags,
        'category': category,
        if (centerId != null) 'centerId': centerId,
        if (projectId != null) 'projectId': projectId,
        if (categoryId != null) 'categoryId': categoryId,
        'checklist': checklist,
        'checklistEnabled': checklistEnabled,
        if (checklistOccurrences.isNotEmpty)
          'checklistOccurrences': checklistOccurrences.map(
            (key, value) => MapEntry(key, List<String>.of(value)),
          ),
        if (occurrenceHistory.isNotEmpty)
          'occurrenceHistory': occurrenceHistory.map(
            (key, value) => MapEntry(key, Map<String, dynamic>.from(value)),
          ),
        if (notebookKind != null) 'notebookKind': notebookKind!.name,
        'reminderDate': reminderDate?.toIso8601String(),
        if (taskReminders.isNotEmpty)
          'taskReminders': taskReminders.map((item) => item.toJson()).toList(),
        if (nextReminderSequence > 1)
          'nextReminderSequence': nextReminderSequence,
        if (legacyTaskReminderMigrationVersion > 0)
          'legacyTaskReminderMigrationVersion': legacyTaskReminderMigrationVersion,
        if (priority != TaskPriority.none) 'priority': priority.name,
        'archived': archived,
        'trashed': trashed,
        'completed': completed,
        'completedAt': completedAt?.toIso8601String(),
        'followUps': followUps.map((e) => e.toJson()).toList(),
        if (recurrence != null) 'recurrence': recurrence!.toJson(),
        if (people.isNotEmpty)
          'people': people.map((person) => person.toJson()).toList(),
      };

  factory Task.fromJson(Map<String, dynamic> json) {
    var loadedFollowUps = <FollowUp>[];
    if (json['followUps'] is List) {
      loadedFollowUps = (json['followUps'] as List)
          .map((item) => FollowUp.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    }

    final loadedPeople = _decodePeople(json['people']);
    final loadedTaskReminders = <TaskReminder>[];
    final rawTaskReminders = json['taskReminders'];
    if (rawTaskReminders is List) {
      for (final rawReminder in rawTaskReminders) {
        if (rawReminder is Map) {
          loadedTaskReminders.add(
            TaskReminder.fromJson(Map<String, dynamic>.from(rawReminder)),
          );
        }
      }
    }

    final rawLegacyReminderDate = json['reminderDate'];
    final legacyReminderDate = rawLegacyReminderDate == null
        ? null
        : DateTime.tryParse(rawLegacyReminderDate as String);
    final storedSequence = (json['nextReminderSequence'] as num?)?.toInt() ?? 1;
    final sequenceFromJson = storedSequence < 1 ? 1 : storedSequence;
    final storedMigrationVersion =
        (json['legacyTaskReminderMigrationVersion'] as num?)?.toInt() ?? 0;
    var migrationVersion = storedMigrationVersion < 0 ? 0 : storedMigrationVersion;
    if (migrationVersion < 1 && legacyReminderDate != null) {
      if (!loadedTaskReminders.any((item) => item.isLegacyTaskReminder)) {
        final highestSequence = loadedTaskReminders.isEmpty
            ? 0
            : loadedTaskReminders
                .map((item) => item.sequence)
                .reduce((a, b) => a > b ? a : b);
        final migrationSequence = highestSequence + 1 > sequenceFromJson
            ? highestSequence + 1
            : sequenceFromJson;
        final taskTitle = json['title'] as String? ?? '';
        loadedTaskReminders.add(
          TaskReminder(
            id: 'legacy-task-reminder',
            title: 'یادآوری: $taskTitle',
            date: legacyReminderDate,
            sequence: migrationSequence,
            isLegacyTaskReminder: true,
          ),
        );
      }
      migrationVersion = 1;
    }

    final nextReminderSequence = [
      sequenceFromJson,
      if (loadedTaskReminders.isNotEmpty)
        loadedTaskReminders.map((item) => item.sequence).reduce((a, b) => a > b ? a : b) + 1,
    ].reduce((a, b) => a > b ? a : b);
    final legacyFollowUpDate = json['followUpDate'] == null
        ? null
        : DateTime.tryParse(json['followUpDate'] as String);
    final hasSeparateDueTime = json.containsKey('dueTime');
    final rawDueTime = json['dueTime'];
    final legacyAllDay = json['allDay'] as bool? ?? false;
    final loadedDueDate = _decodeStoredDateTime(
      json['dueDate'],
      rawDueTime,
      hasSeparateTime: hasSeparateDueTime,
      legacyAllDay: legacyAllDay,
    );
    final loadedAllDay = loadedDueDate != null &&
        (hasSeparateDueTime ? rawDueTime == null : legacyAllDay);
    final priorityName = json['priority'] as String?;
    final loadedPriority = TaskPriority.values.firstWhere(
      (value) => value.name == priorityName,
      orElse: () => TaskPriority.none,
    );

    return Task(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.tryParse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.tryParse(json['updatedAt'] as String),
      dueDate: loadedDueDate,
      allDay: loadedAllDay,
      followUpEnabled: json['followUpEnabled'] as bool? ??
          loadedFollowUps.isNotEmpty || legacyFollowUpDate != null,
      followUpDate: legacyFollowUpDate,
      tags: (json['tags'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      category: json['category'] as String?,
      centerId: json['centerId'] as String?,
      projectId: json['projectId'] as String?,
      categoryId: json['categoryId'] as String?,
      checklist: (json['checklist'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      checklistEnabled: json['checklistEnabled'] as bool?,
      checklistOccurrences: _decodeChecklistOccurrences(
        json['checklistOccurrences'],
      ),
      occurrenceHistory: _decodeOccurrenceHistory(
        json['occurrenceHistory'],
      ),
      notebookKind: NotebookItemKind.values.cast<NotebookItemKind?>().firstWhere(
            (value) => value?.name == json['notebookKind'],
            orElse: () => null,
          ),
      reminderDate: legacyReminderDate,
      taskReminders: loadedTaskReminders,
      nextReminderSequence: nextReminderSequence,
      legacyTaskReminderMigrationVersion: migrationVersion,
      priority: loadedPriority,
      archived: json['archived'] as bool? ?? false,
      trashed: json['trashed'] as bool? ?? false,
      completed: json['completed'] as bool? ?? false,
      completedAt: json['completedAt'] == null
          ? null
          : DateTime.tryParse(json['completedAt'] as String),
      followUps: loadedFollowUps,
      recurrence: json['recurrence'] is Map
          ? RecurrenceRule.fromJson(
              Map<String, dynamic>.from(json['recurrence'] as Map),
            )
          : null,
      people: loadedPeople,
      extensionData: _decodeExtensionData(json),
    );
  }

  /// Canonical deterministic ordering shared by every Task history surface.
  /// A copy is sorted so callers cannot mutate the persisted source list.
  List<FollowUp> get orderedFollowUps {
    final ordered = List<FollowUp>.of(followUps)
      ..sort(FollowUp.compareNewestFirst);
    return List<FollowUp>.unmodifiable(ordered);
  }

  FollowUp? get lastFollowUp =>
      orderedFollowUps.isEmpty ? null : orderedFollowUps.first;

  DateTime? get lastFollowUpDate => lastFollowUp?.dateTime;

  DateTime? get legacyHomeFollowUpDate =>
      followUps.isEmpty ? followUpDate : lastFollowUpDate;
}
).hasMatch(rawTime)) {
    throw const FormatException('Stored clock time is invalid');
  }
  final hour = int.parse(rawTime.substring(0, 2));
  final minute = int.parse(rawTime.substring(3, 5));
  return DateTime(
    parsedDate.year,
    parsedDate.month,
    parsedDate.day,
    hour,
    minute,
  );
}

enum TaskPriority { none, low, medium, high }

enum NotebookItemKind { note, checklist }

class FollowUp {
  final String id;
  final DateTime dateTime;
  final String? title;
  final String note;
  final String? result;
  final DateTime? reminderDate;
  final DateTime? nextFollowUp;
  final bool completed;
  final bool waitingForResponse;
  final List<String> personIds;
  final Map<String, dynamic> extensionData;

  const FollowUp({
    required this.id,
    required this.dateTime,
    this.title,
    this.note = '',
    this.result,
    this.reminderDate,
    this.nextFollowUp,
    this.completed = false,
    this.waitingForResponse = false,
    this.personIds = const <String>[],
    this.extensionData = const <String, dynamic>{},
  });

  /// Newest first; stable ID descending breaks equal-timestamp ties.
  static int compareNewestFirst(FollowUp a, FollowUp b) {
    final byDate = b.dateTime.compareTo(a.dateTime);
    if (byDate != 0) return byDate;
    return b.id.compareTo(a.id);
  }

  Map<String, dynamic> toJson() => {
        ...extensionData,
        'id': id,
        'dateTime': dateTime.toIso8601String(),
        if (title?.trim().isNotEmpty == true) 'title': title!.trim(),
        'note': note,
        'result': result,
        'reminderDate': reminderDate?.toIso8601String(),
        'nextFollowUp': nextFollowUp?.toIso8601String(),
        'completed': completed,
        'waitingForResponse': waitingForResponse,
        if (personIds.isNotEmpty) 'personIds': personIds,
      };

  factory FollowUp.fromJson(Map<String, dynamic> json) {
    return FollowUp(
      id: json['id'] as String? ?? '',
      dateTime: DateTime.parse(json['dateTime'] as String),
      title: (json['title'] as String?)?.trim().isEmpty == true
          ? null
          : (json['title'] as String?)?.trim(),
      note: json['note'] as String? ?? '',
      result: json['result'] as String?,
      reminderDate: json['reminderDate'] == null
          ? null
          : DateTime.tryParse(json['reminderDate'] as String),
      nextFollowUp: json['nextFollowUp'] == null
          ? null
          : DateTime.tryParse(json['nextFollowUp'] as String),
      completed: json['completed'] as bool? ?? false,
      waitingForResponse: json['waitingForResponse'] as bool? ?? false,
      personIds: (json['personIds'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .map((id) => id.trim())
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList(growable: false),
      extensionData: <String, dynamic>{
        for (final entry in json.entries)
          if (!const <String>{
            'id', 'dateTime', 'title', 'note', 'result', 'reminderDate',
            'nextFollowUp', 'completed', 'waitingForResponse', 'personIds',
          }.contains(entry.key))
            entry.key: entry.value,
      },
    );
  }
}

/// Temporary compatibility alias for the legacy Home load-only boundary.
/// Remove when HomePage stops using the legacy view model.
extension FollowUpLegacyDate on FollowUp {
  DateTime get date => dateTime;
}

/// Unified product model foundation:
/// an Item can behave as a simple note until follow-up is enabled.
/// These fields are additive and remain backward-compatible with legacy data.
class TaskReminder {
  const TaskReminder({
    required this.id,
    required this.title,
    required this.date,
    this.isAllDay = false,
    required this.sequence,
    this.isLegacyTaskReminder = false,
    this.extensionData = const <String, dynamic>{},
  });

  final String id;
  final String title;
  final DateTime date;
  final bool isAllDay;
  final int sequence;

  /// True when this reminder represents the legacy singular Task.reminderDate.
  /// It retains the old Calendar identity during migration.
  final bool isLegacyTaskReminder;

  /// Forward-compatible fields retained across SQLite and backup round-trips.
  final Map<String, dynamic> extensionData;

  TaskReminder copyWith({
    String? title,
    DateTime? date,
    bool? isAllDay,
    Map<String, dynamic>? extensionData,
  }) => TaskReminder(
        id: id,
        title: title ?? this.title,
        date: date ?? this.date,
        isAllDay: isAllDay ?? this.isAllDay,
        sequence: sequence,
        isLegacyTaskReminder: isLegacyTaskReminder,
        extensionData: extensionData ?? this.extensionData,
      );

  Map<String, dynamic> toJson() => {
        ...extensionData,
        'id': id,
        'title': title,
        'date': date.toIso8601String(),
        'isAllDay': isAllDay,
        'sequence': sequence,
        if (isLegacyTaskReminder) 'isLegacyTaskReminder': true,
      };

  factory TaskReminder.fromJson(Map<String, dynamic> json) {
    const knownKeys = <String>{
      'id',
      'title',
      'date',
      'isAllDay',
      'sequence',
      'isLegacyTaskReminder',
    };
    return TaskReminder(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      date: DateTime.parse(json['date'] as String),
      isAllDay: json['isAllDay'] as bool? ?? false,
      sequence: (json['sequence'] as num?)?.toInt() ?? 1,
      isLegacyTaskReminder: json['isLegacyTaskReminder'] as bool? ?? false,
      extensionData: <String, dynamic>{
        for (final entry in json.entries)
          if (!knownKeys.contains(entry.key)) entry.key: entry.value,
      },
    );
  }
}

class Task {
  Task({
    required this.id,
    required this.title,
    this.description = '',
    this.createdAt,
    this.updatedAt,
    this.dueDate,
    this.allDay = false,
    this.followUpEnabled = false,
    this.followUpDate,
    this.tags = const [],
    this.category,
    this.centerId,
    this.projectId,
    this.categoryId,
    this.checklist = const [],
    bool? checklistEnabled,
    this.checklistOccurrences = const {},
    this.occurrenceHistory = const {},
    this.notebookKind,
    this.reminderDate,
    Iterable<TaskReminder> taskReminders = const [],
    this.nextReminderSequence = 1,
    this.legacyTaskReminderMigrationVersion = 0,
    this.priority = TaskPriority.none,
    this.archived = false,
    this.trashed = false,
    this.completed = false,
    this.completedAt,
    this.followUps = const [],
    this.recurrence,
    Iterable<PersonReference> people = const [],
    Map<String, dynamic> extensionData = const <String, dynamic>{},
  }) : checklistEnabled = checklistEnabled ??
            (checklist.isNotEmpty || notebookKind == NotebookItemKind.checklist),
        people = _normalizePeople(people),
        taskReminders = List<TaskReminder>.of(taskReminders),
        extensionData = Map<String, dynamic>.unmodifiable(
          Map<String, dynamic>.from(extensionData),
        );

  final String id;
  String title;
  String description;
  DateTime? createdAt;
  DateTime? updatedAt;
  DateTime? dueDate;
  /// True when the due date is intentionally date-only (All-Day).
  /// The timestamp remains for date identity; consumers must not present its time.
  bool allDay;
  bool followUpEnabled;
  DateTime? followUpDate;
  List<String> tags;
  String? category;
  /// Optional direct REV10 hierarchy links; independent from legacy project_items.
  String? centerId;
  String? projectId;
  final String? categoryId;
  List<String> checklist;
  /// Whether the Task editor checklist mode is enabled. Disabled checklists
  /// retain their rows so toggling the feature off never deletes user data.
  bool checklistEnabled;
  /// Per-occurrence checklist state for recurring Tasks. Keys are canonical
  /// scheduled occurrence ISO timestamps. Stored in the canonical Task model.
  Map<String, List<String>> checklistOccurrences;
  /// Per-occurrence execution history for recurring Tasks. Keys are canonical
  /// scheduled occurrence ISO timestamps. Stored in the canonical Task model.
  Map<String, Map<String, dynamic>> occurrenceHistory;
  NotebookItemKind? notebookKind;
  /// Legacy singular Task reminder retained for backward compatibility.
  DateTime? reminderDate;
  /// New independent reminders stored in the canonical Task JSON envelope.
  List<TaskReminder> taskReminders;
  /// Monotonic per-Task sequence; removed reminder numbers are never reused.
  int nextReminderSequence;
  /// Version 1 means legacy Task.reminderDate was considered for migration.
  /// Persisted even after deletion so a stale legacy field cannot resurrect it.
  int legacyTaskReminderMigrationVersion;
  TaskPriority priority;
  bool archived;
  bool trashed;
  bool completed;
  DateTime? completedAt;
  List<FollowUp> followUps;
  RecurrenceRule? recurrence;
  final List<PersonReference> people;
  /// Unknown and explicitly omitted optional JSON fields retained for forward compatibility.
  final Map<String, dynamic> extensionData;

  /// Canonical Task JSON keys. TaskStore uses this same contract when retaining
  /// fields from an older SQLite envelope, preventing stale known values from
  /// being mistaken for unknown metadata after an edit.
  static const Set<String> jsonFieldNames = <String>{
    'id', 'title', 'description', 'createdAt', 'updatedAt', 'dueDate', 'allDay',
    'followUpEnabled', 'followUpDate', 'tags', 'category',
    'centerId', 'projectId', 'categoryId', 'checklist',
    'checklistEnabled', 'checklistOccurrences', 'occurrenceHistory',
    'notebookKind', 'reminderDate', 'taskReminders', 'nextReminderSequence',
    'legacyTaskReminderMigrationVersion', 'priority', 'archived', 'trashed',
    'completed', 'completedAt', 'followUps', 'recurrence', 'people',
  };

  static bool _isOmittedOptionalJsonField(String key, Object? value) {
    switch (key) {
      case 'centerId':
      case 'projectId':
      case 'categoryId':
        // Nullable hierarchy links still carry presence semantics: an explicit
        // JSON null must survive decoding and the next canonical save.
        return value == null;
      case 'notebookKind':
        return value == null || value is! String ||
            !NotebookItemKind.values.any((item) => item.name == value);
      case 'recurrence':
        return value == null || value is! Map;
      case 'taskReminders':
        return value == null || value is! List || value.isEmpty;
      case 'people':
        return value == null || (value is List && value.isEmpty);
      case 'checklistOccurrences':
      case 'occurrenceHistory':
        return value == null || (value is Map && value.isEmpty);
      case 'nextReminderSequence':
        return value == null || value is! num || value.toInt() <= 1;
      case 'legacyTaskReminderMigrationVersion':
        return value == null || value is! num || value.toInt() <= 0;
      case 'priority':
        return value == null || value == 'none' ||
            !TaskPriority.values.any((item) => item.name == value);
      default:
        return false;
    }
  }

  static Map<String, dynamic> _decodeExtensionData(
    Map<String, dynamic> json,
  ) => <String, dynamic>{
        for (final entry in json.entries)
          if (!jsonFieldNames.contains(entry.key) ||
              _isOmittedOptionalJsonField(entry.key, entry.value))
            entry.key: entry.value,
      };

  /// First completion records a timestamp; repeated completion is idempotent.
  /// Explicit reopening clears it so the next completion records a fresh time.
  void setCompleted(bool value, {DateTime? at}) {
    if (value == completed) return;
    completed = value;
    completedAt = value ? (at ?? DateTime.now()) : null;
  }

  /// True only for an item explicitly created as a Notebook simple note.
  /// Notebook membership is independent from follow-up state: adding a
  /// FollowUp must not remove an existing note from the Notebook.
  ///
  /// The id-based fallback keeps legacy Notebook notes (created before
  /// `notebookKind` was persisted) readable without classifying ordinary
  /// Task ids as notes.
  bool get isSimpleNote =>
      notebookKind == NotebookItemKind.note ||
      (notebookKind == null && id.startsWith('note-'));

  bool get isNotebookItem => isSimpleNote || isNotebookChecklist;

  bool get isNotebookChecklist =>
      notebookKind == NotebookItemKind.checklist;

  static List<PersonReference> _normalizePeople(
    Iterable<PersonReference> values,
  ) {
    final next = List<PersonReference>.of(values);
    final seen = <String>{};
    for (final person in next) {
      if (!seen.add(person.id)) {
        throw ArgumentError.value(
          person.id,
          'people',
          'Duplicate Person id on Task',
        );
      }
    }
    return List<PersonReference>.unmodifiable(next);
  }

  static Map<String, List<String>> _decodeChecklistOccurrences(Object? raw) {
    if (raw == null) return <String, List<String>>{};
    if (raw is! Map) {
      throw const FormatException('Task checklistOccurrences must be a map');
    }
    final result = <String, List<String>>{};
    for (final entry in raw.entries) {
      if (entry.key is! String || entry.value is! List) {
        throw const FormatException('Invalid recurring checklist occurrence');
      }
      result[entry.key as String] =
          (entry.value as List).whereType<String>().toList();
    }
    return result;
  }

  static Map<String, Map<String, dynamic>> _decodeOccurrenceHistory(Object? raw) {
    if (raw == null) return <String, Map<String, dynamic>>{};
    if (raw is! Map) {
      throw const FormatException('Task occurrenceHistory must be a map');
    }
    final result = <String, Map<String, dynamic>>{};
    for (final entry in raw.entries) {
      if (entry.key is! String || entry.value is! Map) {
        throw const FormatException('Invalid recurring occurrence history');
      }
      result[entry.key as String] =
          Map<String, dynamic>.from(entry.value as Map);
    }
    return result;
  }

  static List<PersonReference> _decodePeople(Object? raw) {
    if (raw == null) return const <PersonReference>[];
    if (raw is! List) {
      throw const FormatException('Task people must be a list');
    }

    final people = <PersonReference>[];
    final seen = <String>{};
    for (final rawPerson in raw) {
      if (rawPerson is! Map) {
        throw const FormatException('Invalid Task Person reference');
      }

      late final Map<String, dynamic> personJson;
      try {
        personJson = Map<String, dynamic>.from(rawPerson);
      } catch (_) {
        throw const FormatException('Invalid Task Person reference');
      }

      final person = PersonReference.fromJson(personJson);
      if (!seen.add(person.id)) {
        throw const FormatException('Duplicate Person id on Task');
      }
      people.add(person);
    }
    return people;
  }

  Map<String, dynamic> toJson() => {
        ...extensionData,
        'id': id,
        'title': title,
        'description': description,
        'createdAt': createdAt?.toIso8601String(),
        'updatedAt': updatedAt?.toIso8601String(),
        'dueDate': dueDate?.toIso8601String(),
        'allDay': allDay,
        'followUpEnabled': followUpEnabled,
        'followUpDate': followUpDate?.toIso8601String(),
        'tags': tags,
        'category': category,
        if (centerId != null) 'centerId': centerId,
        if (projectId != null) 'projectId': projectId,
        if (categoryId != null) 'categoryId': categoryId,
        'checklist': checklist,
        'checklistEnabled': checklistEnabled,
        if (checklistOccurrences.isNotEmpty)
          'checklistOccurrences': checklistOccurrences.map(
            (key, value) => MapEntry(key, List<String>.of(value)),
          ),
        if (occurrenceHistory.isNotEmpty)
          'occurrenceHistory': occurrenceHistory.map(
            (key, value) => MapEntry(key, Map<String, dynamic>.from(value)),
          ),
        if (notebookKind != null) 'notebookKind': notebookKind!.name,
        'reminderDate': reminderDate?.toIso8601String(),
        if (taskReminders.isNotEmpty)
          'taskReminders': taskReminders.map((item) => item.toJson()).toList(),
        if (nextReminderSequence > 1)
          'nextReminderSequence': nextReminderSequence,
        if (legacyTaskReminderMigrationVersion > 0)
          'legacyTaskReminderMigrationVersion': legacyTaskReminderMigrationVersion,
        if (priority != TaskPriority.none) 'priority': priority.name,
        'archived': archived,
        'trashed': trashed,
        'completed': completed,
        'completedAt': completedAt?.toIso8601String(),
        'followUps': followUps.map((e) => e.toJson()).toList(),
        if (recurrence != null) 'recurrence': recurrence!.toJson(),
        if (people.isNotEmpty)
          'people': people.map((person) => person.toJson()).toList(),
      };

  factory Task.fromJson(Map<String, dynamic> json) {
    var loadedFollowUps = <FollowUp>[];
    if (json['followUps'] is List) {
      loadedFollowUps = (json['followUps'] as List)
          .map((item) => FollowUp.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    }

    final loadedPeople = _decodePeople(json['people']);
    final loadedTaskReminders = <TaskReminder>[];
    final rawTaskReminders = json['taskReminders'];
    if (rawTaskReminders is List) {
      for (final rawReminder in rawTaskReminders) {
        if (rawReminder is Map) {
          loadedTaskReminders.add(
            TaskReminder.fromJson(Map<String, dynamic>.from(rawReminder)),
          );
        }
      }
    }

    final rawLegacyReminderDate = json['reminderDate'];
    final legacyReminderDate = rawLegacyReminderDate == null
        ? null
        : DateTime.tryParse(rawLegacyReminderDate as String);
    final storedSequence = (json['nextReminderSequence'] as num?)?.toInt() ?? 1;
    final sequenceFromJson = storedSequence < 1 ? 1 : storedSequence;
    final storedMigrationVersion =
        (json['legacyTaskReminderMigrationVersion'] as num?)?.toInt() ?? 0;
    var migrationVersion = storedMigrationVersion < 0 ? 0 : storedMigrationVersion;
    if (migrationVersion < 1 && legacyReminderDate != null) {
      if (!loadedTaskReminders.any((item) => item.isLegacyTaskReminder)) {
        final highestSequence = loadedTaskReminders.isEmpty
            ? 0
            : loadedTaskReminders
                .map((item) => item.sequence)
                .reduce((a, b) => a > b ? a : b);
        final migrationSequence = highestSequence + 1 > sequenceFromJson
            ? highestSequence + 1
            : sequenceFromJson;
        final taskTitle = json['title'] as String? ?? '';
        loadedTaskReminders.add(
          TaskReminder(
            id: 'legacy-task-reminder',
            title: 'یادآوری: $taskTitle',
            date: legacyReminderDate,
            sequence: migrationSequence,
            isLegacyTaskReminder: true,
          ),
        );
      }
      migrationVersion = 1;
    }

    final nextReminderSequence = [
      sequenceFromJson,
      if (loadedTaskReminders.isNotEmpty)
        loadedTaskReminders.map((item) => item.sequence).reduce((a, b) => a > b ? a : b) + 1,
    ].reduce((a, b) => a > b ? a : b);
    final legacyFollowUpDate = json['followUpDate'] == null
        ? null
        : DateTime.tryParse(json['followUpDate'] as String);
    final priorityName = json['priority'] as String?;
    final loadedPriority = TaskPriority.values.firstWhere(
      (value) => value.name == priorityName,
      orElse: () => TaskPriority.none,
    );

    return Task(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.tryParse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.tryParse(json['updatedAt'] as String),
      dueDate: json['dueDate'] == null
          ? null
          : DateTime.tryParse(json['dueDate'] as String),
      allDay: json['allDay'] as bool? ?? false,
      followUpEnabled: json['followUpEnabled'] as bool? ??
          loadedFollowUps.isNotEmpty || legacyFollowUpDate != null,
      followUpDate: legacyFollowUpDate,
      tags: (json['tags'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      category: json['category'] as String?,
      centerId: json['centerId'] as String?,
      projectId: json['projectId'] as String?,
      categoryId: json['categoryId'] as String?,
      checklist: (json['checklist'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      checklistEnabled: json['checklistEnabled'] as bool?,
      checklistOccurrences: _decodeChecklistOccurrences(
        json['checklistOccurrences'],
      ),
      occurrenceHistory: _decodeOccurrenceHistory(
        json['occurrenceHistory'],
      ),
      notebookKind: NotebookItemKind.values.cast<NotebookItemKind?>().firstWhere(
            (value) => value?.name == json['notebookKind'],
            orElse: () => null,
          ),
      reminderDate: legacyReminderDate,
      taskReminders: loadedTaskReminders,
      nextReminderSequence: nextReminderSequence,
      legacyTaskReminderMigrationVersion: migrationVersion,
      priority: loadedPriority,
      archived: json['archived'] as bool? ?? false,
      trashed: json['trashed'] as bool? ?? false,
      completed: json['completed'] as bool? ?? false,
      completedAt: json['completedAt'] == null
          ? null
          : DateTime.tryParse(json['completedAt'] as String),
      followUps: loadedFollowUps,
      recurrence: json['recurrence'] is Map
          ? RecurrenceRule.fromJson(
              Map<String, dynamic>.from(json['recurrence'] as Map),
            )
          : null,
      people: loadedPeople,
      extensionData: _decodeExtensionData(json),
    );
  }

  /// Canonical deterministic ordering shared by every Task history surface.
  /// A copy is sorted so callers cannot mutate the persisted source list.
  List<FollowUp> get orderedFollowUps {
    final ordered = List<FollowUp>.of(followUps)
      ..sort(FollowUp.compareNewestFirst);
    return List<FollowUp>.unmodifiable(ordered);
  }

  FollowUp? get lastFollowUp =>
      orderedFollowUps.isEmpty ? null : orderedFollowUps.first;

  DateTime? get lastFollowUpDate => lastFollowUp?.dateTime;

  DateTime? get legacyHomeFollowUpDate =>
      followUps.isEmpty ? followUpDate : lastFollowUpDate;
}
