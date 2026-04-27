import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'tables/inspections.dart';
import 'tables/inspection_item.dart';
import 'tables/photos.dart';
import 'tables/sync_queue.dart';

import '../database/daos/inspection_dao.dart';
import '../database/daos/inspection_item_dao.dart';
import '../database/daos/photo_dao.dart';
import '../database/daos/sync_queue_dao.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Inspections,
  InspectionItem,
  Photos,
  SyncQueue
], daos: [
  InspectionDao,
  InspectionItemDao,
  PhotoDao,
  SyncQueueDao,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {},
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, "field_inspect.db"));
    return NativeDatabase.createInBackground(file);
  });
}
