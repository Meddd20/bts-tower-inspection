import 'dart:ui';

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

final inspectionProgressProvider = StreamProvider.family<Map<String, int>, String>((ref, inspectionId) {
  return ref.watch(inspectionItemRepositoryProvider).watchProgress(inspectionId);
});

final inspectionPhotosProvider = FutureProvider.family<List<Photo>, String>((ref, inspectionId) {
  return ref.watch(photoRepositoryProvider).getByInspectionId(inspectionId);
});

final inspectionCallToActionProvider = Provider<({String text, Color color})>((ref) {
  final inspections = ref.watch(inspectionsProvider).value ?? [];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  final overdue =
      inspections.where((i) => i.deadline != null && i.deadline!.isBefore(today) && i.status != "completed").length;

  if (overdue > 0) {
    return (
      text: "$overdue inspection${overdue > 1 ? "s" : ""} overdue",
      color: const Color(0xFFA32D2D),
    );
  }

  final dueToday = inspections
      .where((i) =>
          i.deadline != null &&
          DateTime(i.deadline!.year, i.deadline!.month, i.deadline!.day) == today &&
          i.status != "completed")
      .length;

  if (dueToday > 0) {
    return (
      text: "$dueToday inspection${dueToday > 1 ? 's' : ''} due today",
      color: const Color(0xFFBA7517),
    );
  }

  final assigned = inspections.where((i) => i.status == "assigned" || i.status == "in_progress").length;

  if (assigned > 0) {
    return (text: "$assigned inspection${assigned > 1 ? 's' : ''} pending", color: const Color(0xFF5F5E5A));
  }

  return (text: "All caught up", color: const Color(0xFF3B6D11));
});
