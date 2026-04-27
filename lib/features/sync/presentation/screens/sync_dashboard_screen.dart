import 'package:bts_tower_inspection/core/widgets/app_bottom_nav.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/core_providers.dart';
import '../../presentation/providers/sync_provider.dart';

class SyncDashboardScreen extends ConsumerWidget {
  const SyncDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncProvider);
    final connectivity = ref.watch(connectivityProvider);
    final syncQueue = ref.watch(syncQueueStreamProvider);

    final isOnline = connectivity.when(
      data: (result) => result != ConnectivityResult.none,
      error: (_, __) => true,
      loading: () => true,
    );

    final syncList = syncQueue.value ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFFF1EFE8),
      body: SafeArea(
        child: Column(
          children: [
            _AppBar(
              isOnline: isOnline,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                children: [
                  // Stats grid
                  _StatsGrid(
                    pendingCount: syncState.pendingCount,
                    failedCount: syncList.where((s) => s.status == "failed").length,
                    syncedCount: syncList.where((s) => s.status == "done").length,
                    lastSyncAt: syncState.lastSyncAt,
                  ),
                  const SizedBox(height: 12),

                  // Sync button
                  _SyncButton(
                    isSyncing: syncState.isSyncing,
                    isOnline: isOnline,
                    onSync: () {
                      ref.read(syncProvider.notifier).syncNow();
                    },
                  ),
                  const SizedBox(height: 12),

                  // Error banner
                  if (syncState.error != null) _ErrorBanner(message: syncState.error!),

                  // Queue list
                  const _SectionLabel(),
                  ...syncQueue.when(
                    loading: () => [
                      const Center(child: CircularProgressIndicator(color: Color(0xFF185FA5))),
                    ],
                    error: (_, __) => [
                      const Center(child: Text('Gagal load queue')),
                    ],
                    data: (items) => items.isEmpty
                        ? [
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'Queue kosong',
                                  style: TextStyle(color: Color(0xFF888780)),
                                ),
                              ),
                            ),
                          ]
                        : items.map((item) => _QueueCard(queue: item)).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
    );
  }
}

// ─── AppBar ───────────────────────────────────────────────────

class _AppBar extends StatelessWidget {
  final bool isOnline;
  const _AppBar({required this.isOnline});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Sync',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w500,
              color: Color(0xFF2C2C2A),
            ),
          ),
          _ConnectivityBadge(isOnline: isOnline),
        ],
      ),
    );
  }
}

// ─── Connectivity badge ───────────────────────────────────────

class _ConnectivityBadge extends StatelessWidget {
  final bool isOnline;
  const _ConnectivityBadge({required this.isOnline});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isOnline ? const Color(0xFFEAF3DE) : const Color(0xFFF1EFE8),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: isOnline ? const Color(0xFF3B6D11) : const Color(0xFF888780),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            isOnline ? 'Online' : 'Offline',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: isOnline ? const Color(0xFF27500A) : const Color(0xFF5F5E5A),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Stats grid ───────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  final int pendingCount;
  final int failedCount;
  final int syncedCount;
  final DateTime? lastSyncAt;

  const _StatsGrid({
    required this.pendingCount,
    required this.failedCount,
    required this.syncedCount,
    required this.lastSyncAt,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      childAspectRatio: 2.2,
      children: [
        _StatCard(
          value: '$pendingCount',
          label: 'Pending',
          bg: const Color(0xFFFAEEDA),
          valueColor: const Color(0xFF633806),
          labelColor: const Color(0xFF854F0B),
        ),
        _StatCard(
          value: '$failedCount',
          label: 'Failed',
          bg: const Color(0xFFFCEBEB),
          valueColor: const Color(0xFF791F1F),
          labelColor: const Color(0xFFA32D2D),
        ),
        _StatCard(
          value: '$syncedCount',
          label: 'Synced',
          bg: const Color(0xFFEAF3DE),
          valueColor: const Color(0xFF27500A),
          labelColor: const Color(0xFF3B6D11),
        ),
        _StatCard(
          value: lastSyncAt != null ? _timeAgo(lastSyncAt!) : 'Never',
          label: 'Last sync',
          bg: Colors.white,
          valueColor: const Color(0xFF2C2C2A),
          labelColor: const Color(0xFF5F5E5A),
          hasBorder: true,
        ),
      ],
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final Color bg;
  final Color valueColor;
  final Color labelColor;
  final bool hasBorder;

  const _StatCard({
    required this.value,
    required this.label,
    required this.bg,
    required this.valueColor,
    required this.labelColor,
    this.hasBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: hasBorder ? Border.all(color: const Color(0xFFD3D1C7), width: 0.5) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              color: valueColor,
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: labelColor),
          ),
        ],
      ),
    );
  }
}

// ─── Sync button ──────────────────────────────────────────────

class _SyncButton extends StatelessWidget {
  final bool isSyncing;
  final bool isOnline;
  final VoidCallback onSync;

  const _SyncButton({
    required this.isSyncing,
    required this.isOnline,
    required this.onSync,
  });

  @override
  Widget build(BuildContext context) {
    final canSync = isOnline && !isSyncing;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 48,
      decoration: BoxDecoration(
        color: canSync ? const Color(0xFF185FA5) : const Color(0xFF185FA5).withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: canSync ? onSync : null,
          child: Center(
            child: isSyncing
                ? const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Syncing...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  )
                : Text(
                    isOnline ? 'Sync now' : 'Offline — cannot sync',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

// ─── Error banner ─────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFCEBEB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFF09595), width: 0.5),
      ),
      child: Text(
        message,
        style: const TextStyle(fontSize: 12, color: Color(0xFFA32D2D)),
      ),
    );
  }
}

// ─── Section label ────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Text(
        'QUEUE',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: Color(0xFF5F5E5A),
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

// ─── Queue card ───────────────────────────────────────────────

class _QueueCard extends StatelessWidget {
  final SyncQueueData queue;
  const _QueueCard({required this.queue});

  @override
  Widget build(BuildContext context) {
    final isFailed = queue.status == 'failed';

    final badgeConfig = switch (queue.status) {
      'pending' => (
          label: 'Pending',
          bg: const Color(0xFFFAEEDA),
          text: const Color(0xFF633806),
        ),
      'failed' => (
          label: 'Failed',
          bg: const Color(0xFFFCEBEB),
          text: const Color(0xFF791F1F),
        ),
      'done' => (
          label: 'Synced',
          bg: const Color(0xFFEAF3DE),
          text: const Color(0xFF27500A),
        ),
      'processing' => (
          label: 'Syncing',
          bg: const Color(0xFFE6F1FB),
          text: const Color(0xFF0C447C),
        ),
      _ => (
          label: queue.status,
          bg: const Color(0xFFF1EFE8),
          text: const Color(0xFF5F5E5A),
        ),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD3D1C7), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      queue.entityId,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF2C2C2A),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      queue.operation,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF5F5E5A),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeConfig.bg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badgeConfig.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: badgeConfig.text,
                  ),
                ),
              ),
            ],
          ),
          if (isFailed && queue.nextRetryAt != null) ...[
            const SizedBox(height: 6),
            Text(
              'Retry at ${_formatTime(queue.nextRetryAt!)}',
              style: const TextStyle(fontSize: 11, color: Color(0xFFA32D2D)),
            ),
          ],
          if (queue.lastError != null && isFailed) ...[
            const SizedBox(height: 4),
            Text(
              queue.lastError!,
              style: const TextStyle(fontSize: 11, color: Color(0xFF888780)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
