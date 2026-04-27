import 'package:bts_tower_inspection/core/database/app_database.dart';
import 'package:bts_tower_inspection/core/providers/core_providers.dart';
import 'package:bts_tower_inspection/features/inspection/presentation/providers/inspection_provider.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SyncState {
  final bool isSyncing;
  final bool isLoading;
  final int pendingCount;
  final DateTime? lastSyncAt;
  final String? error;
  const SyncState({
    this.isSyncing = false,
    this.isLoading = false,
    this.pendingCount = 0,
    this.lastSyncAt,
    this.error,
  });

  SyncState copyWith({
    bool? isSyncing,
    bool? isLoading,
    int? pendingCount,
    DateTime? lastSyncAt,
    String? error,
    bool clearError = false,
  }) {
    return SyncState(
      isSyncing: isSyncing ?? this.isSyncing,
      isLoading: isLoading ?? this.isLoading,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class SyncNotifier extends Notifier<SyncState> {
  @override
  SyncState build() {
    ref.listen(pendingInspectionsProvider, (_, next) {
      next.whenData((list) {
        state = state.copyWith(pendingCount: list.length);
      });
    });

    ref.listen(connectivityProvider, (previous, next) {
      next.whenData((status) {
        if (status == ConnectivityResult.mobile || status == ConnectivityResult.wifi) {
          syncNow();
        }
      });
    });

    return const SyncState();
  }

  Future<void> syncNow() async {
    if (state.isSyncing) return;

    state = state.copyWith(isSyncing: true, clearError: true);

    try {
      await ref.read(syncEngineProvider).runSync();

      state = state.copyWith(
        isSyncing: false,
        lastSyncAt: DateTime.now(),
      );
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        error: e.toString(),
      );
    }
  }

  Future<void> refreshPendingCount() async {
    final pending = ref.read(pendingInspectionsProvider);

    pending.whenData(((list) {
      state = state.copyWith(pendingCount: list.length);
    }));
  }
}

final syncProvider = NotifierProvider<SyncNotifier, SyncState>(
  SyncNotifier.new,
);

final syncQueueStreamProvider = StreamProvider<List<SyncQueueData>>((ref) {
  return ref.watch(databaseProvider).syncQueueDao.watchAll();
});
