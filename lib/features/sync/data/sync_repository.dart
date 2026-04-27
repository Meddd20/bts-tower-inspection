import 'package:bts_tower_inspection/features/sync/data/sync_service.dart';

class SyncRepository {
  final SyncService _service;

  SyncRepository(this._service);

  Future<DateTime?> getLastSyncAt() => _service.lastSyncAt();
}
