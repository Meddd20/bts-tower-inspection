import 'package:bts_tower_inspection/core/database/app_database.dart';
import 'package:bts_tower_inspection/features/inspection/presentation/providers/inspection_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ChecklistItemState {
  final String? selectedStatus;
  final String notes;
  final bool isLoading;
  final String? error;

  const ChecklistItemState({
    this.selectedStatus,
    this.notes = '',
    this.isLoading = false,
    this.error,
  });

  bool get isValid => selectedStatus != null;

  ChecklistItemState copyWith({
    String? selectedStatus,
    String? notes,
    bool? isLoading,
    String? error,
    bool clearStatus = false,
    bool clearError = false,
  }) {
    return ChecklistItemState(
      selectedStatus: clearStatus ? null : selectedStatus ?? this.selectedStatus,
      notes: notes ?? this.notes,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class ChecklistItemNotifier extends Notifier<ChecklistItemState> {
  @override
  ChecklistItemState build() {
    return const ChecklistItemState();
  }

  void selectStatus(String status) {
    state = state.copyWith(
      selectedStatus: status,
      clearError: true,
    );
  }

  void updateNotes(String notes) {
    state = state.copyWith(notes: notes);
  }

  Future<void> submit({required String itemId, double? latitude, double? longitude}) async {
    if (state.selectedStatus == null) {
      state = state.copyWith(error: "Pilih status item terlebih dahulu");
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      await ref.read(inspectionItemRepositoryProvider).submitItemResult(
            itemId,
            statusResult: state.selectedStatus!,
            notes: state.notes.isEmpty ? null : state.notes,
            latitude: latitude,
            longitude: longitude,
          );

      state = const ChecklistItemState();
    } catch (e) {
      state = state.copyWith(
        error: e.toString(),
        isLoading: false,
      );
    }
  }
}

final checklistItemProvider =
    NotifierProvider.family<ChecklistItemNotifier, ChecklistItemState, String>((itemId) => ChecklistItemNotifier());

final inspectionItemsProvider = StreamProvider.family<List<InspectionItemData>, String>((ref, inspectionId) {
  return ref.watch(inspectionItemRepositoryProvider).watchByInspectionId(inspectionId);
});

final itemPhotosProvider = StreamProvider.family<List<Photo>, String>((ref, itemId) {
  return ref.watch(photoRepositoryProvider).watchByItemId(itemId);
});
