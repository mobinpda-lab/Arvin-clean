import 'package:flutter/material.dart';

import 'models/goal_project.dart';
import 'services/project_category_store.dart';
import 'services/project_store.dart';
import 'services/task_store.dart';

/// Category management over the one canonical Category catalog and the
/// existing Project↔Category relation table.
class CategoryManagementPage extends StatefulWidget {
  const CategoryManagementPage({
    super.key,
    this.taskStore,
    this.projectStore,
    this.projectCategoryStore,
  });

  final TaskStore? taskStore;
  final ProjectStore? projectStore;
  final ProjectCategoryStore? projectCategoryStore;

  @override
  State<CategoryManagementPage> createState() => _CategoryManagementPageState();
}

class _CategoryManagementPageState extends State<CategoryManagementPage> {
  late final TaskStore _categories = widget.taskStore ?? TaskStore();
  late final ProjectStore _projects = widget.projectStore ?? ProjectStore();
  late final ProjectCategoryStore _links =
      widget.projectCategoryStore ?? ProjectCategoryStore();

  List<TaskCategoryOption> _items = const <TaskCategoryOption>[];
  List<ProjectPlan> _projectItems = const <ProjectPlan>[];
  Map<String, List<String>> _projectIdsByCategory = const {};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      final categories = await _categories.loadCategoryOptions(includeArchived: true);
      final projects = await _projects.load();
      final links = <String, List<String>>{};
      for (final category in categories) {
        links[category.id] = await _links.projectIdsForCategory(category.id);
      }
      if (!mounted) return;
      setState(() {
        _items = categories;
        _projectItems = projects;
        _projectIdsByCategory = links;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() { _error = error.toString(); _loading = false; });
    }
  }

  Future<void> _editCategory([TaskCategoryOption? category]) async {
    final controller = TextEditingController(text: category?.name ?? '');
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(category == null ? 'دسته جدید' : 'ویرایش دسته'),
          content: TextField(
            key: const ValueKey('category-name-input'),
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'نام دسته'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('انصراف'),
            ),
            FilledButton(
              key: const ValueKey('category-dialog-save'),
              onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (value == null || value.trim().isEmpty) return;
    try {
      setState(() => _saving = true);
      if (category == null) {
        await _categories.createCategory(value);
      } else {
        await _categories.renameCategoryCatalog(category.name, value);
      }
      await _load();
    } catch (error) {
      _message('ذخیره دسته انجام نشد: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _archiveCategory(TaskCategoryOption category) async {
    try {
      setState(() => _saving = true);
      await _categories.deleteCategoryCatalog(category.name);
      await _load();
      _message('دسته بایگانی شد؛ ارتباط‌ها و اطلاعات قبلی حفظ شدند.');
    } catch (error) {
      _message('بایگانی دسته انجام نشد: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _manageProjects(TaskCategoryOption category) async {
    final chosen = <String>{
      ...(_projectIdsByCategory[category.id] ?? const <String>[]),
    };
    final selected = await showDialog<Set<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text('پروژه‌های دسته «${category.name}»'),
            content: SizedBox(
              width: double.maxFinite,
              height: 340,
              child: _projectItems.isEmpty
                  ? const Center(child: Text('هنوز پروژه‌ای ثبت نشده است.'))
                  : ListView(
                      children: _projectItems.map((project) => CheckboxListTile(
                        key: ValueKey('category-project-${project.id}'),
                        value: chosen.contains(project.id),
                        title: Text(project.title),
                        subtitle: project.isArchived ? const Text('بایگانی‌شده') : null,
                        onChanged: _saving ? null : (checked) => setDialogState(() {
                          if (checked == true) {
                            chosen.add(project.id);
                          } else {
                            chosen.remove(project.id);
                          }
                        }),
                      )).toList(),
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('لغو'),
              ),
              FilledButton(
                key: const ValueKey('category-project-links-save'),
                onPressed: () => Navigator.pop(dialogContext, chosen),
                child: const Text('ذخیره ارتباط‌ها'),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == null) return;
    try {
      setState(() => _saving = true);
      await _links.replaceCategoryProjects(category.id, selected.toList()..sort());
      await _load();
      _message('ارتباط پروژه‌ها ذخیره شد؛ خود پروژه‌ها و دسته‌ها حفظ شدند.');
    } catch (error) {
      _message('ذخیره ارتباط‌ها انجام نشد؛ ارتباط‌های قبلی حفظ شدند: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('مدیریت دسته‌ها')),
        floatingActionButton: FloatingActionButton.extended(
          key: const ValueKey('category-create'),
          onPressed: _saving ? null : () => _editCategory(),
          icon: const Icon(Icons.add),
          label: const Text('دسته جدید'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('بارگذاری دسته‌ها انجام نشد.'),
                        const SizedBox(height: 8),
                        Text(_error!, textAlign: TextAlign.center),
                        FilledButton.tonal(
                          onPressed: _load,
                          child: const Text('تلاش دوباره'),
                        ),
                      ],
                    ),
                  )
                : _items.isEmpty
                    ? const Center(child: Text('هنوز دسته‌ای ثبت نشده است.'))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                        itemCount: _items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final category = _items[index];
                          final projectIds =
                              _projectIdsByCategory[category.id] ?? const <String>[];
                          final projectNames = _projectItems
                              .where((project) => projectIds.contains(project.id))
                              .map((project) => project.title)
                              .toList();
                          return Card(
                            key: ValueKey('category-card-${category.id}'),
                            child: ListTile(
                              title: Text(category.name),
                              subtitle: Text(
                                '${projectIds.length} پروژه'
                                '${category.isArchived ? ' • بایگانی‌شده' : ''}'
                                '${projectNames.isEmpty ? '' : '\n${projectNames.join('، ')}'}',
                              ),
                              isThreeLine: projectNames.isNotEmpty,
                              onTap: _saving || category.isArchived
                                  ? null
                                  : () => _manageProjects(category),
                              trailing: PopupMenuButton<String>(
                                enabled: !_saving,
                                onSelected: (action) {
                                  if (action == 'edit') _editCategory(category);
                                  if (action == 'archive') _archiveCategory(category);
                                  if (action == 'restore') {
                                    _categories.createCategory(category.name).then((_) => _load());
                                  }
                                },
                                itemBuilder: (_) => [
                                  if (!category.isArchived)
                                    const PopupMenuItem(
                                      value: 'edit',
                                      child: Text('ویرایش نام'),
                                    ),
                                  PopupMenuItem(
                                    value: category.isArchived ? 'restore' : 'archive',
                                    child: Text(category.isArchived ? 'فعال‌سازی' : 'بایگانی'),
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
