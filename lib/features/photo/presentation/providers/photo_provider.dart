import 'dart:async';

import 'package:bts_tower_inspection/core/providers/core_providers.dart';
import 'package:bts_tower_inspection/features/photo/data/photo_repository.dart';
import 'package:bts_tower_inspection/features/photo/data/photo_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final photoServiceProvider = Provider<PhotoService>((ref) {
  return PhotoService(ref.watch(dioProvider));
});

final photoRepositoryProvider = Provider<PhotoRepository>((ref) {
  return PhotoRepository(ref.watch(databaseProvider));
});

class PhotoNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> addPhoto(String itemId, String localPath, int currentCount) =>
      ref.read(photoRepositoryProvider).addPhoto(itemId, localPath, currentCount);

  Future<void> deletePhoto(String photoId, String localPath) =>
      ref.read(photoRepositoryProvider).deletePhoto(photoId, localPath);

  Future<void> updateUploadStatus(String photoId, String status, {String? remoteUrl, int? progress}) =>
      ref.read(photoRepositoryProvider).updateUploadStatus(photoId, status, remoteUrl: remoteUrl, progress: progress);
}

final photoNotifierProvider = AsyncNotifierProvider<PhotoNotifier, void>(PhotoNotifier.new);
