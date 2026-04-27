import 'package:bts_tower_inspection/core/database/tables/inspection_item.dart';
import 'package:drift/drift.dart';

class Photos extends Table {
  TextColumn get id => text()();

  TextColumn get itemId => text().references(InspectionItem, #id)();
  TextColumn get localPath => text()(); // path file di device
  TextColumn get remoteUrl => text().nullable()(); // url setelah berhasil terupload ke server, null = belum terupload

  // ukurang setelah di compress dalam bytes, untuk tracking bverapa data penting yg diupload
  IntColumn get compressedSized => integer().withDefault(const Constant(0))();

  // "pending" || "uploading" || "uploaded" || "failed"
  TextColumn get uploadStatus => text().withDefault(const Constant("pending"))();

  IntColumn get uploadProgress => integer().withDefault(const Constant(0))();
  IntColumn get uploadRetryCount => integer().withDefault(const Constant(0))();

  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>>? get primaryKey => {id};
}
