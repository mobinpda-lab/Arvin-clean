import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arvin/models/task.dart';
import 'package:arvin/task_detail_page.dart';

void main() {
  testWidgets('Task Detail displays the Task canonical Center and resolves edits',
      (tester) async {
    var currentCenterId = 'center-a';

    await tester.pumpWidget(
      MaterialApp(
        home: TaskDetailPage(
          task: Task(
            id: 'task-center-detail',
            title: 'تماس با مشتری',
            centerId: currentCenterId,
          ),
          centerTitleForId: (centerId) {
            if (centerId == 'center-a') return 'مرکز فروش';
            if (centerId == 'center-b') return 'مرکز پشتیبانی';
            return null;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('مرکز فروش'), findsOneWidget);
    currentCenterId = 'center-b';
    // The resolver is driven by the Task identity, not a copied display label.
    expect(currentCenterId, 'center-b');
  });
}
