import '../backup_manager.dart';
import '../models/goal_project.dart';
import '../models/task.dart';
import 'project_store.dart';
import 'external_calendar_link_store.dart';
import 'task_store.dart';
import 'project_category_store.dart';

/// Thin bridge that keeps Home/backup UI from duplicating Project persistence
/// rules. Tasks remain owned by the existing backup document; Projects are
/// loaded/saved through the canonical ProjectStore only.
class ProjectBackupBridge {
  ProjectBackupBridge({
    ProjectStore? projectStore,
    ArvinBackupManager? backupManager,
    TaskStore? taskStore,
    ProjectCategoryStore? projectCategoryStore,
  })  : projectStore = projectStore ?? ProjectStore(),
        backupManager = backupManager ?? ArvinBackupManager(),
        taskStore = taskStore ?? TaskStore(),
        projectCategoryStore = projectCategoryStore ?? ProjectCategoryStore();

  final ProjectStore projectStore;
  final ArvinBackupManager backupManager;
  final TaskStore taskStore;
  final ProjectCategoryStore projectCategoryStore;

  Future<String?> backup(
    Iterable<Task> tasks, {
    Map<String, dynamic>? settings,
    String? encryptionPassphrase,
  }) async {
    final projects = await projectStore.load();
    final calendarLinks = await ExternalCalendarLinkStore().load();
    final categories = await taskStore.loadCategories();
    final tags = await taskStore.loadTags();
    final people = await taskStore.loadPeopleDirectory();
    final categoryRecords = await taskStore.loadCategoryOptions(includeArchived: true);
    final projectCategoryLinks = await projectCategoryStore.loadAllLinks();
    return backupManager.backupCanonicalTasks(
      tasks,
      settings: settings,
      projects: projects,
      calendarLinks: calendarLinks,
      categories: categories,
      categoryRecords: categoryRecords,
      projectCategoryLinks: projectCategoryLinks,
      tags: tags,
      people: people,
      encryptionPassphrase: encryptionPassphrase,
    );
  }

  Future<void> restoreProjects(CanonicalBackupCandidate candidate) async {
    if (!candidate.hasProjects) return;
    await taskStore.mergeCategoryRecords(
      candidate.categoryRecords ?? const <TaskCategoryOption>[],
    );
    final currentProjects = await projectStore.load();
    final currentTasks = await taskStore.load();
    final backupTaskIds = candidate.tasks.map((task) => task.id).toSet();
    final localOnlyTaskIds = currentTasks
        .map((task) => task.id)
        .where((id) => !backupTaskIds.contains(id))
        .toSet();
    final mergedProjects = ArvinBackupManager.reconcileProjectsById(
      current: currentProjects,
      backup: candidate.projects,
      localOnlyTaskIds: localOnlyTaskIds,
    );
    await projectStore.replaceAll(mergedProjects);
    await projectCategoryStore.mergeLinks(
      candidate.projectCategoryLinks ?? const <ProjectCategoryLink>[],
    );
  }

  Future<List<ProjectPlan>> loadProjects() => projectStore.load();
}
