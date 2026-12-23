import 'package:flutter/material.dart';

import 'backup_page.dart';

/// Navigation helper. BackupPage reads canonical Task data from SQLite and
/// receives only the persistence callback needed to apply restored data.
void openBackupPage(
  BuildContext context, {
  required Future<void> Function(List<Map<String, dynamic>> tasks) replaceTasks,
}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BackupPage(
        replaceTasks: replaceTasks,
      ),
    ),
  );
}
