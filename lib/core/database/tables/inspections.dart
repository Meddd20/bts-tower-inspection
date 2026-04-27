import 'package:drift/drift.dart';

class Inspections extends Table {
  TextColumn get id => text()();

  TextColumn get title => text()();
  TextColumn get locationName => text().nullable()();

  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();

  // "assigned" || "in_progress"|| "completed"
  TextColumn get status => text().withDefault(const Constant("assigned"))();

  DateTimeColumn get syncAt => dateTime().nullable()();

  TextColumn get syncStatus => text().withDefault(const Constant("pending"))();
  IntColumn get syncRetryCount => integer().withDefault(const Constant(0))();

  // get data from server
  TextColumn get assignedBy => text().nullable()();
  DateTimeColumn get deadline => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>>? get primaryKey => {id};
}
