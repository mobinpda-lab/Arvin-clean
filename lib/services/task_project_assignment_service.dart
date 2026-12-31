import '../models/goal_project.dart';
import 'project_store.dart';

/// Coordinates Task → Project assignment through the canonical SQLite store.
/// Project membership and Task.projectId are updated atomically by ProjectStore.
class TaskProjectAssignmentService {
  TaskProjectAssignmentService({
    ProjectStore? store,
    this.lifecycle = const ProjectLifecycleService(),
  }) : store = store ?? ProjectStore();

  final ProjectStore store;
  final ProjectLifecycleService lifecycle;

  Future<List<ProjectPlan>> loadProjects() => store.load();

  Future<ProjectPlan> createProject({required String title, String? id}) async {
    final current = await store.load();
    final createdAt = DateTime.now().microsecondsSinceEpoch;
    final project = ProjectPlan(
      id: id ?? 'project_$createdAt',
      title: title.trim(),
    );
    final next = lifecycle.add(current, project);
    await store.upsert(next);
    return project;
  }

  Future<String?> projectIdForTask(String taskId) async {
    final projects = await store.load();
    for (final project in projects) {
      if (project.itemIds.contains(taskId)) return project.id;
    }
    return null;
  }

  Future<List<ProjectPlan>> assign({
    required String taskId,
    required String? projectId,
  }) async {
    await store.assignTaskMembership(taskId: taskId, projectId: projectId);
    return store.load();
  }
}
