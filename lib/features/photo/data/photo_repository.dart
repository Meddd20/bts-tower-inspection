import 'dart:io';

import 'package:bts_tower_inspection/core/database/app_database.dart';
import 'package:drift/drift.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

class PhotoRepository {
  final AppDatabase _db;

  PhotoRepository(this._db);

  Stream<List<Photo>> watchByItemId(String itemId) => _db.photoDao.watchByItem(itemId);

  Future<List<Photo>> getPendingUploads() => _db.photoDao.getPendingUploads();

  Future<List<Photo>> getByInspectionId(String inspectionId) => _db.photoDao.getByInspectionId(inspectionId);

  Future<void> addPhoto(String itemId, String localPath, int currentCount) async {
    if (currentCount >= 3) throw PhotoLimitException();

    final dir = await getApplicationDocumentsDirectory();
    final photosDir = Directory(p.join(dir.path, "inspection_photos"));

    if (!await photosDir.exists()) {
      await photosDir.create(recursive: true);
    }

    final fileName = "${DateTime.now().millisecondsSinceEpoch}.jpg";
    final targetPath = p.join(photosDir.path, fileName);

    var compressed = await FlutterImageCompress.compressAndGetFile(
      localPath,
      targetPath,
      quality: 70,
      minHeight: 720,
      minWidth: 1280,
    );

    if (compressed == null) throw Exception("Gagal compress foto");
    final fileSize = await compressed.length();

    await _db.photoDao.insertPhoto(PhotosCompanion(
      id: Value(const Uuid().v4()),
      itemId: Value(itemId),
      localPath: Value(targetPath),
      compressedSized: Value(fileSize),
      uploadStatus: Value("pending"),
      sortOrder: Value(currentCount),
      createdAt: Value(DateTime.now()),
    ));
  }

  Future<void> deletePhoto(String photoId, String localPath) async {
    await _db.photoDao.deletePhoto(photoId);
    final file = File(localPath);
    if (await file.exists()) await file.delete();
  }

  Future<void> softDeletePhoto(String photoId) => _db.photoDao.deletePhoto(photoId);

  Future<void> restorePhoto(Photo photo) => _db.photoDao.insertPhoto(PhotosCompanion(
        id: Value(photo.id),
        itemId: Value(photo.itemId),
        localPath: Value(photo.localPath),
        compressedSized: Value(photo.compressedSized),
        uploadStatus: Value(photo.uploadStatus),
        sortOrder: Value(photo.sortOrder),
        createdAt: Value(photo.createdAt),
      ));

  Future<void> updateUploadStatus(String photoId, String status, {String? remoteUrl, int? progress}) async {
    await _db.photoDao.updateUploadStatus(photoId, status, remoteUrl: remoteUrl, progress: progress);
  }
}

class PhotoLimitException implements Exception {
  @override
  String toString() => 'Maksimal 3 foto per item';
}
