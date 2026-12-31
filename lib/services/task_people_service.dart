import '../models/person_reference.dart';
import '../models/task.dart';
import 'task_store.dart';

typedef PersonIdFactory = String Function();

/// Task-facing People operations that reuse the existing canonical TaskStore.
///
/// Task links are stored in the canonical `task_people` relation with an offline
/// `person_json` label snapshot; the editable directory is stored in `people`,
/// and Follow-up links remain in `follow_up_people`. This service owns none of
/// those stores and never creates a parallel People persistence path.
class TaskPeopleService {
  TaskPeopleService({
    TaskStore? store,
    PersonIdFactory? personIdFactory,
  })  : _store = store ?? TaskStore(),
        _personIdFactory = personIdFactory ?? _defaultPersonId;

  final TaskStore _store;
  final PersonIdFactory _personIdFactory;

  static String _defaultPersonId() =>
      'arvin-person-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';

  Future<Task> loadRequiredTask(String taskId) async {
    final normalizedTaskId = taskId.trim();
    if (normalizedTaskId.isEmpty) {
      throw ArgumentError.value(taskId, 'taskId', 'Task id must not be empty');
    }

    final tasks = await _store.load();
    final index = tasks.indexWhere((task) => task.id == normalizedTaskId);
    if (index < 0) throw StateError('Task not found: $normalizedTaskId');
    return tasks[index];
  }

  /// Detects duplicate display names without treating a name as identity.
  /// A duplicate may still be added after the UI explicitly confirms that it
  /// represents a distinct person with a new stable ID.
  Future<bool> hasDuplicateDisplayName(String displayName) async {
    final normalized = _normalizeDisplayName(displayName);
    if (normalized.isEmpty) return false;
    final tasks = await _store.load();
    if (tasks.any((task) => task.people.any(
          (person) => _normalizeDisplayName(person.displayName) == normalized,
        ))) {
      return true;
    }
    final directory = await _store.loadPeopleDirectory();
    return directory.any(
      (person) => _normalizeDisplayName(person.displayName) == normalized,
    );
  }

  String _normalizeDisplayName(String value) =>
      PersonReference.normalizeDisplayName(value);

  Future<Task> addLocalPerson({
    required String taskId,
    required String displayName,
    String? personId,
  }) async {
    final normalizedName = displayName.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError.value(
        displayName,
        'displayName',
        'Person display name must not be empty',
      );
    }

    return _store.mutate<Task>((tasks) {
      final index = _requiredTaskIndex(tasks, taskId);
      final task = tasks[index];
      final person = PersonReference(
        id: personId ?? _personIdFactory(),
        displayName: normalizedName,
      );

      if (task.people.any((existing) => existing.id == person.id)) {
        throw StateError('Person already linked to Task: ${person.id}');
      }

      final updated = _withPeople(task, [...task.people, person]);
      tasks[index] = updated;
      return updated;
    });
  }

  Future<Task> removePerson({
    required String taskId,
    required String personId,
  }) async {
    final normalizedPersonId = personId.trim();
    if (normalizedPersonId.isEmpty) {
      throw ArgumentError.value(
        personId,
        'personId',
        'Person id must not be empty',
      );
    }

    return _store.mutate<Task>((tasks) {
      final index = _requiredTaskIndex(tasks, taskId);
      final task = tasks[index];
      if (!task.people.any((person) => person.id == normalizedPersonId)) {
        throw StateError('Person is not linked to Task: $normalizedPersonId');
      }

      final updated = _withPeople(
        task,
        task.people.where((person) => person.id != normalizedPersonId),
      );
      tasks[index] = updated;
      return updated;
    });
  }

  int _requiredTaskIndex(List<Task> tasks, String taskId) {
    final normalizedTaskId = taskId.trim();
    if (normalizedTaskId.isEmpty) {
      throw ArgumentError.value(taskId, 'taskId', 'Task id must not be empty');
    }
    final index = tasks.indexWhere((task) => task.id == normalizedTaskId);
    if (index < 0) throw StateError('Task not found: $normalizedTaskId');
    return index;
  }

  Task _withPeople(Task task, Iterable<PersonReference> people) {
    final json = Map<String, dynamic>.from(task.toJson());
    final next = List<PersonReference>.of(people);
    if (next.isEmpty) {
      json.remove('people');
    } else {
      json['people'] = next.map((person) => person.toJson()).toList();
    }
    return Task.fromJson(json);
  }
}
