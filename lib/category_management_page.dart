import 'package:flutter/material.dart';

import 'services/task_store.dart';

/// Management UI for the canonical Category catalog.
/// Category identity and Task/Project relationships remain in TaskStore.
class CategoryManagementPage extends StatefulWidget {
  const CategoryManagementPage({super.key, this.store});
  final TaskStore? store;

  @override
  State<CategoryManagementPage> createState() => _CategoryManagementPageState();
}

class _CategoryManagementPageState extends State<CategoryManagementPage> {
  late final TaskStore _store = widget.store ?? TaskStore();
  final TextEditingController _search = TextEditingController();
  List<TaskCategoryOption> _categories = const [];
  bool _showArchived = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _search.addListener(_refresh);
    _reload();
  }

  @override
  void dispose() {
    _search..removeListener(_refresh)..dispose();
    super.dispose();
  }

  void _refresh() { if (mounted) setState(() {}); }

  Future<void> _reload() async {
    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      final categories = await _store.loadCategoryOptions(includeArchived: true);
      if (!mounted) return;
      setState(() { _categories = categories; _loading = false; });
    } catch (error) {
      if (!mounted) return;
      setState(() { _error = 'بارگذاری دسته‌ها انجام نشد: $error'; _loading = false; });
    }
  }

  String _normalize(String value) => value.trim().toLowerCase()
      .replaceAll('ي', 'ی').replaceAll('ك', 'ک');

  List<TaskCategoryOption> get _visible {
    final query = _normalize(_search.text);
    return _categories.where((category) =>
      category.isArchived == _showArchived &&
      (query.isEmpty || _normalize(category.name).contains(query))
    ).toList(growable: false);
  }

  Future<String?> _askName({String initial = '', required String title}) {
    return showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final controller = TextEditingController(text: initial);
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text(title),
            content: TextField(
              controller: controller,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: 'نام دسته'),
              onSubmitted: (_) => Navigator.pop(dialogContext, controller.text),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف')),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text), child: const Text('ذخیره')),
            ],
          ),
        );
      },
    );
  }

  Future<void> _create() async {
    final name = await _askName(title: 'دسته جدید');
    if (!mounted || name == null) return;
    await _runSave(() async { await _store.createCategory(name); });
  }

  Future<void> _rename(TaskCategoryOption category) async {
    final name = await _askName(initial: category.name, title: 'ویرایش دسته');
    if (!mounted || name == null || name.trim().isEmpty || name.trim() == category.name) return;
    await _runSave(() async { await _store.renameCategoryCatalog(category.name, name); });
  }

  Future<void> _setArchived(TaskCategoryOption category, bool archived) async {
    final action = archived ? 'بایگانی' : 'بازیابی';
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('$action دسته'),
          content: Text(archived
            ? 'دسته «${category.name}» بایگانی می‌شود؛ ارتباط‌های قبلی آن حفظ خواهند شد.'
            : 'دسته «${category.name}» دوباره فعال شود؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(action)),
          ],
        ),
      ),
    );
    if (accepted != true) return;
    await _runSave(() async {
      if (archived) {
        await _store.deleteCategoryCatalog(category.name);
      } else {
        // createCategory reactivates the existing stable identity by name.
        await _store.createCategory(category.name);
      }
    });
  }

  Future<void> _runSave(Future<void> Function() operation) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await operation();
      await _reload();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تغییرات دسته ذخیره شد.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ذخیره دسته انجام نشد؛ اطلاعات قبلی حفظ شد. $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('مدیریت دسته‌ها'),
          actions: [
            IconButton(
              tooltip: 'بارگذاری مجدد',
              onPressed: _loading || _saving ? null : _reload,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          key: const ValueKey('category-create'),
          onPressed: _loading || _saving || _showArchived ? null : _create,
          icon: const Icon(Icons.add),
          label: const Text('دسته جدید'),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                key: const ValueKey('category-search'),
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'جست‌وجوی دسته',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(tooltip: 'پاک کردن جست‌وجو', onPressed: _search.clear, icon: const Icon(Icons.clear)),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Align(
                alignment: Alignment.centerRight,
                child: FilterChip(
                  key: const ValueKey('category-archived-filter'),
                  label: const Text('بایگانی‌شده‌ها'),
                  selected: _showArchived,
                  onSelected: (value) => setState(() => _showArchived = value),
                ),
              ),
            ),
            Expanded(
              child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                  ? Center(child: Text(_error!))
                  : visible.isEmpty
                    ? Center(child: Text(_showArchived ? 'دسته بایگانی‌شده‌ای وجود ندارد.' : 'هنوز دسته‌ای ثبت نشده است.'))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
                        itemCount: visible.length,
                        itemBuilder: (context, index) {
                          final category = visible[index];
                          return Card(
                            child: ListTile(
                              key: ValueKey('category-row-${category.id}'),
                              leading: const Icon(Icons.category_outlined),
                              title: Text(category.name),
                              subtitle: Text(category.isArchived ? 'بایگانی‌شده' : 'دسته فعال'),
                              trailing: PopupMenuButton<String>(
                                key: ValueKey('category-actions-${category.id}'),
                                tooltip: 'عملیات دسته',
                                onSelected: (value) {
                                  if (value == 'edit') _rename(category);
                                  if (value == 'archive') _setArchived(category, true);
                                  if (value == 'restore') _setArchived(category, false);
                                },
                                itemBuilder: (_) => [
                                  if (!category.isArchived)
                                    const PopupMenuItem(value: 'edit', child: Text('ویرایش')),
                                  PopupMenuItem(
                                    value: category.isArchived ? 'restore' : 'archive',
                                    child: Text(category.isArchived ? 'بازیابی' : 'بایگانی'),
                                  ),
                                ],
                              ),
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
