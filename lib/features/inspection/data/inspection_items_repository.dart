import 'package:bts_tower_inspection/core/database/app_database.dart';

class InspectionItemsRepository {
  final AppDatabase _db;

  InspectionItemsRepository(this._db);

  Stream<List<InspectionItemData>> watchByInspectionId(String inspectionId) =>
      _db.inspectionItemDao.watchInspectionId(inspectionId);

  Future<Map<String, int>> getProgress(String inspectionId) => _db.inspectionItemDao.getProgress(inspectionId);

  Stream<Map<String, int>> watchProgress(String inspectionId) =>
      _db.inspectionItemDao.watchInspectionId(inspectionId).map((items) => {
            "total": items.length,
            "completed": items.where((i) => i.statusResult != null).length,
          });

  Future<void> submitItemResult(String itemId,
      {required String statusResult, String? notes, double? latitude, double? longitude}) async {
    await _db.inspectionItemDao.updateResult(
      itemId,
      statusResult: statusResult,
      notes: notes,
      latitude: latitude,
      longitude: longitude,
    );

    await _db.syncQueueDao.enqueue(SyncQueueCompanion.insert(
      operation: "update_item",
      entityId: itemId,
      entityType: "item",
      payload: '{'
          '"id":"$itemId",'
          '"status_result":"$statusResult",'
          '"notes":${notes != null ? '"$notes"' : 'null'},'
          '"latitude":$latitude,'
          '"longitude":$longitude,'
          '"completed_at":"${DateTime.now().toIso8601String()}"'
          '}',
      createdAt: DateTime.now(),
    ));
  }

  Future<void> startItem(String itemId, double? latitude, double? longitude) =>
      _db.inspectionItemDao.startInspectionItem(itemId, latitude, longitude);
}
