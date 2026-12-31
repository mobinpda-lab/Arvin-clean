import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arvin/follow_up_repository.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/task_store.dart';

void main() {
  setUp(() async {
    await TaskStore.resetTestDatabase();
  });

  test('legacy followUpDate alone never fabricates a FollowUp history record', () async {
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': '[{"id":"t1","title":"کار","followUpDate":"2026-08-14T09:30:00.000"}]',
    });

    const repository = FollowUpRepository();
    final followUps = await repository.loadForTask('t1');

    expect(followUps, isEmpty);
    final task = (await TaskStore().load()).single;
    expect(task.followUpDate, DateTime(2026, 8, 14, 9, 30));
    expect(task.followUps, isEmpty);
  });

  test('appends a FollowUp while preserving the task envelope', () async {
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': '[{"id":"t1","title":"کار","followUpDate":"2026-08-14T09:30:00.000"}]',
    });

    const repository = FollowUpRepository();
    final followUp = FollowUp(
      id: 'f2',
      dateTime: DateTime(2026, 8, 15, 10, 15),
      note: 'تماس مجدد',
      result: 'پاسخ دریافت شد',
      nextFollowUp: DateTime(2026, 8, 20, 10, 15),
    );

    await repository.add('t1', followUp);
    final followUps = await repository.loadForTask('t1');

    expect(followUps, hasLength(1));
    expect(followUps.single.id, 'f2');
    expect((await TaskStore().load()).single.followUpDate, DateTime(2026, 8, 14, 9, 30));
    expect(followUps.last.result, 'پاسخ دریافت شد');
  });

  test('rejects appending a duplicate FollowUp id without changing history', () async {
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': jsonEncode([
        {
          'id': 't1',
          'title': 'کار',
          'followUps': [
            {
              'id': 'f1',
              'dateTime': '2026-08-15T10:15:00.000',
              'note': 'سابقه اصلی',
            },
          ],
        },
      ]),
    });

    const repository = FollowUpRepository();
    final duplicate = FollowUp(
      id: 'f1',
      dateTime: DateTime(2026, 8, 16, 9),
      note: 'نباید جایگزین یا تکرار شود',
    );

    await expectLater(
      repository.add('t1', duplicate),
      throwsA(isA<StateError>()),
    );

    final history = await repository.loadForTask('t1');
    expect(history, hasLength(1));
    expect(history.single.id, 'f1');
    expect(history.single.note, 'سابقه اصلی');
  });

  test('updates one FollowUp without changing siblings or task envelope',
      () async {
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': jsonEncode([
        {
          'id': 't1',
          'title': 'کار',
          'category': 'فروش',
          'followUps': [
            {
              'id': 'f1',
              'dateTime': '2026-08-15T10:15:00.000',
              'note': 'تماس اول',
              'result': null,
              'nextFollowUp': null,
            },
            {
              'id': 'f2',
              'dateTime': '2026-08-20T11:00:00.000',
              'note': 'تماس دوم',
              'result': 'منتظر پاسخ',
              'nextFollowUp': null,
            },
          ],
        },
      ]),
    });

    const repository = FollowUpRepository();
    final edited = FollowUp(
      id: 'f1',
      dateTime: DateTime(2026, 8, 16, 9, 45),
      note: 'تماس اول ویرایش شد',
      result: 'پاسخ دریافت شد',
      nextFollowUp: DateTime(2026, 8, 18, 9, 45),
    );

    await repository.update('t1', edited);

    final followUps = await repository.loadForTask('t1');
    expect(followUps, hasLength(2));
    expect(followUps.first.id, 'f1');
    expect(followUps.first.note, 'تماس اول ویرایش شد');
    expect(followUps.first.result, 'پاسخ دریافت شد');
    expect(followUps.last.id, 'f2');
    expect(followUps.last.note, 'تماس دوم');

    final prefs = await SharedPreferences.getInstance();
    final stored = jsonDecode(prefs.getString('arvin.tasks')!) as List<dynamic>;
    final task = Map<String, dynamic>.from(stored.single as Map);
    expect(task['title'], 'کار');
    expect(task['category'], 'فروش');
  });

  test('completing a FollowUp preserves its full historical record', () async {
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': jsonEncode([
        {
          'id': 't1',
          'title': 'کار',
          'followUps': [
            {
              'id': 'f1',
              'dateTime': '2026-08-15T10:15:00.000',
              'title': 'پیگیری قرارداد',
              'note': 'شرح کامل',
              'result': 'پاسخ دریافت شد',
              'reminderDate': '2026-08-16T09:00:00.000',
              'nextFollowUp': '2026-08-20T10:15:00.000',
              'completed': false,
              'waitingForResponse': true,
              'personIds': ['person-1', 'person-2'],
              'futureMetadata': {
                'origin': 'newer-client',
                'revision': 7,
                'flags': ['kept', 'round-trip'],
              },
            },
          ],
        },
      ]),
    });
    const repository = FollowUpRepository();
    final updated = await repository.setCompleted('t1', 'f1', true);
    expect(updated.completed, isTrue);
    expect(updated.title, 'پیگیری قرارداد');
    expect(updated.dateTime, DateTime(2026, 8, 15, 10, 15));
    expect(updated.note, 'شرح کامل');
    expect(updated.result, 'پاسخ دریافت شد');
    expect(updated.reminderDate, DateTime(2026, 8, 16, 9));
    expect(updated.nextFollowUp, DateTime(2026, 8, 20, 10, 15));
    expect(updated.waitingForResponse, isTrue);
    expect(updated.personIds, ['person-1', 'person-2']);
    expect(updated.extensionData, {
      'futureMetadata': {
        'origin': 'newer-client',
        'revision': 7,
        'flags': ['kept', 'round-trip'],
      },
    });

    final stored = (await repository.loadForTask('t1')).single;
    expect(stored.toJson(), updated.toJson());
    expect(stored.extensionData, updated.extensionData);
  });

  test('update fails when the FollowUp id does not exist', () async {
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': jsonEncode([
        {
          'id': 't1',
          'title': 'کار',
          'followUps': [
            {
              'id': 'f1',
              'dateTime': '2026-08-15T10:15:00.000',
              'note': 'تماس',
              'result': null,
              'nextFollowUp': null,
            },
          ],
        },
      ]),
    });

    const repository = FollowUpRepository();
    final missing = FollowUp(
      id: 'missing',
      dateTime: DateTime(2026, 8, 16, 9),
    );

    expect(
      () => repository.update('t1', missing),
      throwsA(isA<StateError>()),
    );
  });
}
