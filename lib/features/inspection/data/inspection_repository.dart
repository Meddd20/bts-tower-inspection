import 'package:bts_tower_inspection/core/database/app_database.dart';
import 'package:bts_tower_inspection/features/inspection/data/inspection_service.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

class InspectionRepository {
  final AppDatabase _db;
  final InspectionService _service;

  InspectionRepository(this._db, this._service);

  Stream<List<Inspection>> watchAll() => _db.inspectionDao.watchAll();

  Stream<List<Inspection>> watchPending() => _db.inspectionDao.watchPending();

  Future<Inspection?> getById(String id) => _db.inspectionDao.getById(id);

  Stream<Inspection?> watchById(String id) => _db.inspectionDao.watchById(id);

  Future<void> fetchAll() async {
    final raw = await _service.getAll();

    try {
      await _db.transaction(() async {
        for (final map in raw) {
          await _db.inspectionDao.upsert(_inspectionCompanionFromMap(map));

          final items = map['items'] as List<dynamic>? ?? [];
          for (final item in items) {
            await _db.inspectionItemDao.upsert(
              _itemCompanionFromMap(item as Map<String, dynamic>),
            );
          }
        }
      });
    } catch (e) {
      debugPrint('transaction error: $e');
    }
  }

  Future<void> fetchDetail(String id) async {
    final raw = await _service.getDetail(id);

    await _db.transaction(() async {
      await _db.inspectionDao.upsert(_inspectionCompanionFromMap(raw));

      final items = raw["items"] as List<dynamic>?;
      if (items != null) {
        for (final item in items) {
          final itemMap = item as Map<String, dynamic>;
          await _db.inspectionItemDao.upsert(_itemCompanionFromMap(itemMap));

          final photos = itemMap["photos"] as List<dynamic>? ?? [];
          for (final photo in photos) {
            await _db.photoDao.upsertRemote(photo as Map<String, dynamic>);
          }
        }
      }
    });
  }

  Future<void> fetchUpdates(DateTime since) async {
    final raw = await _service.getUpdates(since);
    if (raw.isEmpty) return;

    await _db.transaction(() async {
      for (final map in raw) {
        await _db.inspectionDao.upsert(_inspectionCompanionFromMap(map));

        final items = map["items"] as List<dynamic>?;
        if (items != null) {
          for (final item in items) {
            await _db.inspectionItemDao.upsert(_itemCompanionFromMap(item as Map<String, dynamic>));
          }
        }
      }
    });
  }

  Future<void> startInspection(String id) async {
    _db.inspectionDao.updateSyncStatus(id, "pending");
    _db.inspectionDao.updateInspection(InspectionsCompanion(
      id: Value(id),
      status: const Value("in_progress"),
      updatedAt: Value(DateTime.now()),
    ));

    await _enqueue(
      operation: "update_inspection",
      entityId: id,
      entityType: "inspection",
      payload: '{"id": id, "status": "in_progress"}',
    );
  }

  Future<void> completeInspection(String id) async {
    final items = await _db.inspectionItemDao.getByInspectionId(id);
    final incomplete = items.where((i) => i.statusResult == null).toList();

    if (incomplete.isNotEmpty) {
      throw InspectionIncompleteException(
        incompleteCount: incomplete.length,
      );
    }

    await _enqueue(
      operation: "update_inspection",
      entityId: id,
      entityType: "inspection",
      payload: '{"id":"$id","status":"completed"}',
    );

    final payload = _buildSyncPayload(id, items);
    await _enqueue(
      operation: "sync_inspection",
      entityId: id,
      entityType: "inspection",
      payload: payload,
    );
  }

  Future<void> markSynced(String id) => _db.inspectionDao.updateSyncStatus(id, "synched", syncedAt: DateTime.now());

  Future<void> markSyncFailed(String id) => _db.inspectionDao.updateSyncStatus(id, "failed", syncedAt: DateTime.now());
  InspectionsCompanion _inspectionCompanionFromMap(Map<String, dynamic> map) {
    return InspectionsCompanion(
      id: Value(map['id'] as String),
      title: Value(map['title'] as String),
      locationName: Value(map['location_name'] as String?),
      latitude: Value((map['latitude'] as num?)?.toDouble()),
      longitude: Value((map['longitude'] as num?)?.toDouble()),
      status: Value(map['status'] as String),
      assignedBy: Value(map['assigned_by'] as String?),
      deadline: Value(map['deadline'] != null ? DateTime.parse(map['deadline'] as String) : null),
      syncStatus: const Value('synced'),
      syncAt: Value(DateTime.now()),
      createdAt: Value(DateTime.parse(map['created_at'] as String)),
      updatedAt: Value(DateTime.parse(map['updated_at'] as String)),
    );
  }

  InspectionItemCompanion _itemCompanionFromMap(Map<String, dynamic> map) {
    final statusResult = map['status_result'] as String?;
    final notes = map['notes'] as String?;
    return InspectionItemCompanion(
      id: Value(map['id'] as String),
      inspectionId: Value(map['inspection_id'] as String),
      label: Value(map['label'] as String),
      sortOrder: Value(map['sort_order'] as int? ?? 0),
      statusResult: statusResult != null ? Value(statusResult) : const Value.absent(),
      notes: notes != null ? Value(notes) : const Value.absent(),
      latitude: Value((map['latitude'] as num?)?.toDouble()),
      longitude: Value((map['longitude'] as num?)?.toDouble()),
      completedAt: Value(map['completed_at'] != null ? DateTime.parse(map['completed_at'] as String) : null),
      createdAt: Value(map['created_at'] != null ? DateTime.parse(map['created_at'] as String) : DateTime.now()),
      updatedAt: Value(DateTime.parse(map['updated_at'] as String)),
    );
  }

  String _buildSyncPayload(String inspectionId, List items) {
    final itemsJson = items.map((item) => '''{
      "id": "${item.id}",
      "status_result": "${item.statusResult}",
      "notes": ${item.notes != null ? '"${item.notes}"' : 'null'},
      "latitude": ${item.latitude},
      "longitude": ${item.longitude},
      "completed_at": "${item.completedAt?.toIso8601String()}"
    }''').join(',');

    return '{"inspection_id":"$inspectionId","status":"completed","items":[$itemsJson]}';
  }

  Future<void> _enqueue({
    required String operation,
    required String entityId,
    required String entityType,
    required String payload,
  }) async {
    await _db.syncQueueDao.enqueue(
      SyncQueueCompanion.insert(
        operation: operation,
        entityId: entityId,
        entityType: entityType,
        payload: payload,
        createdAt: DateTime.now(),
      ),
    );
  }
}

class InspectionIncompleteException implements Exception {
  final int incompleteCount;
  InspectionIncompleteException({required this.incompleteCount});

  @override
  String toString() => 'Masih ada $incompleteCount item yang belum diisi';
}
