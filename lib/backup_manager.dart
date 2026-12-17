import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'backup_service.dart';
import 'models/goal_project.dart';
import 'models/center.dart';
import 'models/person_reference.dart';
import 'models/task.dart';
import 'services/project_plan_codec.dart';
import 'services/calendar_sync_plan_service.dart';
import 'services/task_store.dart';
import 'services/project_category_store.dart';

typedef CanonicalBackupCandidate = ({
  List<Task> tasks,
  Map<String, dynamic>? settings,
  List<ProjectPlan> projects,
  bool hasProjects,
  List<ExternalCalendarEventLink>? calendarLinks,
  List<String>? categories,
  List<TaskCategoryOption>? categoryRecords,
  List<ProjectCategoryLink>? projectCategoryLinks,
  List<Center>? centers,
  List<Map<String, dynamic>>? centerProjectLinks,
  bool hasCenters,
  List<String>? tags,
  List<PersonReference>? people,
  bool hasPeople,
  List<Map<String, String>>? personDirectoryExclusions,
  bool hasPersonDirectoryExclusions,
});

/// Coordinates the portable backup format with Arvin's local task storage.
///
/// This class deliberately keeps the backup document independent from the UI,
/// so the same format can later be used by scheduled backups and restore on a
/// different device.
/// Wraps a multi-store restore so a failed later stage triggers restoration
/// of the pre-restore snapshot. The emergency backup remains available if that
/// restoration itself fails.
class RestoreExecutionFailure implements Exception {
  const RestoreExecutionFailure({
    required this.recoveryBackup,
    required this.restoreError,
    this.rollbackError,
  });

  final String recoveryBackup;
  final Object restoreError;
  final Object? rollbackError;

  bool get rolledBack => rollbackError == null;

  @override
  String toString() => rolledBack
      ? 'Restore failed; the previous state was restored.'
      : 'Restore and automatic rollback failed; recovery backup: $recoveryBackup';
}

Future<T> runRestoreWithRollback<T>({
  required String recoveryBackup,
  required Future<T> Function() apply,
  required Future<void> Function() rollback,
}) async {
  try {
    return await apply();
  } catch (restoreError) {
    try {
      await rollback();
    } catch (rollbackError) {
      throw RestoreExecutionFailure(
        recoveryBackup: recoveryBackup,
        restoreError: restoreError,
        rollbackError: rollbackError,
      );
    }
    throw RestoreExecutionFailure(
      recoveryBackup: recoveryBackup,
      restoreError: restoreError,
    );
  }
}

class ArvinBackupManager {
  ArvinBackupManager({
    ArvinBackupService? service,
    this.projectCodec = const ProjectPlanCodec(),
  }) : service = service ?? ArvinBackupService();

  static const String directoryKey = 'arvin.backup.directory';
  final ArvinBackupService service;
  final ProjectPlanCodec projectCodec;

  /// Reconciles backup records by canonical Task ID. Matching records are
  /// updated from the backup; backup-only records are appended; local-only
  /// records remain untouched. Titles and dates are never used as identity.
  static List<Task> reconcileTasksById({
    required Iterable<Task> current,
    required Iterable<Task> backup,
  }) {
    final result = List<Task>.of(current);
    final indexById = <String, int>{};
    for (var index = 0; index < result.length; index++) {
      indexById[result[index].id] = index;
    }
    for (final incoming in backup) {
      final existingIndex = indexById[incoming.id];
      if (existingIndex == null) {
        indexById[incoming.id] = result.length;
        result.add(incoming);
      } else {
        result[existingIndex] = incoming;
      }
    }
    return List<Task>.unmodifiable(result);
  }

  /// Merges Projects by canonical ID while retaining local-only Projects.
  /// For a matching Project, backup fields win, but memberships of local-only
  /// Tasks are retained so importing another device cannot orphan local work.
  static List<ProjectPlan> reconcileProjectsById({
    required Iterable<ProjectPlan> current,
    required Iterable<ProjectPlan> backup,
    required Set<String> localOnlyTaskIds,
  }) {
    final currentById = <String, ProjectPlan>{
      for (final project in current) project.id: project,
    };
    final result = <ProjectPlan>[];
    final seen = <String>{};
    for (final incoming in backup) {
      final existing = currentById[incoming.id];
      final merged = existing == null
          ? incoming
          : incoming.copyWith(
              itemIds: <String>{
                ...incoming.itemIds,
                ...existing.itemIds.where(localOnlyTaskIds.contains),
              },
            );
      result.add(merged);
      seen.add(incoming.id);
    }
    for (final existing in current) {
      if (seen.add(existing.id)) result.add(existing);
    }
    return List<ProjectPlan>.unmodifiable(result);
  }

  Future<void> setDirectory(String? uri) async {
    final prefs = await SharedPreferences.getInstance();
    if (uri == null || uri.isEmpty) {
      await prefs.remove(directoryKey);
    } else {
      await prefs.setString(directoryKey, uri);
    }
  }

  Future<String?> getDirectory() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(directoryKey);
  }

  Future<String?> chooseAndRememberDirectory() async {
    final uri = await service.chooseDirectory();
    if (uri == null || uri.isEmpty) return null;
    await setDirectory(uri);
    return uri;
  }

  Future<String?> backupTasks(
    List<Map<String, dynamic>> tasks, {
    Map<String, dynamic>? settings,
    List<Map<String, dynamic>>? projects,
    List<Map<String, dynamic>>? calendarLinks,
    List<String>? categories,
    List<Map<String, dynamic>>? categoryRecords,
    List<Map<String, dynamic>>? projectCategoryLinks,
    List<Map<String, dynamic>>? centers,
    List<Map<String, dynamic>>? centerProjectLinks,
    List<String>? tags,
    List<Map<String, dynamic>>? peopleDirectory,
    List<Map<String, dynamic>>? personDirectoryExclusions,
    String? encryptionPassphrase,
  }) async {
    final directory = await getDirectory();
    if (directory == null || directory.isEmpty) return null;

    final fileName = service.createBackupFileName(DateTime.now());
    await service.writeBackup(
      directoryUri: directory,
      payload: <String, dynamic>{
        'tasks': tasks,
        if (settings != null) 'settings': Map<String, dynamic>.from(settings),
        if (projects != null) 'projects': projects,
        if (calendarLinks != null) 'calendarLinks': calendarLinks,
        if (categories != null) 'categories': categories,
        if (categoryRecords != null) 'categoryRecords': categoryRecords,
        if (projectCategoryLinks != null) 'projectCategoryLinks': projectCategoryLinks,
        if (centers != null) 'centers': centers,
        if (centerProjectLinks != null) 'centerProjectLinks': centerProjectLinks,
        if (tags != null) 'tags': tags,
        if (peopleDirectory != null) 'peopleDirectory': peopleDirectory,
        if (personDirectoryExclusions != null)
          'personDirectoryExclusions': personDirectoryExclusions,
      },
      fileName: fileName,
      encryptionPassphrase: encryptionPassphrase,
    );
    return fileName;
  }

  /// Serializes the complete canonical Task shape into the existing Arvin
  /// backup document. Optional settings, Projects, and Calendar link metadata
  /// ride in the same backward-compatible document; no second backup format is created.
  Future<String?> backupCanonicalTasks(
    Iterable<Task> tasks, {
    Map<String, dynamic>? settings,
    Iterable<ProjectPlan>? projects,
    Iterable<ExternalCalendarEventLink>? calendarLinks,
    Iterable<String>? categories,
    Iterable<TaskCategoryOption>? categoryRecords,
    Iterable<ProjectCategoryLink>? projectCategoryLinks,
    Iterable<Center>? centers,
    Iterable<Map<String, dynamic>>? centerProjectLinks,
    Iterable<String>? tags,
    Iterable<PersonReference>? people,
    Iterable<Map<String, String>>? personDirectoryExclusions,
    String? encryptionPassphrase,
  }) {
    return backupTasks(
      tasks.map((task) => task.toJson()).toList(growable: false),
      settings: settings,
      projects: projects == null ? null : projectCodec.encodeList(projects),
      calendarLinks: calendarLinks?.map(_encodeCalendarLink).toList(growable: false),
      categories: categories?.toList(growable: false),
      categoryRecords: categoryRecords
          ?.map((category) => <String, dynamic>{
                'id': category.id,
                'name': category.name,
                'legacyName': category.legacyName ?? category.name,
                'isArchived': category.isArchived,
              })
          .toList(growable: false),
      projectCategoryLinks: projectCategoryLinks?.map((link)=>link.toJson()).toList(growable:false),
      centers: centers?.map((c)=><String,dynamic>{'id':c.id,'name':c.name,'isArchived':c.isArchived,'createdAt':c.createdAt.toUtc().toIso8601String(),'updatedAt':c.updatedAt.toUtc().toIso8601String()}).toList(growable:false),
      centerProjectLinks: centerProjectLinks?.map((v)=>Map<String,dynamic>.from(v)).toList(growable:false),
      tags: tags?.toList(growable: false),
      peopleDirectory: people?.map((person) => person.toJson()).toList(growable: false),
      personDirectoryExclusions: personDirectoryExclusions
          ?.map((entry) => <String, dynamic>{
                'personId': entry['personId'],
                'excludedAt': entry['excludedAt'],
              })
          .toList(growable: false),
      encryptionPassphrase: encryptionPassphrase,
    );
  }

  Future<Map<String, dynamic>?> restoreBackup({String? passphrase}) =>
      service.readBackup(passphrase: passphrase);

  /// Decodes one portable backup selection into a candidate without mutating
  /// local storage. The same read yields canonical tasks, optional settings,
  /// and canonical Projects so the UI can validate and confirm restore once.
  Future<CanonicalBackupCandidate?> restoreCanonicalBackup({
    String? passphrase,
  }) async {
    final document = await restoreBackup(passphrase: passphrase);
    if (document == null) return null;

    final tasks = _decodeCanonicalTasks(document);
    final projects = _decodeCanonicalProjects(document);
    final calendarLinks = _decodeCalendarLinks(document);
    final categories = _decodeCatalog(document, 'categories', 'Category');
    final categoryRecords = _decodeCategoryRecords(document);
    final projectCategoryLinks = _decodeProjectCategoryLinks(document);
    final centers = _decodeCenters(document);
    // When a backup explicitly carries the Center catalog, every incoming
    // Task reference must resolve inside that same portable graph. Older
    // backups without the catalog remain backward-compatible and untouched.
    if (document.containsKey('centers')) {
      final centerIds = centers.map((center) => center.id).toSet();
      for (final task in tasks) {
        final centerId = task.centerId?.trim();
        if (centerId != null &&
            centerId.isNotEmpty &&
            !centerIds.contains(centerId)) {
          throw FormatException(
            'Task ${task.id} references a Center missing from the backup catalog: $centerId',
          );
        }
      }
    }
    final centerProjectLinks = _decodeCenterProjectLinks(document);
    if (centerProjectLinks != null) {
      final centerIds = centers.map((center) => center.id).toSet();
      final projectIds = projects.map((project) => project.id).toSet();
      for (final link in centerProjectLinks) {
        if (!centerIds.contains(link['centerId']) ||
            !projectIds.contains(link['projectId'])) {
          throw const FormatException(
            'Center↔Project backup link has a missing endpoint',
          );
        }
      }
    }
    if (categoryRecords != null) {
      final categoryIds = categoryRecords.map((category) => category.id).toSet();
      for (final task in tasks) {
        final categoryId = task.categoryId?.trim();
        if (categoryId != null && categoryId.isNotEmpty &&
            !categoryIds.contains(categoryId)) {
          throw FormatException(
            'Task ${task.id} references a Category missing from the backup catalog: $categoryId',
          );
        }
      }
      if (projectCategoryLinks != null) {
        final projectIds = projects.map((project) => project.id).toSet();
        for (final link in projectCategoryLinks) {
          if (!projectIds.contains(link.projectId) ||
              !categoryIds.contains(link.categoryId)) {
            throw FormatException(
              'Project↔Category backup link has a missing endpoint: ${link.projectId}/${link.categoryId}',
            );
          }
        }
      }
    }
    final tags = _decodeCatalog(document, 'tags', 'Tag');
    final people = _decodePeopleDirectory(document);
    final personDirectoryExclusions =
        _decodePeopleDirectoryExclusions(document, people: people);
    if (people != null || personDirectoryExclusions != null) {
      _validateFollowUpPersonReferences(
        tasks,
        people ?? const <PersonReference>[],
        personDirectoryExclusions ?? const <Map<String, String>>[],
      );
    }
    // Follow-up person IDs are historical identity references. A person may
    // have been deleted from the active directory while their ID must remain
    // restorable with the historical Follow-up record.
    final rawSettings = document['settings'];
    if (rawSettings != null && rawSettings is! Map) {
      throw const FormatException('Arvin backup settings are invalid');
    }

    return (
      tasks: tasks,
      settings: rawSettings is Map
          ? Map<String, dynamic>.from(rawSettings)
          : null,
      projects: projects,
      hasProjects: document['projects'] is List,
      calendarLinks: calendarLinks,
      categories: categories,
      categoryRecords: categoryRecords,
      projectCategoryLinks: projectCategoryLinks,
      centers: centers,
      centerProjectLinks: centerProjectLinks,
      hasCenters: document.containsKey('centers'),
      tags: tags,
      people: people,
      hasPeople: document.containsKey('peopleDirectory'),
      personDirectoryExclusions: personDirectoryExclusions,
      hasPersonDirectoryExclusions:
          document.containsKey('personDirectoryExclusions'),
    );
  }

  /// Compatibility helper for callers that only need tasks.
  Future<List<Task>?> restoreCanonicalTasks({String? passphrase}) async {
    final candidate = await restoreCanonicalBackup(passphrase: passphrase);
    return candidate?.tasks;
  }

  List<Task> _decodeCanonicalTasks(Map<String, dynamic> document) {
    final rawTasks = document['tasks'];
    if (rawTasks is! List) {
      throw const FormatException('Arvin backup tasks are invalid');
    }

    final ids = <String>{};
    final tasks = <Task>[];
    for (final raw in rawTasks) {
      if (raw is! Map) {
        throw const FormatException('Arvin backup task entry is invalid');
      }
      final task = Task.fromJson(Map<String, dynamic>.from(raw));
      if (task.id.trim().isEmpty) {
        throw const FormatException('Arvin backup contains an empty task id');
      }
      if (!ids.add(task.id)) {
        throw FormatException(
          'Arvin backup contains duplicate task id: ${task.id}',
        );
      }
      tasks.add(task);
    }

    return List<Task>.unmodifiable(tasks);
  }

  List<Center> _decodeCenters(Map<String,dynamic> document){
    if(!document.containsKey('centers')) return const <Center>[];
    final raw=document['centers']; if(raw is! List) throw const FormatException('Center catalog invalid');
    final ids=<String>{}; final out=<Center>[];
    for(final entry in raw){if(entry is! Map) throw const FormatException('Center entry invalid'); final v=Map<String,dynamic>.from(entry);
      final id=v['id'],name=v['name'],archived=v['isArchived']??false,created=v['createdAt'],updated=v['updatedAt']??created;
      if(id is! String||id.trim().isEmpty||name is! String||name.trim().isEmpty||archived is! bool||created is! String||updated is! String||!ids.add(id)) throw const FormatException('Center fields invalid or duplicated');
      try{out.add(Center(id:id,name:name.trim(),isArchived:archived,createdAt:DateTime.parse(created),updatedAt:DateTime.parse(updated)));}catch(_){throw const FormatException('Center timestamps invalid');}
    } return List<Center>.unmodifiable(out);
  }
  List<Map<String,dynamic>>? _decodeCenterProjectLinks(Map<String,dynamic> document){
    if(!document.containsKey('centerProjectLinks')) return null; final raw=document['centerProjectLinks'];
    if(raw is! List) throw const FormatException('Center↔Project links invalid'); final keys=<String>{}; final out=<Map<String,dynamic>>[];
    for(final entry in raw){if(entry is! Map) throw const FormatException('Center↔Project link invalid'); final v=Map<String,dynamic>.from(entry); final c=v['centerId'],p=v['projectId'];
      if(c is! String||c.trim().isEmpty||p is! String||p.trim().isEmpty||!keys.add('$c\\u0000$p')) throw const FormatException('Center↔Project link fields invalid or duplicated'); out.add({'centerId':c,'projectId':p});}
    return List<Map<String,dynamic>>.unmodifiable(out);
  }
  static List<Center> reconcileCentersById({required Iterable<Center> current,required Iterable<Center> backup}){final out=<String,Center>{for(final c in current)c.id:c};for(final c in backup){out[c.id]=c;}return List<Center>.unmodifiable(out.values);}

  List<PersonReference>? _decodePeopleDirectory(Map<String, dynamic> document) {
    if (!document.containsKey('peopleDirectory')) return null;
    final rawPeople = document['peopleDirectory'];
    if (rawPeople is! List) {
      throw const FormatException('Arvin backup people directory is invalid');
    }
    final ids = <String>{};
    final people = <PersonReference>[];
    for (final raw in rawPeople) {
      if (raw is! Map) {
        throw const FormatException('Arvin backup person entry is invalid');
      }
      final rawPerson = Map<String, dynamic>.from(raw);
      if (rawPerson['isDeleted'] == true) {
        throw const FormatException(
          'Arvin backup active People directory contains a deleted Person',
        );
      }
      late final PersonReference person;
      try {
        person = PersonReference.fromJson(rawPerson);
      } on FormatException {
        rethrow;
      } catch (_) {
        throw const FormatException('Arvin backup person fields are invalid');
      }
      if (!ids.add(person.id)) {
        throw FormatException('Arvin backup contains duplicate person id: ${person.id}');
      }
      people.add(person);
    }
    return List<PersonReference>.unmodifiable(people);
  }

  List<Map<String, String>>? _decodePeopleDirectoryExclusions(
    Map<String, dynamic> document, {
    required List<PersonReference>? people,
  }) {
    if (!document.containsKey('personDirectoryExclusions')) return null;
    final raw = document['personDirectoryExclusions'];
    if (raw is! List) {
      throw const FormatException('Person Directory exclusions are invalid');
    }
    final ids = <String>{};
    final activeIds = people?.map((person) => person.id).toSet() ?? <String>{};
    final result = <Map<String, String>>[];
    for (final entry in raw) {
      if (entry is! Map) {
        throw const FormatException('Person Directory exclusion entry is invalid');
      }
      final value = Map<String, dynamic>.from(entry);
      final id = value['personId'];
      final timestamp = value['excludedAt'];
      if (id is! String || id.trim().isEmpty ||
          timestamp is! String || DateTime.tryParse(timestamp) == null ||
          !ids.add(id)) {
        throw const FormatException(
          'Person Directory exclusion fields are invalid or duplicated',
        );
      }
      if (activeIds.contains(id)) {
        throw FormatException(
          'Arvin backup Person is both active and excluded: $id',
        );
      }
      result.add(<String, String>{
        'personId': id,
        'excludedAt': timestamp,
      });
    }
    return List<Map<String, String>>.unmodifiable(result);
  }

  /// Rejects dangling Follow-up person IDs before restore confirmation.
  /// A reference is valid when it resolves to the active directory, an explicit
  /// exclusion tombstone, or the Task's own historical Person snapshot.
  void _validateFollowUpPersonReferences(
    Iterable<Task> tasks,
    Iterable<PersonReference> people,
    Iterable<Map<String, String>> exclusions,
  ) {
    final knownIds = people.map((person) => person.id).toSet()
      ..addAll(exclusions.map((entry) => entry['personId']!));
    for (final task in tasks) {
      knownIds.addAll(task.people.map((person) => person.id));
    }
    for (final task in tasks) {
      for (final followUp in task.followUps) {
        for (final personId in followUp.personIds) {
          if (!knownIds.contains(personId)) {
            throw FormatException(
              'Arvin backup Follow-up references an unknown Person: $personId',
            );
          }
        }
      }
    }
  }

  /// Local-only and backup exclusions are retained by stable Person ID.
  /// Active people win over tombstones to prevent contradictory directory state.
  static List<Map<String, String>> reconcilePeopleDirectoryExclusionsById({
    required Iterable<Map<String, String>> current,
    required Iterable<Map<String, String>> backup,
    required Iterable<PersonReference> activePeople,
  }) {
    final result = <String, String>{
      for (final entry in current) entry['personId']!: entry['excludedAt']!,
    };
    for (final entry in backup) {
      result[entry['personId']!] = entry['excludedAt']!;
    }
    final activeIds = activePeople.map((person) => person.id).toSet();
    result.removeWhere((id, _) => activeIds.contains(id));
    return List<Map<String, String>>.unmodifiable(
      result.entries
          .map((entry) => <String, String>{
                'personId': entry.key,
                'excludedAt': entry.value,
              })
          .toList(growable: false),
    );
  }

  /// Reconciles the standalone directory by stable identity, retaining local-only
  /// people and allowing incoming backup values to update matching identities.
  static List<PersonReference> reconcilePeopleById({
    required Iterable<PersonReference> current,
    required Iterable<PersonReference> backup,
  }) {
    final result = <String, PersonReference>{
      for (final person in current) person.id: person,
    };
    for (final person in backup) {
      result[person.id] = person;
    }
    return List<PersonReference>.unmodifiable(result.values);
  }

  Map<String, dynamic> _encodeCalendarLink(ExternalCalendarEventLink link) =>
      link.toJson();

  /// Old backups may not contain Calendar link metadata. Keep that distinction
  /// explicit so restore does not silently replace a current device's links
  /// with an invented empty list.
  List<ExternalCalendarEventLink>? _decodeCalendarLinks(
    Map<String, dynamic> document,
  ) {
    if (!document.containsKey('calendarLinks')) return null;
    final rawLinks = document['calendarLinks'];
    if (rawLinks is! List) {
      throw const FormatException('Arvin backup Calendar links are invalid');
    }

    final ids = <String>{};
    final links = <ExternalCalendarEventLink>[];
    for (final raw in rawLinks) {
      if (raw is! Map) {
        throw const FormatException('Arvin backup Calendar link entry is invalid');
      }
      try {
        final value = Map<String, dynamic>.from(raw);
        final link = ExternalCalendarEventLink(
          reminderId: value['reminderId'] as String? ?? '',
          calendarId: value['calendarId'] as String? ?? '',
          eventId: value['eventId'] as String? ?? '',
          lastSyncedFingerprint:
              value['lastSyncedFingerprint'] as String? ?? '',
        );
        if (!ids.add(link.reminderId)) {
          throw FormatException(
            'Arvin backup contains duplicate Calendar link: ${link.reminderId}',
          );
        }
        links.add(link);
      } on FormatException {
        rethrow;
      } catch (_) {
        throw const FormatException(
          'Arvin backup Calendar link fields are invalid',
        );
      }
    }
    return List<ExternalCalendarEventLink>.unmodifiable(links);
  }

  /// Catalogs are optional so older backup documents remain valid. When
  /// present, validate the entire list before the UI mutates any local store.
  List<String>? _decodeCatalog(
    Map<String, dynamic> document,
    String key,
    String label,
  ) {
    if (!document.containsKey(key)) return null;
    final rawValues = document[key];
    if (rawValues is! List) {
      throw FormatException('Arvin backup $label catalog is invalid');
    }

    final seen = <String>{};
    final values = <String>[];
    for (final raw in rawValues) {
      if (raw is! String || raw.trim().isEmpty) {
        throw FormatException('Arvin backup $label catalog entry is invalid');
      }
      final value = raw.trim();
      if (!seen.add(value)) {
        throw FormatException('Arvin backup contains duplicate $label: $value');
      }
      values.add(value);
    }
    return List<String>.unmodifiable(values);
  }

  List<TaskCategoryOption>? _decodeCategoryRecords(
    Map<String, dynamic> document,
  ) {
    if (document.containsKey('categoryRecords')) {
      final rawRecords = document['categoryRecords'];
      if (rawRecords is! List) {
        throw const FormatException('Arvin backup Category identities are invalid');
      }
      final ids = <String>{};
      final names = <String>{};
      final legacyNames = <String>{};
      final records = <TaskCategoryOption>[];
      for (final raw in rawRecords) {
        if (raw is! Map) {
          throw const FormatException('Arvin backup Category identity entry is invalid');
        }
        final value = Map<String, dynamic>.from(raw);
        final id = value['id'];
        final name = value['name'];
        final legacyName = value['legacyName'] ?? name;
        final archived = value['isArchived'] ?? false;
        if (id is! String || id.trim().isEmpty ||
            name is! String || name.trim().isEmpty ||
            legacyName is! String || legacyName.trim().isEmpty ||
            archived is! bool || !ids.add(id) ||
            !names.add(name.trim().toLowerCase()) ||
            !legacyNames.add(legacyName.trim().toLowerCase())) {
          throw const FormatException('Arvin backup Category identity fields are invalid or duplicated');
        }
        records.add(TaskCategoryOption(
          id: id,
          name: name.trim(),
          legacyName: legacyName.trim(),
          isArchived: archived,
        ));
      }
      return List<TaskCategoryOption>.unmodifiable(records);
    }

    // Backward compatibility: older v1 backups carried Category names and
    // Task.categoryId, but not a separate identity catalog. Reconstruct the
    // same deterministic legacy IDs when absent; honor explicit Task IDs.
    final legacyNames = _decodeCatalog(document, 'categories', 'Category') ??
        const <String>[];
    final byId = <String, TaskCategoryOption>{};
    final byName = <String, String>{};
    void addLegacyCategory(String name, {String? explicitId}) {
      final normalized = name.trim();
      if (normalized.isEmpty) return;
      final id = explicitId?.trim().isNotEmpty == true
          ? explicitId!.trim()
          : 'category-legacy-${base64Url.encode(utf8.encode(normalized)).replaceAll('=', '')}';
      final existingIdForName = byName[normalized.toLowerCase()];
      if (existingIdForName != null && existingIdForName != id) {
        throw FormatException('Legacy backup contains conflicting Category identities for: $normalized');
      }
      final existing = byId[id];
      if (existing != null && existing.name.toLowerCase() != normalized.toLowerCase()) {
        throw FormatException('Legacy backup reuses a Category ID for different names: $id');
      }
      byName[normalized.toLowerCase()] = id;
      byId[id] = TaskCategoryOption(
        id: id,
        name: normalized,
        legacyName: normalized,
        isArchived: false,
      );
    }

    for (final task in _decodeCanonicalTasks(document)) {
      final name = task.category?.trim() ?? '';
      final explicitId = task.categoryId?.trim();
      if (explicitId != null && explicitId.isNotEmpty && name.isEmpty) {
        throw FormatException('Task ${task.id} has a Category ID without a Category name.');
      }
      if (name.isNotEmpty) addLegacyCategory(name, explicitId: explicitId);
    }
    for (final name in legacyNames) {
      // A Task may carry the stable pre-rename ID while the legacy catalog
      // only carries its current display name. The Task mapping wins.
      if (byName.containsKey(name.trim().toLowerCase())) continue;
      addLegacyCategory(name);
    }
    return List<TaskCategoryOption>.unmodifiable(
      byId.values.toList()..sort((a, b) => a.id.compareTo(b.id)),
    );
  }

  List<ProjectCategoryLink>? _decodeProjectCategoryLinks(
    Map<String, dynamic> document,
  ) {
    if (!document.containsKey('projectCategoryLinks')) return null;
    final rawLinks = document['projectCategoryLinks'];
    if (rawLinks is! List) {
      throw const FormatException('Arvin backup Project↔Category links are invalid');
    }
    final keys = <String>{};
    final links = <ProjectCategoryLink>[];
    for (final raw in rawLinks) {
      if (raw is! Map) {
        throw const FormatException('Arvin backup Project↔Category link entry is invalid');
      }
      final value = Map<String, dynamic>.from(raw);
      final projectId = value['projectId'];
      final categoryId = value['categoryId'];
      if (projectId is! String || projectId.trim().isEmpty ||
          categoryId is! String || categoryId.trim().isEmpty ||
          !keys.add('$projectId\\u0000$categoryId')) {
        throw const FormatException('Arvin backup Project↔Category link fields are invalid or duplicated');
      }
      links.add(ProjectCategoryLink(
        projectId: projectId,
        categoryId: categoryId,
      ));
    }
    return List<ProjectCategoryLink>.unmodifiable(links);
  }

  List<ProjectPlan> _decodeCanonicalProjects(Map<String, dynamic> document) {
    final rawProjects = document['projects'];
    if (rawProjects == null) return const <ProjectPlan>[];

    final projects = projectCodec.decodeList(rawProjects);
    final ids = <String>{};
    for (final project in projects) {
      if (!ids.add(project.id)) {
        throw FormatException(
          'Arvin backup contains duplicate project id: ${project.id}',
        );
      }
    }
    return projects;
  }
}
