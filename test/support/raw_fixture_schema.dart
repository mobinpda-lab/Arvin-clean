import 'package:drift/drift.dart';

/// Opens a SQLite executor without installing the current Arvin schema.
/// Migration tests use this to seed historical or deliberately partial files.
class RawFixtureSchema implements QueryExecutorUser {
  const RawFixtureSchema(this.schemaVersion);

  @override
  final int schemaVersion;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}
