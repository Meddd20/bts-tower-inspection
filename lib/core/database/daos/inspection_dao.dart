import 'package:bts_tower_inspection/core/database/app_database.dart';
import 'package:drift/drift.dart';
import '../tables/inspections.dart';

part 'inspection_dao.g.dart';

@DriftAccessor(tables: [Inspections])
class InspectionDao extends DatabaseAccessor<AppDatabase> with _$InspectionDaoMixin {
  InspectionDao(super.db);

  // --- READ ---

  Future<List<Inspection>> getAll() => (select(inspections)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).get();

  Stream<List<Inspection>> watchAll() =>
      (select(inspections)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();

  Future<Inspection?> getById(String id) => (select(inspections)..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<Inspection?> watchById(String id) => (select(inspections)..where((t) => t.id.equals(id))).watchSingleOrNull();

  Stream<List<Inspection>> watchPending() =>
      (select(inspections)..where((t) => t.syncStatus.equals("pending"))).watch();

  Future<int> countPending() async {
    // definisikan apa yang mau di count (row dengan syncstatus pending)
    final count = countAll(filter: inspections.syncStatus.equals("pending"));

    // jalankan pada tabel inspections, ambil hasil ekspresi count, ambil 1 baris hasil
    final result = await (selectOnly(inspections)..addColumns([count])).getSingle();
    return result.read(count) ?? 0;
  }

  // --- WRITE ---

  Future<void> insert(InspectionsCompanion data) => into(inspections).insert(data);

  Future<void> upsert(InspectionsCompanion data) => into(inspections).insertOnConflictUpdate(data);

  Future<void> updateInspection(InspectionsCompanion data) =>
      (update(inspections)..where((t) => t.id.equals(data.id.value))).write(data);

  Future<void> updateSyncStatus(String id, String status, {DateTime? syncedAt, int? retryCount}) =>
      (update(inspections)..where((t) => t.id.equals(id))).write(
        InspectionsCompanion(
            syncStatus: Value(status),
            syncAt: syncedAt != null ? Value(syncedAt) : const Value.absent(),
            syncRetryCount: retryCount != null ? Value(retryCount) : const Value.absent(),
            updatedAt: Value(DateTime.now())),
      );

  Future<void> deleteInspection(String id) => (delete(inspections)..where((t) => t.id.equals(id))).go();
}
