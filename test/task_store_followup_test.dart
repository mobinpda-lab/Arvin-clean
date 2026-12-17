import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arvin/models/task.dart';
import 'package:arvin/services/task_store.dart';

void main() {
  test('adds and reloads a real follow-up while preserving legacy scheduling date', () async {
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': '[{"id":"t1","title":"کار","followUpDate":"2026-08-14T09:30:00.000"}]',
    });

    final store = TaskStore();
    final followUp = FollowUp(
      id: 'f2',
      dateTime: DateTime(2026, 8, 15, 10, 15),
      note: 'تماس مجدد',
      result: 'پاسخ دریافت شد',
    );

    await store.addFollowUp('t1', followUp);
    final loaded = await store.loadFollowUps('t1');
    final task = (await store.load()).single;

    expect(loaded, hasLength(1));
    expect(loaded.single.id, 'f2');
    expect(loaded.single.result, 'پاسخ دریافت شد');
    expect(task.followUpDate, DateTime(2026, 8, 14, 9, 30));
    expect(task.followUpEnabled, isTrue);
    expect(task.updatedAt, isNotNull);
  });

  test('throws when adding a follow-up to an unknown task', () async {
    SharedPreferences.setMockInitialValues({'arvin.tasks': '[]'});

    final store = TaskStore();
    final followUp = FollowUp(
      id: 'f1',
      dateTime: DateTime(2026, 8, 15, 10, 15),
    );

    expect(
      () => store.addFollowUp('missing', followUp),
      throwsA(isA<StateError>()),
    );
  });
  test('persists structured waiting-for-response state through canonical SQL storage', () async {
    SharedPreferences.setMockInitialValues({'arvin.tasks': '[]'});
    await TaskStore.resetTestDatabase();
    try {
      final store = TaskStore();
      final task = Task(
        id: 'waiting-sql',
        title: 'منتظر پاسخ',
        followUps: [
          FollowUp(
            id: 'waiting-sql-fu',
            dateTime: DateTime(2026, 10, 15, 10),
            personIds: const ['person-1'],
            waitingForResponse: true,
            nextFollowUp: DateTime(2026, 10, 16, 10),
            reminderDate: DateTime(2026, 10, 15, 18),
          ),
        ],
      );

      await store.save([task]);
      final loaded = (await store.load()).single.followUps.single;

      expect(loaded.waitingForResponse, isTrue);
      expect(loaded.personIds, ['person-1']);
      expect(loaded.nextFollowUp, DateTime(2026, 10, 16, 10));
      expect(loaded.reminderDate, DateTime(2026, 10, 15, 18));
    } finally {
      await TaskStore.resetTestDatabase();
    }
  });

  test('unknown Follow-up metadata survives file-backed SQL close and reopen', () async {
    SharedPreferences.setMockInitialValues({'arvin.tasks': '[]'});
    final directory = await Directory.systemTemp.createTemp('arvin-followup-extension-');
    final file = File('${directory.path}/arvin.sqlite');
    final firstDatabase = NativeDatabase(file);
    final firstStore = TaskStore(executor: firstDatabase);
    await firstStore.save([
      Task(
        id: 'extension-task',
        title: 'حفظ داده آینده',
        followUps: [
          FollowUp(
            id: 'extension-followup-newer',
            dateTime: DateTime(2026, 11, 18, 10),
            extensionData: const <String, dynamic>{
              'futureFollowUpField': {'retained': true, 'revision': 3},
            },
          ),
          FollowUp(
            id: 'extension-followup-older',
            dateTime: DateTime(2026, 11, 17, 10),
            note: 'سابقه قدیمی‌تر',
          ),
        ],
      ),
    ]);
    await firstDatabase.close();

    final reopenedDatabase = NativeDatabase(file);
    try {
      final loaded = (await TaskStore(executor: reopenedDatabase).load()).single;
      expect(loaded.followUps, hasLength(2));
      expect(
        loaded.orderedFollowUps.map((item) => item.id).toList(),
        <String>['extension-followup-newer', 'extension-followup-older'],
      );
      expect(loaded.orderedFollowUps.last.note, 'سابقه قدیمی‌تر');
      expect(
        loaded.orderedFollowUps.first.extensionData['futureFollowUpField'],
        {'retained': true, 'revision': 3},
      );
    } finally {
      await reopenedDatabase.close();
      await directory.delete(recursive: true);
    }
  });
}
