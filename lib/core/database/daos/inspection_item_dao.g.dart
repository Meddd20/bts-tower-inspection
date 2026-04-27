// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inspection_item_dao.dart';

// ignore_for_file: type=lint
mixin _$InspectionItemDaoMixin on DatabaseAccessor<AppDatabase> {
  $InspectionsTable get inspections => attachedDatabase.inspections;
  $InspectionItemTable get inspectionItem => attachedDatabase.inspectionItem;
  InspectionItemDaoManager get managers => InspectionItemDaoManager(this);
}

class InspectionItemDaoManager {
  final _$InspectionItemDaoMixin _db;
  InspectionItemDaoManager(this._db);
  $$InspectionsTableTableManager get inspections =>
      $$InspectionsTableTableManager(_db.attachedDatabase, _db.inspections);
  $$InspectionItemTableTableManager get inspectionItem =>
      $$InspectionItemTableTableManager(
          _db.attachedDatabase, _db.inspectionItem);
}
