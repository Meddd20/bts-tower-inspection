import 'package:bts_tower_inspection/core/database/app_database.dart';
import 'package:drift/drift.dart';
import '../tables/sync_queue.dart';

part 'sync_queue_dao.g.dart';

@DriftAccessor(tables: [SyncQueue])
class SyncQueueDao extends DatabaseAccessor<AppDatabase> with _$SyncQueueDaoMixin {
  SyncQueueDao(super.db);

  Future<List<SyncQueueData>> getPending() => (select(syncQueue)
        ..where((t) =>
            t.status.equals('pending') |
            (t.status.equals('failed') & t.nextRetryAt.isSmallerOrEqualValue(DateTime.now())))
        ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
      .get();

  Stream<List<SyncQueueData>> watchAll() =>
      (select(syncQueue)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();

  Future<void> enqueue(SyncQueueCompanion data) => into(syncQueue).insert(data);

  Future<void> markDone(int id) => (update(syncQueue)..where((t) => t.id.equals(id))).write(SyncQueueCompanion(
        status: const Value("done"),
        processedAt: Value(DateTime.now()),
      ));

  Future<void> markFailed(int id, String error, int retryCount) {
    final waitMinutes = Duration(minutes: 1 << retryCount);

    return (update(syncQueue)..where((t) => t.id.equals(id))).write(
      SyncQueueCompanion(
        status: const Value("failed"),
        lastError: Value(error),
        retryCount: Value(retryCount + 1),
        nextRetryAt: Value(DateTime.now().add(waitMinutes)),
      ),
    );
  }

  Future<void> deleteOldDone() => (delete(syncQueue)
        ..where((t) =>
            t.status.equals("done") &
            t.processedAt.isSmallerOrEqualValue(DateTime.now().subtract(const Duration(days: 7)))))
      .go();

  Future<void> resetStuckProcessing() => (update(syncQueue)..where((t) => t.status.equals("processing")))
      .write(const SyncQueueCompanion(status: Value("pending")));
}
