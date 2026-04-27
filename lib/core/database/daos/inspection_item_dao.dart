import 'package:bts_tower_inspection/core/database/app_database.dart';
import 'package:drift/drift.dart';
import '../tables/inspection_item.dart';

part 'inspection_item_dao.g.dart';

@DriftAccessor(tables: [InspectionItem])
class InspectionItemDao extends DatabaseAccessor<AppDatabase> with _$InspectionItemDaoMixin {
  InspectionItemDao(super.dao);

  Future<List<InspectionItemData>> getByInspectionId(String inspectionId) => (select(inspectionItem)
        ..where((t) => t.inspectionId.equals(inspectionId))
        ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
      .get();

  Stream<List<InspectionItemData>> watchInspectionId(String inspectionId) => (select(inspectionItem)
        ..where((t) => t.inspectionId.equals(inspectionId))
        ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
      .watch();

  Future<Map<String, int>> getProgress(String inspectionId) async {
    final all = await getByInspectionId(inspectionId);
    final completed = all.where((i) => i.statusResult != null).length;
    return {
      "total": all.length,
      "completed": completed,
    };
  }

  Future<void> insertItem(InspectionItemCompanion data) => into(inspectionItem).insert(data);

  Future<void> upsert(InspectionItemCompanion data) => into(inspectionItem).insertOnConflictUpdate(data);

  Future<void> updateResult(String id,
      {required String statusResult, String? notes, double? latitude, double? longitude}) {
    return (update(inspectionItem)..where((t) => t.id.equals(id))).write(InspectionItemCompanion(
      statusResult: Value(statusResult),
      notes: notes != null ? Value(notes) : Value.absent(),
      latitude: latitude != null ? Value(latitude) : Value.absent(),
      longitude: longitude != null ? Value(longitude) : Value.absent(),
      completedAt: Value(DateTime.now()),
      updatedAt: Value(DateTime.now()),
    ));
  }

  Future<void> startInspectionItem(String id, double? latitude, double? longitude) =>
      (update(inspectionItem)..where((t) => t.id.equals(id))).write(InspectionItemCompanion(
        startedAt: Value(DateTime.now()),
        latitude: Value(latitude),
        longitude: Value(longitude),
      ));
}
