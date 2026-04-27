import 'package:drift/drift.dart';

class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();

  // "create_inspection" || "update_inspection" || "create_item" || "update_item"
  TextColumn get operation => text()();

  TextColumn get entityId => text()();
  TextColumn get entityType => text()(); // inspection || item

  TextColumn get payload => text()();

  // "pending" || "processing" || "done" || "failed"
  TextColumn get status => text().withDefault(const Constant("pending"))();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();

  DateTimeColumn get nextRetryAt => dateTime().nullable()();

  TextColumn get lastError => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get processedAt => dateTime().nullable()();
}
