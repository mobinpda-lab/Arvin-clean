import '../models/goal_project.dart';

/// OR semantics for selections within Home's Project and Category dimensions.
/// The caller composes these dimension predicates with AND.
class HomeFilterMembership {
  const HomeFilterMembership._();

  static const String noProjectId = '__no_project__';

  static bool matchesProjectDimension({
    required String taskId,
    String? taskProjectId,
    required Iterable<ProjectPlan> projects,
    required Set<String> selectedProjectIds,
  }) {
    if (selectedProjectIds.isEmpty) return true;

    // REV10's optional Task.projectId is the canonical direct assignment.
    // Keep reading legacy Project.itemIds during the compatibility period so
    // older Tasks remain filterable without rewriting or losing their links.
    final selectedProjectMatch =
        (taskProjectId != null && selectedProjectIds.contains(taskProjectId)) ||
        projects.any(
          (project) =>
              selectedProjectIds.contains(project.id) &&
              project.itemIds.contains(taskId),
        );
    if (selectedProjectMatch) return true;

    if (!selectedProjectIds.contains(noProjectId)) return false;

    final assignedToAnyProject = taskProjectId != null ||
        projects.any((project) => project.itemIds.contains(taskId));
    return !assignedToAnyProject;
  }

  static bool matchesCategoryDimension({
    required String? taskCategory,
    required Set<String> selectedCategoryNames,
  }) {
    if (selectedCategoryNames.isEmpty) return true;
    final normalized = taskCategory?.trim();
    return normalized != null &&
        normalized.isNotEmpty &&
        selectedCategoryNames.contains(normalized);
  }
}
