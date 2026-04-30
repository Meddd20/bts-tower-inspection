import 'package:bts_tower_inspection/core/database/app_database.dart';
import 'package:drift/drift.dart';
import '../tables/photos.dart';

part 'photo_dao.g.dart';

@DriftAccessor(tables: [Photos])
class PhotoDao extends DatabaseAccessor<AppDatabase> with _$PhotoDaoMixin {
  PhotoDao(super.db);

  Future<List<Photo>> getByItemId(String itemId) => (select(photos)
        ..where((t) => t.itemId.equals(itemId))
        ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
      .get();

  Stream<List<Photo>> watchByItem(String itemId) => (select(photos)
        ..where((t) => t.itemId.equals(itemId))
        ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
      .watch();

  Future<List<Photo>> getPendingUploads() =>
      (select(photos)..where((t) => t.uploadStatus.isIn(["pending", "failed"]))).get();

  Future<int> getTotalPendingSize() async {
    final pending = await getPendingUploads();
    return pending.fold<int>(0, (sum, p) => sum + p.compressedSized);
  }

  Future<List<Photo>> getByInspectionId(String inspectionId) async {
    final itemIds = await (selectOnly(photos)
          ..addColumns([inspectionItem.id])
          ..where(inspectionItem.inspectionId.equals(inspectionId)))
        .map((row) => row.read(inspectionItem.id)!)
        .get();

    if (itemIds.isEmpty) return [];

    return (select(photos)
          ..where((p) => p.itemId.isIn(itemIds))
          ..orderBy([(p) => OrderingTerm.asc(p.sortOrder)]))
        .get();
  }

  Future<void> insertPhoto(PhotosCompanion data) => into(photos).insert(data);

  Future<void> upsertRemote(Map<String, dynamic> map) => into(photos).insertOnConflictUpdate(PhotosCompanion(
        id: Value(map['id'] as String),
        itemId: Value(map['item_id'] as String? ?? ''),
        localPath: const Value(''),
        remoteUrl: Value(map['url'] as String?),
        uploadStatus: const Value('uploaded'),
        compressedSized: Value(map['file_size'] as int? ?? 0),
        sortOrder: Value(map['sort_order'] as int? ?? 0),
        createdAt: Value(DateTime.now()),
      ));

  Future<void> updateUploadStatus(String id, String status, {String? remoteUrl, int? progress}) =>
      (update(photos)..where((t) => t.id.equals(id))).write(PhotosCompanion(
        uploadStatus: Value(status),
        remoteUrl: remoteUrl != null ? Value(remoteUrl) : Value.absent(),
        uploadProgress: progress != null ? Value(progress) : Value.absent(),
      ));

  Future<void> deletePhoto(String photoId) => (delete(photos)..where((t) => t.id.equals(photoId))).go();
}
