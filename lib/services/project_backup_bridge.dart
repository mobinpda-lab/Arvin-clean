import '../backup_manager.dart';
import '../models/goal_project.dart';
import '../models/center.dart';
import '../models/task.dart';
import 'project_store.dart';
import 'external_calendar_link_store.dart';
import 'task_store.dart';
import 'project_category_store.dart';
import 'center_store.dart';

/// Thin bridge that keeps Home/backup UI from duplicating Project persistence
/// rules. Tasks remain owned by the existing backup document; Projects are
/// loaded/saved through the canonical ProjectStore only.
class ProjectBackupBridge {
  ProjectBackupBridge({
    ProjectStore? projectStore,
    ArvinBackupManager? backupManager,
    TaskStore? taskStore,
    ProjectCategoryStore? projectCategoryStore,
    CenterStore? centerStore,
  })  : projectStore = projectStore ?? ProjectStore(),
        backupManager = backupManager ?? ArvinBackupManager(),
        taskStore = taskStore ?? TaskStore(),
        projectCategoryStore = projectCategoryStore ?? ProjectCategoryStore(),
        centerStore = centerStore ?? CenterStore();

  final ProjectStore projectStore;
  final ArvinBackupManager backupManager;
  final TaskStore taskStore;
  final ProjectCategoryStore projectCategoryStore;
  final CenterStore centerStore;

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
    final personDirectoryExclusions =
        await taskStore.loadPeopleDirectoryExclusions();
    final categoryRecords = await taskStore.loadCategoryOptions(includeArchived: true);
    final projectCategoryLinks = await projectCategoryStore.loadAllLinks();
    final centers = await centerStore.load();
    final centerProjectLinks = await centerStore.loadAllProjectLinks();
    return backupManager.backupCanonicalTasks(
      tasks,
      settings: settings,
      projects: projects,
      calendarLinks: calendarLinks,
      categories: categories,
      categoryRecords: categoryRecords,
      projectCategoryLinks: projectCategoryLinks,
      centers: centers,
      centerProjectLinks: centerProjectLinks,
      tags: tags,
      people: people,
      personDirectoryExclusions: personDirectoryExclusions,
      encryptionPassphrase: encryptionPassphrase,
    );
  }

  Future<void> restoreProjects(CanonicalBackupCandidate candidate) async {
    if (!candidate.hasProjects && !candidate.hasCenters) return;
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
    if(candidate.hasProjects) await projectStore.replaceAll(mergedProjects);
    if(candidate.projectCategoryLinks!=null) await projectCategoryStore.mergeLinks(candidate.projectCategoryLinks!);
    if (candidate.hasCenters) {
      await centerStore.mergeGraph(
        centers: candidate.centers ?? const <Center>[],
        projectLinks: (candidate.centerProjectLinks ??
                const <Map<String, dynamic>>[])
            .map((link) => <String, String>{
                  'centerId': link['centerId'] as String,
                  'projectId': link['projectId'] as String,
                }),
      );
    }
  }

  Future<List<ProjectPlan>> loadProjects() => projectStore.load();
}
