import 'package:bts_tower_inspection/core/database/tables/inspections.dart';
import 'package:drift/drift.dart';

class InspectionItem extends Table {
  TextColumn get id => text()();

  TextColumn get inspectionId => text().references(Inspections, #id)();
  TextColumn get label => text()();

  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  // "ok" || "attention" || "critical"
  TextColumn get statusResult => text().nullable()();
  TextColumn get notes => text().nullable()();

  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();

  DateTimeColumn get startedAt => dateTime().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>>? get primaryKey => {id};
}
