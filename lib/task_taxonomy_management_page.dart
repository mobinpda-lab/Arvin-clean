import 'package:flutter/material.dart';

import 'models/task.dart';
import 'services/task_store.dart';
import 'services/task_taxonomy_mutation_service.dart';
import 'services/project_store.dart';
import 'services/project_category_store.dart';
import 'models/goal_project.dart';

/// User-facing management for the canonical Task category/tag fields.
///
/// This page owns no taxonomy database. Categories and tags are derived from
/// canonical Tasks. Renames are persisted through [TaskStore], while deletion
/// fails closed whenever a category/tag is still referenced by any canonical
/// Task/Note item.
class TaskTaxonomyManagementPage extends StatefulWidget {
  const TaskTaxonomyManagementPage({
    super.key,
    this.store,
    this.mutationService,
    this.projectStore,
    this.projectCategoryStore,
  });

  final TaskStore? store;
  final TaskTaxonomyMutationService? mutationService;
  final ProjectStore? projectStore;
  final ProjectCategoryStore? projectCategoryStore;

  @override
  State<TaskTaxonomyManagementPage> createState() =>
      _TaskTaxonomyManagementPageState();
}

class _TaskTaxonomyManagementPageState
    extends State<TaskTaxonomyManagementPage> {
  late final TaskStore store;
  late final TaskTaxonomyMutationService mutationService;
  late final ProjectStore projectStore;
  late final ProjectCategoryStore projectCategoryStore;

  List<Task> tasks = const <Task>[];
  List<String> categoryNames = const <String>[];
  List<String> tagNames = const <String>[];
  List<TaskCategoryOption> categoryOptions = const <TaskCategoryOption>[];
  List<ProjectPlan> projectItems = const <ProjectPlan>[];
  Map<String, List<String>> projectIdsByCategory = const {};
  bool loading = true;
  bool saving = false;
  Object? loadFailure;

  @override
  void initState() {
    super.initState();
    store = widget.store ?? TaskStore();
    mutationService =
        widget.mutationService ?? TaskTaxonomyMutationService();
    projectStore = widget.projectStore ?? ProjectStore();
    projectCategoryStore =
        widget.projectCategoryStore ?? ProjectCategoryStore();
    _load();
  }

  Future<void> _load() async {
    try {
      final loaded = await store.load();
      final loadedTags = await store.loadTags();
      // Management includes archived identities so users can restore them;
      // Task/Notebook selectors continue to use the active-only catalog API.
      final loadedCategoryOptions =
          await store.loadCategoryOptions(includeArchived: true);
      final loadedCategories = loadedCategoryOptions
          .map((category) => category.name)
          .toList(growable: false);
      final loadedProjects = await projectStore.load();
      final allLinks = await projectCategoryStore.loadAllLinks();
      final categoryLinks = <String, List<String>>{
        for (final category in loadedCategoryOptions)
          category.id: List<String>.unmodifiable(
            allLinks
                .where((link) => link.categoryId == category.id)
                .map((link) => link.projectId),
          ),
      };
      if (!mounted) return;
      setState(() {
        tasks = List<Task>.of(loaded);
        categoryNames = List<String>.of(loadedCategories);
        tagNames = List<String>.of(loadedTags);
        categoryOptions = loadedCategoryOptions;
        projectItems = loadedProjects;
        projectIdsByCategory = categoryLinks;
        loading = false;
        loadFailure = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        loading = false;
        loadFailure = error;
      });
    }
  }

  Map<String, int> get _categories {
    final counts = <String, int>{};
    for (final category in categoryNames) {
      counts[category] = 0;
    }
    for (final task in tasks) {
      final category = task.category?.trim();
      if (category == null || category.isEmpty) {
        continue;
      }
      counts[category] = (counts[category] ?? 0) + 1;
    }
    return Map<String, int>.fromEntries(
      counts.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    );
  }

  Map<String, int> get _tags {
    final counts = <String, int>{};
    for (final tag in tagNames) {
      counts[tag] = 0;
    }
    for (final task in tasks) {
      for (final raw in task.tags) {
        final tag = raw.trim();
        if (tag.isEmpty) {
          continue;
        }
        counts[tag] = (counts[tag] ?? 0) + 1;
      }
    }
    return Map<String, int>.fromEntries(
      counts.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    );
  }

  Future<String?> _askRename({
    required String title,
    required String current,
    required String inputKey,
  }) async {
    final controller = TextEditingController(text: current);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          key: ValueKey(inputKey),
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'نام جدید',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('لغو'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              Navigator.pop(dialogContext, value.isEmpty ? null : value);
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
    // The dialog route may still be animating out when this Future resolves.
    // Let the short-lived controller be collected with the route instead of
    // disposing it while EditableText is still detaching.
    return result;
  }

  Future<void> _persistMutation(int changed, String successMessage) async {
    if (changed == 0 || saving) return;
    setState(() => saving = true);
    try {
      await store.save(List<Task>.of(tasks));
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (_) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('تغییر ذخیره نشد؛ داده‌های قبلی حفظ شدند'),
          ),
        );
      await _load();
    }
  }

  Future<String?> _askCreate(String title, String inputKey) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          key: ValueKey(inputKey),
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'نام', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('لغو')),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              Navigator.pop(dialogContext, value.isEmpty ? null : value);
            },
            child: const Text('افزودن'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _createCategory() async {
    if (saving) return;
    final value = await _askCreate('دسته جدید', 'taxonomy-category-create-input');
    if (value == null || !mounted) return;
    await store.createCategory(value);
    await _load();
  }

  Future<void> _createTag() async {
    if (saving) return;
    final value = await _askCreate('برچسب جدید', 'taxonomy-tag-create-input');
    if (value == null || !mounted) return;
    await store.createTag(value);
    await _load();
  }

  Future<void> _renameCategory(String category) async {
    if (saving) return;
    final next = await _askRename(
      title: 'تغییر نام دسته',
      current: category,
      inputKey: 'taxonomy-category-rename-input',
    );
    if (next == null || next == category || !mounted) return;
    try {
      // Rename the stable Category identity first. Its ID and Project links
      // remain unchanged; the subsequent Task save updates presentation data.
      await store.renameCategoryCatalog(category, next);
      setState(() {
        final changed = mutationService.renameCategory(
          tasks,
          from: category,
          to: next,
        );
        _pendingChanged = changed;
      });
      final changed = _takePendingChanged();
      await _persistMutation(changed, '$changed مورد به «$next» منتقل شد');
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تغییر نام دسته انجام نشد: $error')),
        );
      }
    }
  }

  void _showDeleteBlocked(TaskTaxonomyDeleteBlocked error) {
    final kind = error.kind == 'category' ? 'دسته' : 'برچسب';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '$kind «${error.value}» در ${error.referenceCount} مورد استفاده می‌شود و قابل حذف نیست. ابتدا موارد را منتقل/تغییرنام دهید.',
          ),
        ),
      );
  }

  Future<void> _deleteCategory(String category) async {
    if (saving) return;
    try {
      mutationService.deleteCategory(tasks, category);
      await store.deleteCategoryCatalog(category);
      await _load();
    } on TaskTaxonomyDeleteBlocked catch (error) {
      _showDeleteBlocked(error);
    }
  }

  Future<void> _restoreCategory(String category) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await store.createCategory(category);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('دسته دوباره فعال شد.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('فعال‌سازی دسته انجام نشد؛ اطلاعات قبلی حفظ شدند.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _renameTag(String tag) async {
    if (saving) return;
    final next = await _askRename(
      title: 'تغییر نام برچسب',
      current: tag,
      inputKey: 'taxonomy-tag-rename-input',
    );
    if (next == null || next == tag || !mounted) return;
    setState(() {
      _pendingChanged = mutationService.renameTag(
        tasks,
        from: tag,
        to: next,
      );
    });
    final changed = _takePendingChanged();
    await _persistMutation(changed, '$changed مورد با برچسب «$next» به‌روز شد');
    await store.renameTagCatalog(tag, next);
  }

  Future<void> _deleteTag(String tag) async {
    if (saving) return;
    try {
      mutationService.deleteTag(tasks, tag);
      await store.deleteTagCatalog(tag);
      await _load();
    } on TaskTaxonomyDeleteBlocked catch (error) {
      _showDeleteBlocked(error);
    }
  }

  int _pendingChanged = 0;
  int _takePendingChanged() {
    final value = _pendingChanged;
    _pendingChanged = 0;
    return value;
  }

  TaskCategoryOption? _categoryOption(String name) {
    for (final category in categoryOptions) {
      if (category.name == name) return category;
    }
    return null;
  }

  String _projectNamesForCategory(String categoryId) {
    final names = <String>[];
    final ids = projectIdsByCategory[categoryId] ?? const <String>[];
    for (final id in ids) {
      for (final project in projectItems) {
        if (project.id == id) {
          names.add(project.title);
          break;
        }
      }
    }
    return names.join('، ');
  }

  Future<void> _manageCategoryProjects(TaskCategoryOption category) async {
    if (saving) return;
    final chosen = <String>{
      ...(projectIdsByCategory[category.id] ?? const <String>[]),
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
              height: 320,
              child: projectItems.isEmpty
                  ? const Center(child: Text('هنوز پروژه‌ای ثبت نشده است.'))
                  : ListView(
                      children: projectItems.map((project) => CheckboxListTile(
                        key: ValueKey('taxonomy-category-project-${project.id}'),
                        value: chosen.contains(project.id),
                        title: Text(project.title),
                        onChanged: saving ? null : (checked) => setDialogState(() {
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
                key: const ValueKey('taxonomy-category-projects-save'),
                onPressed: () => Navigator.pop(dialogContext, chosen),
                child: const Text('ذخیره ارتباط‌ها'),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == null) return;
    setState(() => saving = true);
    try {
      await projectCategoryStore.replaceCategoryProjects(
        category.id,
        selected.toList()..sort(),
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ارتباط پروژه‌ها ذخیره شد؛ موجودیت‌ها حفظ شدند.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ذخیره ارتباط‌ها انجام نشد؛ ارتباط‌های قبلی حفظ شدند.')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget _taxonomyRow({
    required String value,
    required int count,
    required String kind,
    required VoidCallback onRename,
    required VoidCallback onDelete,
    String? detail,
    VoidCallback? onManageLinks,
    bool isArchived = false,
    VoidCallback? onRestore,
  }) {
    return ListTile(
      key: ValueKey('taxonomy-$kind-$value'),
      contentPadding: EdgeInsets.zero,
      title: Text(value),
      subtitle: Text('$count مورد${detail == null || detail.isEmpty ? '' : ' • $detail'}'),
      trailing: Wrap(
        spacing: 2,
        children: [
          IconButton(
            key: ValueKey('taxonomy-$kind-rename-$value'),
            tooltip: 'تغییر نام / انتقال همه موارد',
            onPressed: saving ? null : onRename,
            icon: const Icon(Icons.edit_outlined),
          ),
          if (onManageLinks != null)
            IconButton(
              key: ValueKey('taxonomy-category-links-$value'),
              tooltip: 'مدیریت پروژه‌های مرتبط',
              onPressed: saving ? null : onManageLinks,
              icon: const Icon(Icons.folder_open_outlined),
            ),
          if (isArchived && onRestore != null)
            IconButton(
              key: ValueKey('taxonomy-$kind-restore-$value'),
              tooltip: 'فعال‌سازی دوباره',
              onPressed: saving ? null : onRestore,
              icon: const Icon(Icons.restore),
            )
          else
            IconButton(
              key: ValueKey('taxonomy-$kind-delete-$value'),
              tooltip: 'در حال استفاده است؛ حذف مسدود است',
              onPressed: saving ? null : onDelete,
              icon: const Icon(Icons.delete_outline, color: Colors.grey),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = _categories;
    final tags = _tags;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('دسته‌ها و برچسب‌ها')),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : loadFailure != null
                ? Center(
                    child: FilledButton.icon(
                      key: const ValueKey('taxonomy-retry'),
                      onPressed: () {
                        setState(() => loading = true);
                        _load();
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('تلاش دوباره'),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              key: const ValueKey('taxonomy-create-category'),
                              onPressed: _createCategory,
                              icon: const Icon(Icons.create_new_folder_outlined),
                              label: const Text('دسته جدید'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.icon(
                              key: const ValueKey('taxonomy-create-tag'),
                              onPressed: _createTag,
                              icon: const Icon(Icons.new_label_outlined),
                              label: const Text('برچسب جدید'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: Text(
                            'دسته یا برچسب جدید هنگام ویرایش کار/یادداشت ساخته می‌شود. موردی که در کار یا یادداشت استفاده شده باشد حذف نمی‌شود؛ برای جابه‌جایی امن، آن را تغییرنام/منتقل کنید تا هیچ داده‌ای بی‌دسته یا بی‌برچسب نشود.',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'دسته‌ها',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (categories.isEmpty)
                        const ListTile(
                          key: ValueKey('taxonomy-categories-empty'),
                          contentPadding: EdgeInsets.zero,
                          title: Text('هنوز دسته‌ای استفاده نشده است'),
                        )
                      else
                        ...categories.entries.map(
                          (entry) => _taxonomyRow(
                            value: entry.key,
                            count: entry.value,
                            kind: 'category',
                            onRename: () => _renameCategory(entry.key),
                            onDelete: () => _deleteCategory(entry.key),
                            isArchived: _categoryOption(entry.key)?.isArchived ?? false,
                            onRestore: () => _restoreCategory(entry.key),
                            detail: _categoryOption(entry.key) == null
                                ? null
                                : _projectNamesForCategory(
                                    _categoryOption(entry.key)!.id,
                                  ),
                            onManageLinks: _categoryOption(entry.key) == null
                                ? null
                                : () => _manageCategoryProjects(
                                      _categoryOption(entry.key)!,
                                    ),
                          ),
                        ),
                      const Divider(height: 32),
                      const Text(
                        'برچسب‌ها',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (tags.isEmpty)
                        const ListTile(
                          key: ValueKey('taxonomy-tags-empty'),
                          contentPadding: EdgeInsets.zero,
                          title: Text('هنوز برچسبی استفاده نشده است'),
                        )
                      else
                        ...tags.entries.map(
                          (entry) => _taxonomyRow(
                            value: entry.key,
                            count: entry.value,
                            kind: 'tag',
                            onRename: () => _renameTag(entry.key),
                            onDelete: () => _deleteTag(entry.key),
                          ),
                        ),
                      if (saving) ...[
                        const SizedBox(height: 12),
                        const LinearProgressIndicator(),
                      ],
                    ],
                  ),
      ),
    );
  }
}
