import '../models/task.dart';
import 'iran_clock.dart';

enum TaskListSort { date, nearestTime, latest, lastFollowUp, title }

/// Stable, non-mutating sorting for canonical Task lists.
class TaskListSortService {
  const TaskListSortService();

  List<Task> sort(
    Iterable<Task> tasks, {
    required TaskListSort by,
    bool descending = false,
    DateTime? now,
  }) {
    final reference = IranClock.wallClockFromStored(now ?? IranClock.wallClockNow());
    final indexed = tasks.toList(growable: false).asMap().entries.toList();
    indexed.sort((left, right) {
      final comparison = switch (by) {
        TaskListSort.date => _compareNullableDate(
            left.value.dueDate,
            right.value.dueDate,
            descending: descending,
          ),
        TaskListSort.nearestTime => _compareNearestTime(
            _nearestRelevantTime(left.value, reference),
            _nearestRelevantTime(right.value, reference),
            reference,
          ),
        TaskListSort.latest => _compareNullableDate(
            _latestMeaningful(left.value),
            _latestMeaningful(right.value),
            descending: descending,
          ),
        TaskListSort.lastFollowUp => _compareNullableDate(
            left.value.lastFollowUpDate,
            right.value.lastFollowUpDate,
            descending: descending,
          ),
        TaskListSort.title => _directional(
            _normalizeTitle(left.value.title)
                .compareTo(_normalizeTitle(right.value.title)),
            descending,
          ),
      };
      if (comparison != 0) return comparison;

      final idComparison = left.value.id.compareTo(right.value.id);
      if (idComparison != 0) return idComparison;
      return left.key.compareTo(right.key);
    });
    return indexed.map((entry) => entry.value).toList(growable: false);
  }

  DateTime? _nearestRelevantTime(Task task, DateTime reference) {
    final candidates = <DateTime>[
      if (task.dueDate != null) task.dueDate!,
      if (task.followUpDate != null) task.followUpDate!,
      if (task.reminderDate != null) task.reminderDate!,
      ...task.taskReminders.map((reminder) => reminder.date),
      for (final followUp in task.followUps) ...[
        followUp.dateTime,
        if (followUp.reminderDate != null) followUp.reminderDate!,
        if (followUp.nextFollowUp != null) followUp.nextFollowUp!,
      ],
    ];
    if (candidates.isEmpty) return null;
    final iranCandidates = candidates
        .map(IranClock.wallClockFromStored)
        .toList(growable: false);

    iranCandidates.sort((left, right) {
      final leftDistance = left.difference(reference).inMicroseconds.abs();
      final rightDistance = right.difference(reference).inMicroseconds.abs();
      if (leftDistance != rightDistance) {
        return leftDistance.compareTo(rightDistance);
      }
      return left.compareTo(right);
    });
    return iranCandidates.first;
  }

  int _compareNearestTime(
    DateTime? left,
    DateTime? right,
    DateTime reference,
  ) {
    if (left == null && right == null) return 0;
    if (left == null) return 1;
    if (right == null) return -1;
    final leftDistance =
        left.difference(reference).inMicroseconds.abs();
    final rightDistance =
        right.difference(reference).inMicroseconds.abs();
    return leftDistance.compareTo(rightDistance);
  }

  int _directional(int value, bool descending) => descending ? -value : value;

  int _compareNullableDate(
    DateTime? left,
    DateTime? right, {
    required bool descending,
  }) {
    if (left == null && right == null) return 0;
    if (left == null) return 1;
    if (right == null) return -1;
    return _directional(left.compareTo(right), descending);
  }

  DateTime? _latestMeaningful(Task task) {
    DateTime? latest;
    for (final value in <DateTime?>[
      task.createdAt,
      task.updatedAt,
      task.lastFollowUpDate,
    ]) {
      if (value != null && (latest == null || value.isAfter(latest))) {
        latest = value;
      }
    }
    return latest;
  }

  String _normalizeTitle(String value) => value.trim().toLowerCase();
}
