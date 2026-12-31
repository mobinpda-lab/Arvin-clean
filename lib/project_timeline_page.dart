import 'package:flutter/material.dart';

import 'models/goal_project.dart';
import 'models/task.dart';
import 'services/persian_date_formatter.dart';
import 'services/project_timeline_service.dart';
import 'task_timeline_page.dart';

class ProjectTimelinePage extends StatelessWidget {
  const ProjectTimelinePage({
    super.key,
    required this.project,
    required this.tasks,
    this.service = const ProjectTimelineService(),
  });

  final ProjectPlan project;
  final List<Task> tasks;
  final ProjectTimelineService service;
  static const _formatter = PersianDateFormatter();

  Future<void> _openTaskHistory(BuildContext context, Task task) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => TaskTimelinePage(task: task)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = service.build(project: project, tasks: tasks);
    final color = Color(project.colorValue);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('خط زمانی پروژه')),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(project.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                  Text('${result.entries.length} رویداد', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            if (result.legacyUnattributedCount > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('برخی پیگیری‌های قدیمی، اطلاعات پروژه در زمان ثبت را ندارند. برای جلوگیری از انتساب اشتباه، آن‌ها در خط زمانی پروژه نمایش داده نمی‌شوند؛ سوابقشان در خط زمانی کار محفوظ است.'),
                  ),
                ),
              ),
            Expanded(
              child: result.entries.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('هنوز رویدادی با انتساب قطعی به این پروژه ثبت نشده است.', textAlign: TextAlign.center),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: result.entries.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final entry = result.entries[index];
                        final followUp = entry.followUp;
                        final note = followUp.note.trim();
                        final title = followUp.title?.trim();
                        final displayTitle = title?.isNotEmpty == true ? title! : (note.isNotEmpty ? note : 'پیگیری');
                        return Card(
                          key: ValueKey('project-timeline-entry-${followUp.id}'),
                          child: ListTile(
                            leading: const Icon(Icons.history),
                            title: Text(displayTitle),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text('کار: ${entry.task.title}'),
                                Text(_formatter.formatDateTime(followUp.dateTime)),
                                if (note.isNotEmpty && note != displayTitle)
                                  Padding(padding: const EdgeInsets.only(top: 4), child: Text(note)),
                                if (followUp.result?.trim().isNotEmpty == true)
                                  Padding(padding: const EdgeInsets.only(top: 4), child: Text('نتیجه: ${followUp.result}')),
                                if (followUp.waitingForResponse)
                                  const Padding(padding: EdgeInsets.only(top: 4), child: Text('در انتظار پاسخ')),
                              ],
                            ),
                            isThreeLine: true,
                            trailing: const Icon(Icons.chevron_left),
                            onTap: () => _openTaskHistory(context, entry.task),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
