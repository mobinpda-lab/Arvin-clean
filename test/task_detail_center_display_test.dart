import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arvin/models/task.dart';
import 'package:arvin/task_detail_page.dart';

void main() {
  testWidgets('Task Detail resolves the canonical Center after editing a Task',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TaskDetailPage(
          task: Task(
            id: 'task-center-detail',
            title: 'تماس با مشتری',
            centerId: 'center-a',
          ),
          centerTitleForId: (centerId) {
            if (centerId == 'center-a') return 'مرکز فروش';
            if (centerId == 'center-b') return 'مرکز پشتیبانی';
            return null;
          },
          onEdit: (_) async => Task(
            id: 'task-center-detail',
            title: 'تماس با مشتری',
            centerId: 'center-b',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('مرکز فروش'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('task-detail-edit')));
    await tester.pumpAndSettle();

    expect(find.text('مرکز فروش'), findsNothing);
    expect(find.text('مرکز پشتیبانی'), findsOneWidget);
  });
}
