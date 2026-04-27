import 'dart:async';

import 'package:bts_tower_inspection/features/inspection/presentation/providers/inspection_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class InspectionNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() async {
    await fetchAll();
  }

  Future<void> fetchAll() async => ref.read(inspectionRepositoryProvider).fetchAll();

  Future<void> fetchDetail(String inspectionId) async =>
      ref.read(inspectionRepositoryProvider).fetchDetail(inspectionId);

  Future<void> startInspection(String inspectionId) async =>
      ref.read(inspectionRepositoryProvider).startInspection(inspectionId);

  Future<void> completeInspection(String inspectionId) async =>
      ref.read(inspectionRepositoryProvider).completeInspection(inspectionId);
}

final inspectionNotifierProvider = AsyncNotifierProvider<InspectionNotifier, void>(
  InspectionNotifier.new,
);
