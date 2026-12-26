import 'package:arvin/models/task.dart';
import 'package:arvin/services/task_report_pdf_renderer.dart';
import 'package:arvin/services/work_agenda_projection.dart';
import 'package:arvin/services/work_agenda_report_adapter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('agenda reason labels stay explicit and Jalali/Persian', () {
    final event = WorkAgendaEvent(
      kind: WorkAgendaEventKind.taskReminder,
      at: DateTime(2026, 8, 29, 9, 15),
      followUpId: 'fu-1',
    );

    expect(
      TaskReportPdfRenderer.agendaEventLabel(event),
      'یادآوری کار: شنبه ۷ شهریور ۱۴۰۵ _ ۰۹:۱۵',
    );
  });

  test('PDF agenda label uses canonical independent reminder title', () {
    final event = WorkAgendaEvent(
      kind: WorkAgendaEventKind.taskReminder,
      at: DateTime(2026, 8, 29, 9, 15),
      reminderId: 'reminder-pdf',
      reminderTitle: 'ارسال نسخه نهایی',
    );

    expect(
      TaskReportPdfRenderer.agendaEventLabel(event),
      'ارسال نسخه نهایی: شنبه ۷ شهریور ۱۴۰۵ _ ۰۹:۱۵',
    );
  });

  test('existing PDF renderer builds grouped Work Agenda bytes', () async {
    final task = Task(
      id: 'task-1',
      title: 'تحویل قرارداد',
      description: 'نسخه نهایی',
      dueDate: DateTime(2026, 8, 29, 10),
      reminderDate: DateTime(2026, 8, 29, 9),
      followUps: [
        FollowUp(
          id: 'fu-1',
          dateTime: DateTime(2026, 8, 28, 12),
          nextFollowUp: DateTime(2026, 8, 29, 11),
          reminderDate: DateTime(2026, 8, 29, 10, 30),
        ),
      ],
    );
    final report = const WorkAgendaReportAdapter().forDay(
      [task],
      day: DateTime(2026, 8, 29),
      generatedAt: DateTime(2026, 8, 29, 8),
    );
    expect(report.days, hasLength(1));
    expect(report.days.single.items.single.events, hasLength(2));

    // Exercise the production Vazirmatn font path for Persian PDF content.
    final renderer = TaskReportPdfRenderer();
    final bytes = await renderer.buildWorkAgenda(report);

    expect(bytes.length, greaterThan(100));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
