import 'package:shared_preferences/shared_preferences.dart';

import 'package:arvin/services/task_store.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/center_store.dart';

/// Seeds UI tests through the supported one-time legacy-to-SQLite migration.
/// The canonical stores share one in-memory executor, owned by TaskStore.
Future<void> setCanonicalSqliteFixture(Map<String, Object?> values) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  // Task, Project and Center share one canonical test executor; reset it once.
  await TaskStore.resetTestDatabase();
  final preferences = await SharedPreferences.getInstance();
  await preferences.clear();
  for (final entry in values.entries) {
    final value = entry.value;
    if (value is String) {
      await preferences.setString(entry.key, value);
    } else if (value is bool) {
      await preferences.setBool(entry.key, value);
    } else if (value is int) {
      await preferences.setInt(entry.key, value);
    } else if (value is double) {
      await preferences.setDouble(entry.key, value);
    } else if (value is List<String>) {
      await preferences.setStringList(entry.key, value);
    } else {
      throw ArgumentError.value(value, entry.key, 'Unsupported UI test preference value');
    }
  }
  await TaskStore().load();
  await ProjectStore().load();
  await CenterStore().load();
}