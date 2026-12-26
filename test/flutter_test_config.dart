import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:arvin/services/task_store.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    await TaskStore.resetTestDatabase();
  });
  tearDown(() async {
    // Close the shared in-memory SQLite executor after the final test in each
    // suite as well as before the next test. A live Drift executor can keep a
    // Flutter test worker's native database isolate alive after all assertions
    // have passed, preventing the shard process from exiting.
    await TaskStore.resetTestDatabase();
  });
  await testMain();
}
