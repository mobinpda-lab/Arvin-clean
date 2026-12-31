import 'package:flutter/material.dart';

import 'task_taxonomy_management_page.dart';
import 'models/goal_project.dart';
import 'projects_page.dart';
import 'project_timeline_page.dart';
import 'services/project_category_store.dart';
import 'services/project_store.dart';
import 'services/task_store.dart';
import 'services/arvin_route_observer.dart';

/// Loads the canonical Project collection before opening the existing
/// [ProjectsPage], then persists every Project lifecycle change through the
/// single canonical [ProjectStore].
class ProjectsLauncher extends StatefulWidget {
  const ProjectsLauncher({
    super.key,
    this.store,
    this.taskStore,
    this.projectCategoryStore,
  });

  final ProjectStore? store;
  final TaskStore? taskStore;
  final ProjectCategoryStore? projectCategoryStore;

  @override
  State<ProjectsLauncher> createState() => _ProjectsLauncherState();
}

class _ProjectsLauncherState extends State<ProjectsLauncher> with RouteAware {
  ModalRoute<void>? _route;
  late final ProjectStore _store = widget.store ?? ProjectStore();
  late final TaskStore _taskStore = widget.taskStore ?? TaskStore();
  late final ProjectCategoryStore _categoryLinks =
      widget.projectCategoryStore ?? ProjectCategoryStore();
  List<ProjectPlan>? _projects;
  List<TaskCategoryOption> _categories = const <TaskCategoryOption>[];
  Map<String, List<String>> _categoryIdsByProject = const {};
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route == null || route == _route) return;
    if (_route != null) arvinRouteObserver.unsubscribe(this);
    _route = route;
    arvinRouteObserver.subscribe(this, route);
  }

  @override
  void didPopNext() {
    _load();
  }

  @override
  void dispose() {
    arvinRouteObserver.unsubscribe(this);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final projects = await _store.load();
      final categories = await _taskStore.loadCategoryOptions();
      final allLinks = await _categoryLinks.loadAllLinks();
      final categoryLinks = <String, List<String>>{
        for (final project in projects)
          project.id: List<String>.unmodifiable(
            allLinks
                .where((link) => link.projectId == project.id)
                .map((link) => link.categoryId),
          ),
      };
      if (!mounted) return;
      setState(() {
        _projects = List<ProjectPlan>.of(projects);
        _categories = categories;
        _categoryIdsByProject = categoryLinks;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _projects = null;
        _loadError = error;
      });
    }
  }

  Future<void> _persist(List<ProjectPlan> projects) async {
    final snapshot = List<ProjectPlan>.of(projects);
    // ProjectStore is the sole writer of Project identity and membership.
    // Unrelated Project edits never replace Project↔Category edges.
    final previousIds = (_projects ?? const <ProjectPlan>[])
        .map((project) => project.id)
        .toSet();
    final nextIds = snapshot.map((project) => project.id).toSet();
    final removedIds = previousIds.difference(nextIds);
    await _store.upsert(snapshot, deleteProjectIds: removedIds);
    if (!mounted) return;
    setState(() => _projects = snapshot);
  }

  Future<void> _createProjectWithCategories(
    ProjectPlan project,
    List<String> categoryIds,
  ) async {
    await _store.upsertWithCategories(project, categoryIds);
    if (!mounted) return;
    setState(() {
      _projects = <ProjectPlan>[...?_projects, project];
      _categoryIdsByProject = {
        ..._categoryIdsByProject,
        project.id: List<String>.unmodifiable(categoryIds),
      };
    });
  }

  Future<void> _editProjectWithCategories(
    ProjectPlan project,
    List<String> categoryIds,
  ) async {
    await _store.upsertWithCategories(project, categoryIds);
    if (!mounted) return;
    setState(() {
      _projects = (_projects ?? const <ProjectPlan>[])
          .map((existing) => existing.id == project.id ? project : existing)
          .toList(growable: false);
      _categoryIdsByProject = {
        ..._categoryIdsByProject,
        project.id: List<String>.unmodifiable(categoryIds),
      };
    });
  }

  Future<void> _persistCategoryLinks(
    String projectId,
    List<String> categoryIds,
  ) async {
    await _categoryLinks.replaceProjectCategories(projectId, categoryIds);
    if (!mounted) return;
    setState(() {
      _categoryIdsByProject = {
        ..._categoryIdsByProject,
        projectId: List<String>.unmodifiable(categoryIds),
      };
    });
  }

  Future<void> _openProjectTimeline(ProjectPlan project) async {
    final tasks = await _taskStore.load();
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProjectTimelinePage(project: project, tasks: tasks),
      ),
    );
    if (!mounted) return;
    await _load();
  }

  Future<void> _manageCategories() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => TaskTaxonomyManagementPage(
          store: _taskStore,
          projectStore: _store,
          projectCategoryStore: _categoryLinks,
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('پروژه‌ها')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('خواندن پروژه‌ها انجام نشد.'),
              const SizedBox(height: 12),
              FilledButton.tonal(
                key: const ValueKey('projects-retry-load'),
                onPressed: _load,
                child: const Text('تلاش دوباره'),
              ),
            ],
          ),
        ),
      );
    }

    final projects = _projects;
    if (projects == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return ProjectsPage(
      projects: projects,
      onChanged: _persist,
      categories: _categories,
      categoryIdsByProject: _categoryIdsByProject,
      onCategoryLinksChanged: _persistCategoryLinks,
      onCreateProjectWithCategories: _createProjectWithCategories,
      onEditProjectWithCategories: _editProjectWithCategories,
      onManageCategories: _manageCategories,
      onOpenTimeline: _openProjectTimeline,
    );
  }
}
