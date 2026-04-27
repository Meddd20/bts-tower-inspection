import 'package:bts_tower_inspection/core/database/app_database.dart';
import 'package:bts_tower_inspection/core/providers/core_providers.dart';
import 'package:bts_tower_inspection/features/inspection/data/inspection_items_repository.dart';
import 'package:bts_tower_inspection/features/inspection/data/inspection_repository.dart';
import 'package:bts_tower_inspection/features/photo/data/photo_repository.dart';
import 'package:bts_tower_inspection/features/photo/data/photo_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

final filterProvider = StateProvider<String>((ref) => "all");

final inspectionRepositoryProvider = Provider<InspectionRepository>((ref) {
  return InspectionRepository(ref.watch(databaseProvider), ref.watch(inspectionServiceProvider));
});

final inspectionItemRepositoryProvider = Provider<InspectionItemsRepository>((ref) {
  return InspectionItemsRepository(ref.watch(databaseProvider));
});

final photoServiceProvider = Provider<PhotoService>((ref) {
  return PhotoService(ref.watch(dioProvider));
});

final photoRepositoryProvider = Provider<PhotoRepository>((ref) {
  return PhotoRepository(ref.watch(databaseProvider));
});

final inspectionsProvider = StreamProvider<List<Inspection>>((ref) {
  return ref.watch(inspectionRepositoryProvider).watchAll();
});

final pendingInspectionsProvider = StreamProvider<List<Inspection>>((ref) {
  return ref.watch(inspectionRepositoryProvider).watchPending();
});

final inspectionDetailProvider = StreamProvider.family<Inspection?, String>((ref, id) {
  return ref.watch(inspectionRepositoryProvider).watchById(id);
});

final inspectionProgressProvider = FutureProvider.family<Map<String, int>, String>((ref, inspectionId) {
  return ref.watch(inspectionItemRepositoryProvider).getProgress(inspectionId);
});
