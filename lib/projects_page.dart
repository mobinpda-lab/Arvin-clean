import 'package:flutter/material.dart';

import 'arvin_colors.dart';
import 'models/goal_project.dart';
import 'theme/arvin_design_tokens.dart';
import 'services/task_store.dart';

class ProjectsPage extends StatefulWidget {
  const ProjectsPage({
    super.key,
    required this.projects,
    required this.onChanged,
    this.categories = const <TaskCategoryOption>[],
    this.categoryIdsByProject = const <String, List<String>>{},
    this.onCategoryLinksChanged,
    this.onCreateProjectWithCategories,
    this.onEditProjectWithCategories,
    this.onManageCategories,
    this.onOpenTimeline,
  });

  final List<ProjectPlan> projects;
  final Future<void> Function(List<ProjectPlan>) onChanged;
  final List<TaskCategoryOption> categories;
  final Map<String, List<String>> categoryIdsByProject;
  final Future<void> Function(String projectId, List<String> categoryIds)?
      onCategoryLinksChanged;
  final Future<void> Function(ProjectPlan project, List<String> categoryIds)?
      onCreateProjectWithCategories;
  final Future<void> Function(ProjectPlan project, List<String> categoryIds)?
      onEditProjectWithCategories;
  final VoidCallback? onManageCategories;
  final Future<void> Function(ProjectPlan project)? onOpenTimeline;

  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> {
  static const _service = ProjectLifecycleService();
  late List<ProjectPlan> _projects;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _projects = List<ProjectPlan>.of(widget.projects);
  }

  Future<bool> _commit(List<ProjectPlan> next) async {
    if (_saving) return false;
    setState(() => _saving = true);
    try {
      final snapshot = List<ProjectPlan>.unmodifiable(next);
      await widget.onChanged(snapshot);
      if (!mounted) return true;
      setState(() => _projects = List<ProjectPlan>.of(snapshot));
      return true;
    } catch (_) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('ذخیره پروژه انجام نشد؛ اطلاعات قبلی حفظ شد. دوباره تلاش کنید.'),
          ),
        );
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addProject() async {
    final result = await _editDialog();
    if (result == null) return;
    final now = DateTime.now().microsecondsSinceEpoch.toString();
    final project = ProjectPlan(
      id: 'project-$now',
      title: result.title,
      colorValue: result.colorValue,
    );
    final atomicCreate = widget.onCreateProjectWithCategories;
    if (atomicCreate != null) {
      if (_saving) return;
      setState(() => _saving = true);
      try {
        await atomicCreate(project, result.categoryIds);
        if (mounted) {
          setState(() => _projects = <ProjectPlan>[..._projects, project]);
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: Text('ذخیره پروژه و دسته‌های آن انجام نشد؛ اطلاعات قبلی حفظ شد.'),
              ),
            );
        }
      } finally {
        if (mounted) setState(() => _saving = false);
      }
      return;
    }
    final saved = await _commit(_service.add(_projects, project));
    if (saved &&
        result.categoryIds.isNotEmpty &&
        widget.onCategoryLinksChanged != null) {
      try {
        await widget.onCategoryLinksChanged!(project.id, result.categoryIds);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('پروژه ذخیره شد؛ اتصال دسته‌ها انجام نشد و می‌توانید دوباره تلاش کنید.'),
            ),
          );
        }
      }
    }
  }

  Future<void> _editProject(ProjectPlan project) async {
    final result = await _editDialog(
      project: project,
      selectedCategoryIds:
          widget.categoryIdsByProject[project.id] ?? const <String>[],
    );
    if (result == null) return;

    final editedProjects = _service.edit(
      _projects,
      projectId: project.id,
      title: result.title,
      colorValue: result.colorValue,
    );
    final editedProject = editedProjects.singleWhere(
      (item) => item.id == project.id,
    );
    final atomicEdit = widget.onEditProjectWithCategories;
    if (atomicEdit != null) {
      if (_saving) return;
      setState(() => _saving = true);
      try {
        await atomicEdit(editedProject, result.categoryIds);
        if (mounted) {
          setState(() => _projects = List<ProjectPlan>.of(editedProjects));
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: Text('ویرایش پروژه و دسته‌های آن انجام نشد؛ اطلاعات قبلی حفظ شد.'),
              ),
            );
        }
      } finally {
        if (mounted) setState(() => _saving = false);
      }
      return;
    }

    final saved = await _commit(editedProjects);
    final previousCategoryIds =
        widget.categoryIdsByProject[project.id] ?? const <String>[];
    final nextCategoryIds = result.categoryIds.toSet();
    final linksChanged = previousCategoryIds.toSet().length != nextCategoryIds.length ||
        !previousCategoryIds.toSet().containsAll(nextCategoryIds);
    if (saved && linksChanged && widget.onCategoryLinksChanged != null) {
      try {
        await widget.onCategoryLinksChanged!(project.id, result.categoryIds);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('ارتباط دسته‌ها ذخیره نشد؛ ارتباط‌های قبلی حفظ شدند.'),
            ),
          );
        }
      }
    }
  }

  Future<void> _toggleArchive(ProjectPlan project) async {
    final saved = await _commit(_service.setArchived(
      _projects,
      projectId: project.id,
      isArchived: !project.isArchived,
    ));
    if (!saved || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          project.isArchived
              ? 'پروژه دوباره فعال شد.'
              : 'پروژه بایگانی شد؛ کارهای داخل آن حفظ شدند.',
        ),
      ),
    );
  }

  Future<void> _deleteProject(ProjectPlan project) async {
    final hasCategoryLinks =
        (widget.categoryIdsByProject[project.id] ?? const <String>[]).isNotEmpty;
    if (!project.canDelete || hasCategoryLinks) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasCategoryLinks
                ? 'پروژه به دسته‌ها متصل است؛ ابتدا ارتباط دسته‌ها را بردارید یا پروژه را بایگانی کنید.'
                : 'پروژه دارای کار است و قابل حذف نیست؛ آن را بایگانی کنید یا ابتدا کارها را منتقل کنید.',
          ),
        ),
      );
      return;
    }
    await _commit(_service.delete(_projects, projectId: project.id));
  }

  Future<_ProjectDraft?> _editDialog({
    ProjectPlan? project,
    List<String> selectedCategoryIds = const <String>[],
  }) {
    return showDialog<_ProjectDraft>(
      context: context,
      builder: (context) {
        final controller = TextEditingController(text: project?.title ?? '');
        var colorValue = project?.colorValue ?? defaultProjectColorValue;
        final chosenCategoryIds = <String>{...selectedCategoryIds};
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(project == null ? 'پروژه جدید' : 'ویرایش پروژه'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const ValueKey('project-title-input'),
                  controller: controller,
                  decoration: const InputDecoration(labelText: 'عنوان پروژه'),
                ),
                const SizedBox(height: 16),
                if (widget.categories.isNotEmpty) ...[
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'دسته‌های پروژه',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 150,
                    width: double.maxFinite,
                    child: ListView(
                      children: widget.categories
                          .where((category) => !category.isArchived)
                          .map((category) => CheckboxListTile(
                                key: ValueKey('project-category-${category.id}'),
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                value: chosenCategoryIds.contains(category.id),
                                title: Text(category.name),
                                onChanged: (checked) => setDialogState(() {
                                  if (checked == true) {
                                    chosenCategoryIds.add(category.id);
                                  } else {
                                    chosenCategoryIds.remove(category.id);
                                  }
                                }),
                              ))
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: ArvinSpacing.md),
                ],
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: ArvinColors.projectPalette.map((color) {
                    final value = color.toARGB32();
                    final selected = value == colorValue;
                    return InkWell(
                      key: ValueKey('project-color-$value'),
                      onTap: () => setDialogState(() => colorValue = value),
                      borderRadius: BorderRadius.circular(ArvinRadius.pill),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(
                                  color: Theme.of(context).colorScheme.onSurface,
                                  width: 3,
                                )
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('لغو'),
              ),
              FilledButton(
                key: const ValueKey('project-dialog-save'),
                onPressed: () {
                  final title = controller.text.trim();
                  if (title.isEmpty) return;
                  Navigator.pop(
                    context,
                    _ProjectDraft(
                      title: title,
                      colorValue: colorValue,
                      categoryIds: chosenCategoryIds.toList()..sort(),
                    ),
                  );
                },
                child: const Text('ذخیره'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
      appBar: AppBar(
        title: const Text('پروژه‌ها'),
        actions: [
          if (widget.onManageCategories != null)
            IconButton(
              key: const ValueKey('projects-manage-categories'),
              tooltip: 'مدیریت دسته‌ها',
              onPressed: widget.onManageCategories,
              icon: const Icon(Icons.category_outlined),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('projects-add'),
        onPressed: _saving ? null : _addProject,
        icon: const Icon(Icons.add),
        label: const Text('پروژه جدید'),
      ),
      body: _projects.isEmpty
          ? const Center(child: Text('هنوز پروژه‌ای ساخته نشده است.'))
          : ListView.separated(
              padding: const EdgeInsets.all(ArvinSpacing.lg),
              itemCount: _projects.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final project = _projects[index];
                final color = Color(project.colorValue);
                return Card(
                  key: ValueKey('project-card-${project.id}'),
                  color: color.withValues(alpha: project.isArchived ? 0.05 : 0.10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: color.withValues(alpha: project.isArchived ? 0.25 : 0.5),
                    ),
                  ),
                  child: ListTile(
                    key: ValueKey('project-open-timeline-${project.id}'),
                    onTap: widget.onOpenTimeline == null
                        ? null
                        : () { widget.onOpenTimeline!(project); },
                    leading: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: project.isArchived ? Colors.grey : color,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    title: Text(
                      project.title,
                      style: TextStyle(
                        color: project.isArchived ? Colors.grey.shade700 : null,
                      ),
                    ),
                    subtitle: Text(
                      project.isArchived
                          ? '${project.itemIds.length} مورد • بایگانی‌شده'
                          : '${project.itemIds.length} مورد',
                    ),
                    trailing: Wrap(
                      children: [
                        IconButton(
                          key: ValueKey('project-edit-${project.id}'),
                          tooltip: 'ویرایش',
                          onPressed: _saving ? null : () => _editProject(project),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          key: ValueKey('project-archive-${project.id}'),
                          tooltip: project.isArchived ? 'فعال‌سازی دوباره' : 'بایگانی',
                          onPressed: _saving ? null : () => _toggleArchive(project),
                          icon: Icon(
                            project.isArchived
                                ? Icons.unarchive_outlined
                                : Icons.archive_outlined,
                          ),
                        ),
                        IconButton(
                          key: ValueKey('project-delete-${project.id}'),
                          tooltip: project.canDelete &&
                                  (widget.categoryIdsByProject[project.id] ??
                                          const <String>[])
                                      .isEmpty
                              ? 'حذف'
                              : 'ابتدا ارتباط‌ها را بردارید یا پروژه را بایگانی کنید',
                          onPressed: _saving ? null : () => _deleteProject(project),
                          icon: Icon(
                            Icons.delete_outline,
                            color: project.canDelete &&
                                  (widget.categoryIdsByProject[project.id] ??
                                          const <String>[])
                                      .isEmpty
                              ? null
                              : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      ),
    );
  }
}

class _ProjectDraft {
  const _ProjectDraft({
    required this.title,
    required this.colorValue,
    this.categoryIds = const <String>[],
  });

  final String title;
  final int colorValue;
  final List<String> categoryIds;
}
