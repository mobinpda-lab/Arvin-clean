import 'dart:async';

import 'package:flutter/material.dart';

import 'arvin_colors.dart';

import 'models/goal_project.dart';
import 'models/arvin_center.dart';
import 'models/task.dart';
import 'services/canonical_notebook_repository.dart';
import 'services/center_store.dart';
import 'services/persian_date_formatter.dart';
import 'task_report_page.dart';
import 'widgets/arvin_radio_box.dart';
import 'widgets/arvin_roll_box.dart';
import 'widgets/task_bulk_selection_bar.dart';
import 'widgets/taxonomy_icon_row.dart';
import 'widgets/reusable_multi_select_filter_bottom_sheet.dart';

enum _NotebookInlineTool { none, number, tick, checklist }

class NotebookPage extends StatefulWidget {
  NotebookPage({
    super.key,
    CanonicalNotebookRepository? repository,
  }) : repository = repository ?? CanonicalNotebookRepository();

  final CanonicalNotebookRepository repository;

  @override
  State<NotebookPage> createState() => _NotebookPageState();
}

class _NotebookPageState extends State<NotebookPage> {
  Color get _brand => ArvinColors.notebookOrange;
  Color get _brandSoft => Theme.of(context).brightness == Brightness.dark
      ? ArvinColors.notebookOrangeDarkSoft
      : ArvinColors.notebookOrangeSoft;
  bool _loading = true;
  List<Task> _notes = const [];
  bool _selectionMode = false;
  final Set<String> _selected = <String>{};
  final TextEditingController _search = TextEditingController();
  Set<String> _activeCenterIds = <String>{};
  Set<String> _activeProjectIds = <String>{};
  Set<String> _activeCategories = <String>{};
  Set<String> _activeTags = <String>{};
  List<ArvinCenter> _centers = const [];
  List<ProjectPlan> _projects = const [];
  bool _showTrash = false;

  String _displayTitle(Task note) {
    final manualTitle = note.title.trim();
    if (manualTitle.isNotEmpty) return manualTitle;
    final firstLine = note.description
        .split('\n')
        .map((line) => line.trim())
        .firstWhere((line) => line.isNotEmpty, orElse: () => '');
    return firstLine.isEmpty ? 'یادداشت بدون عنوان' : firstLine;
  }

  List<Task> get _visibleNotes {
    final query = _search.text.trim().toLowerCase();
    return _notes.where((note) {
      if (_activeCenterIds.isNotEmpty) {
        final noteCenterId = note.centerId;
        final matchesCenter = noteCenterId != null
            ? _activeCenterIds.contains(noteCenterId)
            : _projects
                .where((project) => project.itemIds.contains(note.id))
                .expand((project) => project.centerIds)
                .any(_activeCenterIds.contains);
        if (!matchesCenter) return false;
      }
      if (_activeProjectIds.isNotEmpty &&
          !_projects.any((project) =>
              _activeProjectIds.contains(project.id) &&
              project.itemIds.contains(note.id))) {
        return false;
      }
      if (_activeCategories.isNotEmpty &&
          !_activeCategories.contains(note.category?.trim())) {
        return false;
      }
      if (_activeTags.isNotEmpty &&
          !note.tags.any((value) => _activeTags.contains(value.trim()))) {
        return false;
      }
      if (query.isEmpty) return true;
      return _displayTitle(note).toLowerCase().contains(query) ||
          note.description.toLowerCase().contains(query);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final notes = _showTrash
        ? await widget.repository.loadTrashedNotes()
        : await widget.repository.loadNotes();
    final projects = await widget.repository.loadProjects();
    final centers = await CenterStore().load(includeArchived: false);
    if (!mounted) return;
    setState(() {
      _notes = notes;
      _projects = projects;
      _centers = centers;
      _loading = false;
    });
  }

  Future<Set<String>?> _openNotebookDimension({
    required String title,
    required String keyPrefix,
    required List<ReusableFilterOption<String>> options,
    required Set<String> selected,
    required Color accent,
    Future<ReusableFilterOption<String>?> Function(String value)? onCreate,
  }) {
    return ReusableMultiSelectFilterBottomSheet.showMultiSelect<String>(
      context,
      title: title,
      options: options,
      selectedValues: selected,
      accent: accent,
      optionKeyPrefix: keyPrefix,
      onCreate: onCreate,
      createHint: 'نام مورد جدید',
      createLabel: 'افزودن و انتخاب',
    );
  }

  Future<void> _pickNotebookCenter() async {
    final selected = await _openNotebookDimension(
      title: 'انتخاب مرکز',
      keyPrefix: 'notebook-center-filter',
      options: _centers
          .map((center) => ReusableFilterOption<String>(
                value: center.id,
                label: center.name,
              ))
          .toList(growable: false),
      selected: _activeCenterIds,
      accent: _brand,
      onCreate: (name) async {
        final id = 'center-${DateTime.now().microsecondsSinceEpoch}';
        await CenterStore().create(id: id, name: name);
        final createdMatches = (await CenterStore().load(includeArchived: false))
            .where((center) => center.id == id)
            .toList(growable: false);
        if (createdMatches.isEmpty) return null;
        final created = createdMatches.first;
        if (mounted) setState(() => _centers = [..._centers, created]);
        return ReusableFilterOption<String>(value: id, label: created.name);
      },
    );
    if (selected != null && mounted) {
      setState(() => _activeCenterIds = selected);
    }
  }

  Future<void> _pickNotebookProject() async {
    final selected = await _openNotebookDimension(
      title: 'انتخاب پروژه',
      keyPrefix: 'notebook-project-filter',
      options: _projects
          .where((project) => !project.isArchived)
          .map((project) => ReusableFilterOption<String>(
                value: project.id,
                label: project.title,
              ))
          .toList(growable: false),
      selected: _activeProjectIds,
      accent: ArvinColors.project,
      onCreate: (title) async {
        final project = await widget.repository.createProject(title: title);
        if (mounted) setState(() => _projects = [..._projects, project]);
        return ReusableFilterOption<String>(
          value: project.id,
          label: project.title,
        );
      },
    );
    if (selected != null && mounted) {
      setState(() => _activeProjectIds = selected);
    }
  }

  Future<void> _pickNotebookCategory() async {
    final categories = (await widget.repository.loadCategories())
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final selected = await _openNotebookDimension(
      title: 'انتخاب دسته',
      keyPrefix: 'notebook-category-filter',
      options: categories
          .map((value) => ReusableFilterOption<String>(value: value, label: value))
          .toList(growable: false),
      selected: _activeCategories,
      accent: ArvinColors.category,
      onCreate: (name) async {
        final value = await widget.repository.createCategory(name);
        return ReusableFilterOption<String>(value: value, label: value);
      },
    );
    if (selected != null && mounted) {
      setState(() => _activeCategories = selected);
    }
  }

  Future<void> _pickNotebookTag() async {
    final tags = (await widget.repository.loadTags())
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final selected = await _openNotebookDimension(
      title: 'انتخاب برچسب',
      keyPrefix: 'notebook-tag-filter',
      options: tags
          .map((value) => ReusableFilterOption<String>(value: value, label: value))
          .toList(growable: false),
      selected: _activeTags,
      accent: ArvinColors.time,
      onCreate: (name) async {
        final value = await widget.repository.createTag(name);
        return ReusableFilterOption<String>(value: value, label: value);
      },
    );
    if (selected != null && mounted) {
      setState(() => _activeTags = selected);
    }
  }

  void _toggleSelection(String id) {
    setState(() {
      _selectionMode = true;
      if (!_selected.add(id)) {
        _selected.remove(id);
      }
      if (_selected.isEmpty) _selectionMode = false;
    });
  }

  void _clearSelection() {
    setState(() {
      _selected.clear();
      _selectionMode = false;
    });
  }

  void _toggleAll() {
    setState(() {
      final visible = _visibleNotes.map((note) => note.id).toSet();
      final allSelected = visible.isNotEmpty && visible.every(_selected.contains);
      if (allSelected) {
        _selected.removeAll(visible);
      } else {
        _selected.addAll(visible);
      }
      _selectionMode = _selected.isNotEmpty;
    });
  }

  Future<void> _openSelectedReport() async {
    if (_selected.isEmpty) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TaskReportPage(
          tasks: List<Task>.of(_notes),
          initialSelectedIds: Set<String>.of(_selected),
        ),
      ),
    );
  }

  Future<void> _trashSelected() async {
    if (_selected.isEmpty) return;
    final count = _selected.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('انتقال به سطل زباله'),
        content: Text('$count یادداشت انتخاب‌شده منتقل شود؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('لغو'),
          ),
          FilledButton(
            key: const ValueKey('notebook-bulk-trash-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('انتقال'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final changed = await widget.repository.moveSelectedToTrash(_selected);
    if (!mounted) return;
    _clearSelection();
    await _reload();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$changed یادداشت به سطل زباله منتقل شد')),
    );
  }

  Future<void> _moveSelectedToCategory() async {
    if (_selected.isEmpty) return;
    final categories = await widget.repository.loadCategories();
    if (!mounted) return;
    final selected = await showModalBottomSheet<String?>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          children: [
            Text('تغییر دسته یادداشت‌ها', style: Theme.of(sheetContext).textTheme.titleMedium),
            const SizedBox(height: 10),
            ArvinRadioBox(
              label: 'بدون دسته',
              selected: false,
              icon: Icons.folder_off_outlined,
              onTap: () => Navigator.of(sheetContext).pop(''),
            ),
            const SizedBox(height: 8),
            for (final category in categories) ...[
              ArvinRadioBox(
                key: ValueKey('notebook-bulk-category-$category'),
                label: category,
                selected: false,
                icon: Icons.folder_outlined,
                onTap: () => Navigator.of(sheetContext).pop(category),
              ),
              const SizedBox(height: 8),
            ],
            ArvinRadioBox(
              key: const ValueKey('notebook-bulk-category-new'),
              label: 'گزینه جدید',
              newOption: true,

              selected: false,
              onTap: () => Navigator.of(sheetContext).pop('__new_category__'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || selected == null) return;

    String? category = selected;
    if (selected == '__new_category__') {
      var value = '';
      category = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('دسته جدید'),
          content: TextField(
            key: const ValueKey('notebook-bulk-category-new-input'),
            autofocus: true,
            decoration: const InputDecoration(labelText: 'نام دسته'),
            onChanged: (next) => value = next,
            onSubmitted: (next) => Navigator.of(dialogContext).pop(next.trim()),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, value.trim()), child: const Text('ثبت')),
          ],
        ),
      );
      if (!mounted || category == null || category.trim().isEmpty) return;
    }

    final finalCategory = category;
    if (finalCategory.trim().isEmpty) return;
    final changed = await widget.repository.moveSelectedToCategory(_selected, finalCategory);
    if (!mounted) return;
    _clearSelection();
    await _reload();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('دسته برای $changed یادداشت به‌روز شد')),
    );
  }

  Future<void> _addTagsToSelected() async {
    if (_selected.isEmpty) return;
    final knownTags = await widget.repository.loadTags();
    if (!mounted) return;

    final selected = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final working = <String>{};
        return StatefulBuilder(
          builder: (context, setSheetState) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              children: [
                Text('افزودن برچسب', style: Theme.of(sheetContext).textTheme.titleMedium),
                const SizedBox(height: 10),
                for (final tag in knownTags) ...[
                  ArvinRadioBox(
                    key: ValueKey('notebook-bulk-tag-$tag'),
                    label: tag,
                    selected: working.contains(tag),
                    icon: Icons.sell_outlined,
                    onTap: () => setSheetState(() {
                      if (!working.add(tag)) working.remove(tag);
                    }),
                  ),
                  const SizedBox(height: 8),
                ],
                ArvinRadioBox(
                  key: const ValueKey('notebook-bulk-tag-new'),
                  label: 'گزینه جدید',
                  newOption: true,

                  selected: false,
                  onTap: () async {
                    var value = '';
                    final tag = await showDialog<String>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('برچسب جدید'),
                        content: TextField(
                          key: const ValueKey('notebook-bulk-tag-new-input'),
                          autofocus: true,
                          decoration: const InputDecoration(labelText: 'نام برچسب'),
                          onChanged: (next) => value = next,
                          onSubmitted: (next) => Navigator.of(dialogContext).pop(next.trim()),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف')),
                          FilledButton(onPressed: () => Navigator.pop(dialogContext, value.trim()), child: const Text('ثبت')),
                        ],
                      ),
                    );
                    if (!mounted || tag == null || tag.trim().isEmpty) return;
                    final canonicalTag = await widget.repository.createTag(tag.trim());
                    setSheetState(() => working.add(canonicalTag));
                  },
                ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const ValueKey('notebook-bulk-tags-apply'),
                  onPressed: () => Navigator.of(sheetContext).pop(working.toList()..sort()),
                  child: const Text('اعمال'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || selected == null || selected.isEmpty) return;

    final changed = await widget.repository.addTagsToSelected(_selected, selected);
    if (!mounted) return;
    _clearSelection();
    await _reload();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('برچسب‌ها برای $changed یادداشت به‌روز شد')),
    );
  }

  Future<void> _open(
    Task note, {
    bool startEditing = false,
    bool focusChecklistOnOpen = false,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: NotebookEditorPage(
            noteId: note.id,
            repository: widget.repository,
            startEditing: startEditing,
            focusChecklistOnOpen: focusChecklistOnOpen,
          ),
        ),
      ),
    );
    await _reload();
  }

  Future<void> _create() async {
    final note = await widget.repository.createNote(
      title: '',
      notebookKind: NotebookItemKind.note,
      category: _activeCategories.length == 1 ? _activeCategories.single : null,
    );
    if (!mounted) return;
    await _open(note, startEditing: true);
  }

  @override
  Widget build(BuildContext context) {
    final visibleNotes = _visibleNotes;
    final allVisibleSelected = visibleNotes.isNotEmpty &&
        visibleNotes.every((note) => _selected.contains(note.id));
    return Scaffold(
      appBar: AppBar(
        actions: _selectionMode
            ? null
            : [
                IconButton(
                  key: const ValueKey('notebook-trash-view'),
                  tooltip: _showTrash ? 'بازگشت به دفترچه' : 'سطل زباله',
                  icon: Icon(
                    _showTrash
                        ? Icons.menu_book_outlined
                        : Icons.delete_outline,
                  ),
                  onPressed: () async {
                    setState(() {
                      _showTrash = !_showTrash;
                      _selected.clear();
                      _selectionMode = false;
                      _loading = true;
                    });
                    await _reload();
                  },
                ),
              ],
        title: _selectionMode
            ? Text('${_selected.length} انتخاب')
            : const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('دفترچه'),
                  Text(
                    'دفترچه',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
                  ),
                ],
              ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: ArvinColors.surface,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: _brand.withValues(alpha: 0.09),
                          blurRadius: 18,
                          offset: const Offset(0, 5),
                        ),
                      ],
                      border: Border.all(color: ArvinColors.border.withValues(alpha: 0.65)),
                    ),
                    child: TextField(
                      key: const ValueKey('notebook-search'),
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'جستجو در دفترچه',
                        hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: ArvinColors.textSecondary,
                            ),
                        prefixIcon: Icon(Icons.search_rounded, color: _brand),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                key: const ValueKey('notebook-search-clear'),
                                tooltip: 'پاک کردن جستجو',
                                onPressed: () {
                                  _search.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                        filled: true,
                        fillColor: ArvinColors.surface,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: BorderSide(color: _brand, width: 1.4),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: SingleChildScrollView(
                    key: const ValueKey('notebook-filter-ribbon'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 2, 16, 4),
                    child: Row(
                      children: [
                        _NotebookFilterChip(
                          key: const ValueKey('notebook-center-filter'),
                          label: _activeCenterIds.isEmpty
                              ? 'مرکز: همه'
                              : 'مرکز (${_activeCenterIds.length})',
                          icon: Icons.apartment_outlined,
                          accent: _brand,
                          soft: _brandSoft,
                          selected: _activeCenterIds.isNotEmpty,
                          onTap: _pickNotebookCenter,
                        ),
                        const SizedBox(width: 8),
                        _NotebookFilterChip(
                          key: const ValueKey('notebook-project-filter'),
                          label: _activeProjectIds.isEmpty
                              ? 'پروژه: همه'
                              : 'پروژه (${_activeProjectIds.length})',
                          icon: Icons.work_outline_rounded,
                          accent: ArvinColors.project,
                          soft: ArvinColors.projectSoft,
                          selected: _activeProjectIds.isNotEmpty,
                          onTap: _pickNotebookProject,
                        ),
                        const SizedBox(width: 8),
                        _NotebookFilterChip(
                          key: const ValueKey('notebook-category-filter'),
                          label: _activeCategories.isEmpty
                              ? 'دسته: همه'
                              : 'دسته (${_activeCategories.length})',
                          icon: Icons.layers_outlined,
                          accent: ArvinColors.reminder,
                          soft: ArvinColors.reminderSoft,
                          selected: _activeCategories.isNotEmpty,
                          onTap: _pickNotebookCategory,
                        ),
                        const SizedBox(width: 8),
                        _NotebookFilterChip(
                          key: const ValueKey('notebook-tag-filter'),
                          label: _activeTags.isEmpty
                              ? 'برچسب: همه'
                              : 'برچسب (${_activeTags.length})',
                          icon: Icons.sell_outlined,
                          accent: ArvinColors.time,
                          soft: ArvinColors.timeSoft,
                          selected: _activeTags.isNotEmpty,
                          onTap: _pickNotebookTag,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: visibleNotes.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(28, 16, 28, 40),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 148,
                                  height: 132,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Container(
                                        width: 116,
                                        height: 116,
                                        decoration: BoxDecoration(
                                          color: _brandSoft,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      Positioned(
                                        top: 10,
                                        right: 16,
                                        child: Container(
                                          width: 17,
                                          height: 17,
                                          decoration: const BoxDecoration(
                                            color: ArvinColors.reminderSoft,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        bottom: 12,
                                        left: 15,
                                        child: Container(
                                          width: 13,
                                          height: 13,
                                          decoration: const BoxDecoration(
                                            color: ArvinColors.timeSoft,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        width: 76,
                                        height: 88,
                                        decoration: BoxDecoration(
                                          color: ArvinColors.surface,
                                          borderRadius: BorderRadius.circular(20),
                                          border: Border.all(color: _brand.withValues(alpha: 0.18)),
                                          boxShadow: [
                                            BoxShadow(
                                              color: _brand.withValues(alpha: 0.12),
                                              blurRadius: 14,
                                              offset: const Offset(0, 5),
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          Icons.note_alt_rounded,
                                          size: 42,
                                          color: _brand,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _notes.isEmpty
                                      ? 'هنوز یادداشتی ثبت نشده است'
                                      : 'موردی مطابق فیلتر فعلی پیدا نشد',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                        color: ArvinColors.textPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _notes.isEmpty
                                      ? 'ایده‌ها، نکته‌ها و فهرست کارهایت را اینجا بنویس؛ همه‌چیز مرتب و همیشه در دسترس می‌ماند.'
                                      : 'فیلترها را تغییر بده یا جستجو را پاک کن تا یادداشت‌ها دوباره نمایش داده شوند.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: ArvinColors.textSecondary,
                                        height: 1.7,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                          itemCount: visibleNotes.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final note = visibleNotes[index];
                            final selected = _selected.contains(note.id);
                            final preview = note.description.trim().isNotEmpty
                                ? note.description.trim()
                                : note.checklist
                                    .map(_checklistPreviewLabel)
                                    .take(2)
                                    .join(' • ');
                            return Card(
                              key: ValueKey('notebook-note-card-${note.id}'),
                              color: note.isNotebookChecklist
                                  ? ArvinColors.timeSoft
                                  : _brandSoft,
                              child: ListTile(
                                key: ValueKey('notebook-note-${note.id}'),
                                dense: true,
                                visualDensity: const VisualDensity(vertical: -1),
                                leading: _selectionMode
                                    ? Checkbox(
                                        value: selected,
                                        onChanged: (_) =>
                                            _toggleSelection(note.id),
                                      )
                                    : Icon(
                                        note.isNotebookChecklist
                                            ? Icons.checklist_outlined
                                            : Icons.note_alt_outlined,
                                      ),
                                title: Text(_displayTitle(note)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (preview.isNotEmpty)
                                      Text(
                                        preview,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    if (_notebookProjectTitle(note) != null || note.category?.trim().isNotEmpty == true || note.tags.isNotEmpty) ...[
                                      const SizedBox(height: 5),
                                      TaxonomyIconRow(
                                        project: _notebookProjectTitle(note),
                                        category: note.category,
                                        tags: note.tags,
                                        maxTags: 2,
                                      ),
                                    ],
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        Text(
                                          note.category?.trim().isNotEmpty ??
                                                  false
                                              ? note.category!
                                              : 'بدون دسته',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                        Text(
                                          _formatNotebookDate(
                                            note.updatedAt ?? note.createdAt,
                                          ),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                selected: selected,
                                onLongPress: () =>
                                    _toggleSelection(note.id),
                                trailing: _showTrash
                                    ? IconButton(
                                        key: ValueKey(
                                          'notebook-restore-${note.id}',
                                        ),
                                        tooltip: 'بازیابی',
                                        icon: const Icon(Icons.restore),
                                        onPressed: () async {
                                          await widget.repository
                                              .restoreNote(note.id);
                                          await _reload();
                                        },
                                      )
                                    : null,
                                onTap: () => _showTrash
                                    ? null
                                    : _selectionMode
                                        ? _toggleSelection(note.id)
                                        : _open(note),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      bottomNavigationBar: _selectionMode
          ? TaskBulkSelectionBar(
              selectedCount: _selected.length,
              allVisibleSelected: allVisibleSelected,
              onToggleAll: _toggleAll,
              onClearSelection: _clearSelection,
              onTrash: _trashSelected,
              onCategory: _moveSelectedToCategory,
              onTags: _addTagsToSelected,
              onShare: _openSelectedReport,
            )
          : null,
      floatingActionButton: _selectionMode || _showTrash
          ? null
          : FloatingActionButton(
              key: const ValueKey('notebook-create'),
              onPressed: _loading ? null : _create,
              tooltip: 'یادداشت جدید',
              child: const Icon(Icons.add),
            ),
    );
  }

  String? _notebookProjectTitle(Task note) {
    for (final project in _projects) {
      if (!project.isArchived && project.itemIds.contains(note.id)) return project.title;
    }
    return null;
  }

  static String _checklistPreviewLabel(String item) =>
      item.replaceFirst(RegExp(r'^\\[(?:x| )\\]\\s*'), '');

  static const _listDateFormatter = PersianDateFormatter();

  static String _formatNotebookDate(DateTime? value) {
    if (value == null) return '';
    final iranTime = value.toUtc().add(const Duration(hours: 3, minutes: 30));
    return _listDateFormatter.format(
      iranTime,
      usePersianDate: true,
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }
}


class _NotebookFilterChip extends StatelessWidget {
  const _NotebookFilterChip({
    super.key,
    required this.label,
    required this.icon,
    required this.accent,
    required this.soft,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final Color soft;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? soft : ArvinColors.surface,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected ? accent.withValues(alpha: 0.42) : ArvinColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: accent),
              const SizedBox(width: 7),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: selected ? accent : ArvinColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.keyboard_arrow_down_rounded, size: 17, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

class NotebookEditorPage extends StatefulWidget {
  const NotebookEditorPage({
    super.key,
    required this.noteId,
    required this.repository,
    this.startEditing = false,
    this.focusChecklistOnOpen = false,
    this.autosaveDelay = const Duration(milliseconds: 350),
  });

  final String noteId;
  final CanonicalNotebookRepository repository;
  final bool startEditing;
  final bool focusChecklistOnOpen;
  final Duration autosaveDelay;

  @override
  State<NotebookEditorPage> createState() => _NotebookEditorPageState();
}

class _NotebookEditorPageState extends State<NotebookEditorPage> {
  Color get _brand => ArvinColors.notebookOrange;
  Color get _brandSoft => Theme.of(context).brightness == Brightness.dark
      ? ArvinColors.notebookOrangeDarkSoft
      : ArvinColors.notebookOrangeSoft;

  final _title = TextEditingController();
  final _description = TextEditingController();
  final _titleFocus = FocusNode();
  final _descriptionFocus = FocusNode();
  final _titleUndo = UndoHistoryController();
  final _descriptionUndo = UndoHistoryController();
  late final VoidCallback _titleChangedListener;
  late final VoidCallback _descriptionChangedListener;
  TextEditingController? _lastEditedController;
  Timer? _autosaveTimer;
  Task? _note;
  bool _loading = true;
  bool _editing = false;
  bool _saving = false;
  bool _saveRequested = false;
  Completer<void>? _saveCompletion;
  String? _category;
  String? _projectTitle;
  String? _centerName;
  List<String> _tags = [];
  List<String> _legacyChecklist = [];
  _NotebookInlineTool _inlineTool = _NotebookInlineTool.none;
  int _nextInlineNumber = 1;

  UndoHistoryController get _activeUndoController {
    if (_titleFocus.hasFocus) return _titleUndo;
    if (_descriptionFocus.hasFocus) return _descriptionUndo;
    return _lastEditedController == _title ? _titleUndo : _descriptionUndo;
  }

  void _undoCurrentField() {
    final controller = _activeUndoController;
    if (controller.value.canUndo) controller.undo();
  }

  void _redoCurrentField() {
    final controller = _activeUndoController;
    if (controller.value.canRedo) controller.redo();
  }

  @override
  void initState() {
    super.initState();
    _editing = widget.startEditing;
    _lastEditedController = _title;
    _titleChangedListener = () => _lastEditedController = _title;
    _descriptionChangedListener = () => _lastEditedController = _description;
    _title.addListener(_titleChangedListener);
    _description.addListener(_descriptionChangedListener);
    _load();
  }

  Future<void> _load() async {
    final note = await widget.repository.loadNote(widget.noteId);
    if (!mounted) return;
    if (note == null) {
      Navigator.of(context).pop();
      return;
    }

    _note = note;
    _title.text = note.title;
    _description.text = note.description;
    _legacyChecklist = List<String>.of(note.checklist);
    if (_description.text.trim().isEmpty && _legacyChecklist.isNotEmpty) {
      _description.text = _legacyChecklist.map((item) {
        final checked = item.trim().startsWith('[x]');
        return checked ? '[x] ${_checklistLabel(item)}' : '[ ] ${_checklistLabel(item)}';
      }).join('\n');
    }
    _category = note.category;
    _tags = List<String>.of(note.tags);
    final projectId = await widget.repository.projectIdForNote(note.id);
    final projects = await widget.repository.loadProjects();
    for (final project in projects) {
      if (project.id == projectId) {
        _projectTitle = project.title;
        break;
      }
    }
    final centers = await CenterStore().load(includeArchived: false);
    for (final center in centers) {
      if (center.id == note.centerId) {
        _centerName = center.name;
        break;
      }
    }
    _title.addListener(_scheduleAutosave);
    _description.addListener(_scheduleAutosave);
    setState(() => _loading = false);
    if (widget.startEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _editing) _descriptionFocus.requestFocus();
      });
    }
  }

  void _scheduleAutosave() {
    if (!_editing || _loading) return;
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(widget.autosaveDelay, _saveNow);
  }

  Future<void> _saveNow() async {
    if (_note == null) return;
    _autosaveTimer?.cancel();

    final activeSave = _saveCompletion;
    if (activeSave != null) {
      // A newer edit arrived while the previous write was in flight.
      // Queue it and wait until the active save loop has persisted it.
      _saveRequested = true;
      await activeSave.future;
      return;
    }

    final completion = Completer<void>();
    _saveCompletion = completion;
    _saving = true;
    try {
      do {
        _saveRequested = false;
        await widget.repository.updateNote(
          id: widget.noteId,
          title: _title.text,
          description: _description.text,
          checklist: List<String>.of(_legacyChecklist),
        );
      } while (_saveRequested && mounted);
    } finally {
      _saving = false;
      _saveRequested = false;
      _saveCompletion = null;
      completion.complete();
    }
  }

  Future<void> _finishEditing() async {
    await _saveNow();
    if (mounted) setState(() => _editing = false);
  }

  Future<void> _handleBack() async {
    if (_editing) {
      await _saveNow();
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _pickCenter() async {
    final centers = await CenterStore().load(includeArchived: false);
    if (!mounted) return;
    final selected = await ReusableMultiSelectFilterBottomSheet.showSingleSelect<String>(
      context,
      title: 'انتخاب مرکز',
      accent: _brand,
      options: centers
          .map((center) => ReusableFilterOption<String>(
                value: center.id,
                label: center.name,
              ))
          .toList(growable: false),
      selectedValue: _note?.centerId,
      emptyLabel: 'بدون مرکز',
      onCreate: (name) async {
        final id = 'center-${DateTime.now().microsecondsSinceEpoch}';
        await CenterStore().create(id: id, name: name);
        return ReusableFilterOption<String>(value: id, label: name.trim());
      },
    );
    if (!mounted || selected == null) return;
    final centerId = selected.cleared ? null : selected.value;
    final updated = await widget.repository.updateCenter(
      id: widget.noteId,
      centerId: centerId,
    );
    if (!mounted) return;
    final resolved = centers.where((center) => center.id == centerId).toList();
    setState(() {
      _note = updated;
      _centerName = resolved.isEmpty ? null : resolved.first.name;
    });
    if (centerId != null && resolved.isEmpty) {
      final refreshed = await CenterStore().load(includeArchived: false);
      final match = refreshed.where((center) => center.id == centerId).toList();
      if (mounted) setState(() => _centerName = match.isEmpty ? null : match.first.name);
    }
  }

  Future<String?> _promptNewCategory() async {
    var value = '';
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('دسته جدید'),
        content: TextField(
          key: const ValueKey('notebook-category-new-input'),
          autofocus: true,
          decoration: const InputDecoration(labelText: 'نام دسته'),
          onChanged: (next) => value = next,
          onSubmitted: (next) =>
              Navigator.of(dialogContext).pop(next.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('انصراف'),
          ),
          FilledButton(
            key: const ValueKey('notebook-category-new-save'),
            onPressed: () => Navigator.of(dialogContext).pop(value.trim()),
            child: const Text('ثبت'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickCategory() async {
    final categories = await widget.repository.loadCategories();
    if (!mounted) return;
    var selectionMade = false;
    final selected = await showDialog<String?>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('انتخاب دسته'),
        content: ArvinRollBox<String>(
          key: const ValueKey('notebook-category-rollbox'),
          label: 'دسته',
          valueLabel: _category ?? 'بدون دسته',
          items: [
            for (final category in categories)
              ArvinRollItem<String>(
                value: category,
                label: category,
                icon: Icons.folder_outlined,
                color: ArvinColors.category,
              ),
          ],
          icon: Icons.folder_outlined,
          color: ArvinColors.category,
          emptyLabel: 'بدون دسته',
          onCreate: () async {
            final value = await _promptNewCategory();
            if (value == null || value.trim().isEmpty) return null;
            return widget.repository.createCategory(value.trim());
          },
          createLabel: 'ایجاد دسته جدید',
          onSelected: (value) {
            selectionMade = true;
            Navigator.of(dialogContext).pop(value);
          },
        ),
      ),
    );
    if (!mounted || !selectionMade) return;
    final updated = await widget.repository.updateCategory(
      id: widget.noteId,
      category: selected,
    );
    if (!mounted) return;
    setState(() {
      _note = updated;
      _category = updated.category;
    });
  }

  Future<String?> _promptNewProject() async {
    var value = '';
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('پروژه جدید'),
        content: TextField(
          key: const ValueKey('notebook-project-new-input'),
          autofocus: true,
          decoration: const InputDecoration(labelText: 'نام پروژه'),
          onChanged: (next) => value = next,
          onSubmitted: (next) => Navigator.of(dialogContext).pop(next.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('انصراف')),
          FilledButton(
            key: const ValueKey('notebook-project-new-save'),
            onPressed: () => Navigator.of(dialogContext).pop(value.trim()),
            child: const Text('ثبت'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickProject() async {
    final projects = await widget.repository.loadProjects();
    if (!mounted) return;
    final activeProjects = projects.where((project) => !project.isArchived).toList(growable: false);
    var selectionMade = false;
    final selected = await showDialog<String?>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('انتخاب پروژه'),
        content: ArvinRollBox<String>(
          key: const ValueKey('notebook-project-rollbox'),
          label: 'پروژه',
          valueLabel: _projectTitle ?? 'بدون پروژه',
          items: [
            for (final project in activeProjects)
              ArvinRollItem<String>(
                value: project.id,
                label: project.title,
                icon: Icons.work_outline,
                color: ArvinColors.project,
              ),
          ],
          icon: Icons.work_outline,
          color: ArvinColors.project,
          emptyLabel: 'بدون پروژه',
          onCreate: () async {
            final title = await _promptNewProject();
            if (title == null || title.trim().isEmpty) return null;
            final project = await widget.repository.createProject(title: title.trim());
            return project.id;
          },
          createLabel: 'ایجاد پروژه جدید',
          onSelected: (value) {
            selectionMade = true;
            Navigator.of(dialogContext).pop(value);
          },
        ),
      ),
    );
    if (!mounted || !selectionMade) return;
    String? nextProjectId = selected;
    String? nextTitle;
    if (nextProjectId != null) {
      final projectsAfterSelection = await widget.repository.loadProjects();
      for (final project in projectsAfterSelection) {
        if (project.id == nextProjectId) {
          nextTitle = project.title;
          break;
        }
      }
    }
    await widget.repository.updateProject(id: widget.noteId, projectId: nextProjectId);
    if (!mounted) return;
    setState(() {
      _projectTitle = nextTitle;
    });
  }

  Future<String?> _promptNewTag() async {
    var value = '';
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('برچسب جدید'),
        content: TextField(
          key: const ValueKey('notebook-tag-new-input'),
          autofocus: true,
          decoration: const InputDecoration(labelText: 'نام برچسب'),
          onChanged: (next) => value = next,
          onSubmitted: (next) => Navigator.of(dialogContext).pop(next.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('انصراف')),
          FilledButton(
            key: const ValueKey('notebook-tag-new-save'),
            onPressed: () => Navigator.of(dialogContext).pop(value.trim()),
            child: const Text('ثبت'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickTags() async {
    final knownTags = (await widget.repository.loadTags())
        .where((tag) => tag.trim().isNotEmpty)
        .map((tag) => tag.trim())
        .toSet()
        .toList()
      ..sort();
    if (!mounted) return;
    final selected = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('انتخاب برچسب'),
        content: ArvinTagRollBox(
          key: const ValueKey('notebook-tags-rollbox'),
          tags: knownTags,
          selectedTags: _tags,
          onCreate: () async {
            final value = await _promptNewTag();
            if (value == null || value.trim().isEmpty) return null;
            return widget.repository.createTag(value.trim());
          },
          onChanged: (values) => Navigator.of(dialogContext).pop(values),
        ),
      ),
    );
    if (!mounted || selected == null) return;
    final updated = await widget.repository.updateTags(id: widget.noteId, tags: selected);
    if (!mounted) return;
    setState(() => _tags = List<String>.of(updated.tags));
  }

  Future<void> _convertToTask() async {
    if (_note == null) return;
    if (_editing) {
      await _saveNow();
      if (!mounted) return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تبدیل به کار؟'),
        content: const Text(
          'این یادداشت با همان شناسه، پروژه، دسته و برچسب‌ها به کار تبدیل می‌شود.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            key: const ValueKey('notebook-convert-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('تبدیل به کار'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await widget.repository.convertNoteToTask(widget.noteId);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _trashNote() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('انتقال به سطل زباله؟'),
        content: const Text('یادداشت از دفتر حذف می‌شود و در سطل زباله باقی می‌ماند.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            key: const ValueKey('notebook-editor-trash-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('انتقال'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await widget.repository.moveSelectedToTrash(<String>[widget.noteId]);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  String _checklistLabel(String item) => item.replaceFirst(RegExp(r'^\[(?:x| )\]\s*'), '');

  void _toggleInlineTool(_NotebookInlineTool tool) {
    if (!_editing) return;
    setState(() => _inlineTool = _inlineTool == tool ? _NotebookInlineTool.none : tool);
    if (_inlineTool != _NotebookInlineTool.none) _insertInlinePrefix();
  }

  String _inlinePrefix() {
    switch (_inlineTool) {
      case _NotebookInlineTool.number: return '${_nextInlineNumber++}. ';
      case _NotebookInlineTool.tick: return '✓ ';
      case _NotebookInlineTool.checklist: return '[ ] ';
      case _NotebookInlineTool.none: return '';
    }
  }

  void _insertInlinePrefix() {
    final prefix = _inlinePrefix();
    if (prefix.isEmpty) return;
    final selection = _description.selection;
    final start = selection.isValid ? selection.start : _description.text.length;
    final end = selection.isValid ? selection.end : start;
    final text = _description.text;
    _description.value = _description.value.copyWith(
      text: '${text.substring(0, start)}$prefix${text.substring(end)}',
      selection: TextSelection.collapsed(offset: start + prefix.length),
      composing: TextRange.empty,
    );
    _scheduleAutosave();
  }

  void _handleInlineTextChanged() {
    if (!_editing || _inlineTool == _NotebookInlineTool.none) return;
    final text = _description.text;
    final selection = _description.selection;
    if (!text.endsWith('\n')) return;
    if (selection.isValid && selection.baseOffset != text.length) return;
    _insertInlinePrefix();
  }

  Widget _inlineToolButton({required Key key, required String label, required IconData icon, required _NotebookInlineTool tool}) {
    final selected = _inlineTool == tool;
    return FilledButton.tonalIcon(
      key: key,
      onPressed: () => _toggleInlineTool(tool),
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: selected ? Theme.of(context).colorScheme.primaryContainer : null,
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    _title.removeListener(_titleChangedListener);
    _description.removeListener(_descriptionChangedListener);
    _title.dispose();
    _description.dispose();
    _titleFocus.dispose();
    _descriptionFocus.dispose();
    _titleUndo.dispose();
    _descriptionUndo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final noteDate = _note?.updatedAt ?? _note?.createdAt;
    return PopScope(
      canPop: !_editing,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || !_editing) return;
        await _handleBack();
      },
      child: Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          key: const ValueKey('notebook-editor-back'),
          onPressed: _handleBack,
          tooltip: 'بازگشت',
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const SizedBox.shrink(),
        centerTitle: false,
        actions: [
          IconButton(
            key: const ValueKey('notebook-convert-to-task'),
            onPressed: _convertToTask,
            tooltip: 'تبدیل به کار',
            icon: const Icon(Icons.task_alt_outlined),
          ),
          IconButton(
            key: const ValueKey('notebook-editor-trash'),
            onPressed: _trashNote,
            tooltip: 'سطل زباله',
            icon: const Icon(Icons.delete_outline),
          ),
          if (_editing) ...[
            IconButton(
              key: const ValueKey('notebook-editor-undo'),
              onPressed: _undoCurrentField,
              tooltip: 'واگرد',
              icon: const Icon(Icons.undo_outlined),
            ),
            IconButton(
              key: const ValueKey('notebook-editor-redo'),
              onPressed: _redoCurrentField,
              tooltip: 'بازانجام',
              icon: const Icon(Icons.redo_outlined),
            ),
            TextButton(
              key: const ValueKey('notebook-done'),
              onPressed: _finishEditing,
              child: const Text('ذخیره'),
            ),
          ] else
            IconButton(
              key: const ValueKey('notebook-edit'),
              onPressed: () => setState(() => _editing = true),
              tooltip: 'ویرایش',
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            TextField(
              key: const ValueKey('notebook-title'),
              controller: _title,
              focusNode: _titleFocus,
              undoController: _titleUndo,
              readOnly: !_editing,
              maxLines: null,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              decoration: const InputDecoration(
                hintText: 'عنوان',
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(height: 4),
            if (noteDate != null)
              Text(
                _formatEditorDate(noteDate),
                key: const ValueKey('notebook-editor-date'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurfaceVariant
                          .withValues(alpha: 0.72),
                    ),
              ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              key: const ValueKey('notebook-taxonomy-row'),
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton.icon(
                    key: const ValueKey('notebook-center-picker'),
                    onPressed: _pickCenter,
                    icon: Icon(Icons.apartment_outlined, size: 18, color: _brand),
                    label: Text(_centerName ?? 'انتخاب مرکز'),
                    style: TextButton.styleFrom(
                      foregroundColor: _brand,
                      backgroundColor: _brandSoft,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      visualDensity: VisualDensity.standard,
                    ),
                  ),
                  const SizedBox(width: 6),
                  TextButton.icon(
                    key: const ValueKey('notebook-project-picker'),
                    onPressed: _pickProject,
                    icon: const Icon(Icons.work_outline, size: 18, color: ArvinColors.project),
                    label: Text(_projectTitle ?? 'انتخاب پروژه'),
                    style: TextButton.styleFrom(
                      foregroundColor: ArvinColors.projectDark,
                      backgroundColor: ArvinColors.projectSoft,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      visualDensity: VisualDensity.standard,
                    ),
                  ),
                  const SizedBox(width: 6),
                  TextButton.icon(
                    key: const ValueKey('notebook-category-picker'),
                    onPressed: _pickCategory,
                    icon: const Icon(Icons.menu_book_outlined, size: 18, color: ArvinColors.category),
                    label: Text(_category == null || _category!.trim().isEmpty ? 'انتخاب دسته' : _category!),
                    style: TextButton.styleFrom(
                      foregroundColor: ArvinColors.categoryDark,
                      backgroundColor: ArvinColors.categorySoft,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      visualDensity: VisualDensity.standard,
                    ),
                  ),
                  const SizedBox(width: 6),
                  TextButton.icon(
                    key: const ValueKey('notebook-tags-picker'),
                    onPressed: _pickTags,
                    icon: const Icon(Icons.sell_outlined, size: 18, color: ArvinColors.tag),
                    label: Text(_tags.isEmpty ? 'برچسب‌ها' : _tags.map((tag) => '#$tag').join(' ')),
                    style: TextButton.styleFrom(
                      foregroundColor: ArvinColors.tag,
                      backgroundColor: ArvinColors.tagSoft,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      visualDensity: VisualDensity.standard,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 16, thickness: 0.5),
            const SizedBox(height: 4),
            TextField(
              key: const ValueKey('notebook-description'),
              controller: _description,
              focusNode: _descriptionFocus,
              autofocus: widget.startEditing,
              undoController: _descriptionUndo,
              readOnly: !_editing,
              minLines: 12,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              textAlignVertical: TextAlignVertical.top,
              onChanged: (_) => _handleInlineTextChanged(),
              decoration: const InputDecoration(hintText: 'شروع به نوشتن کنید…', border: InputBorder.none, contentPadding: EdgeInsets.zero),
            ),
            const SizedBox(height: 10),
            if (_editing)
              Row(
                key: const ValueKey('notebook-inline-tools'),
                textDirection: TextDirection.rtl,
                children: [
                  Expanded(child: _inlineToolButton(key: const ValueKey('notebook-inline-number'), label: 'شماره', icon: Icons.format_list_numbered_rounded, tool: _NotebookInlineTool.number)),
                  const SizedBox(width: 8),
                  Expanded(child: _inlineToolButton(key: const ValueKey('notebook-inline-tick'), label: 'تیک', icon: Icons.done_rounded, tool: _NotebookInlineTool.tick)),
                  const SizedBox(width: 8),
                  Expanded(child: _inlineToolButton(key: const ValueKey('notebook-inline-checklist'), label: 'چک‌لیست', icon: Icons.checklist_rounded, tool: _NotebookInlineTool.checklist)),
                ],
              ),

        ],
        ),
      ),
      ),
    );
  }

  static const _editorDateFormatter = PersianDateFormatter();

  static String _formatEditorDate(DateTime value) {
    final iranTime = value.toUtc().add(const Duration(hours: 3, minutes: 30));
    final date = _editorDateFormatter.format(
      iranTime,
      usePersianDate: true,
    );
    final time = _editorDateFormatter.toPersianDigits(
      '${iranTime.hour.toString().padLeft(2, '0')}:${iranTime.minute.toString().padLeft(2, '0')}',
    );
    return '$date  $time';
  }
}
