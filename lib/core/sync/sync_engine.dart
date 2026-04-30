import 'dart:convert';

import 'package:bts_tower_inspection/core/database/app_database.dart';
import 'package:bts_tower_inspection/features/inspection/data/inspection_service.dart';

class SyncEngine {
  final AppDatabase _db;
  final InspectionService _service;

  SyncEngine(this._db, this._service);

  Future<void> runSync() async {
    final syncQueue = await _db.syncQueueDao.getPending();
    for (final queue in syncQueue) {
      _processQueue(queue);
    }

    await _db.syncQueueDao.deleteOldDone();
  }

  Future<void> _processQueue(SyncQueueData queue) async {
    switch (queue.operation) {
      case "update_inspection":
        _syncUpdateInspection(queue);
      case "sync_inspection":
        _syncInspectionItems(queue);
      case "update_item":
        _syncUpdateItem(queue);
    }
  }

  Future<void> _syncUpdateInspection(SyncQueueData queue) async {
    final payload = jsonDecode(queue.payload) as Map<String, dynamic>;
    await _service.sync(payload);
  }

  Future<void> _syncInspectionItems(SyncQueueData queue) async {
    final payload = jsonDecode(queue.payload) as Map<String, dynamic>;
    await _service.sync(payload);
  }

  Future<void> _syncUpdateItem(SyncQueueData queue) async {
    final payload = jsonDecode(queue.payload) as Map<String, dynamic>;
    await _service.sync(payload);
  }

  Future<void> initialized() async {
    await _db.syncQueueDao.resetStuckProcessing();
  }
}
