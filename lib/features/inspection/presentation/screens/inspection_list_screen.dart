import 'package:bts_tower_inspection/core/widgets/app_bottom_nav.dart';
import 'package:bts_tower_inspection/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/inspection_provider.dart';
import '../providers/inspection_notifier.dart';
import '../../../../core/database/app_database.dart';

class InspectionListScreen extends ConsumerWidget {
  const InspectionListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(inspectionNotifierProvider);
    final inspectionsAsync = ref.watch(inspectionsProvider);
    final inspections = inspectionsAsync.value ?? [];
    final authState = ref.watch(authProvider);
    final selectedFilter = ref.watch(filterProvider);

    final callToAction = ref.watch(inspectionCallToActionProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF1EFE8),
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              userName: authState.user?.name ?? "",
              callToAction: callToAction.text,
              callToActionColor: callToAction.color,
            ),
            _StatsSummary(
              assigned: inspections.where((i) => i.status == "assigned").length,
              inProgress: inspections.where((i) => i.status == "in_progress").length,
              completed: inspections.where((i) => i.status == "completed").length,
            ),
            _FilterChips(
              selected: selectedFilter,
              onSelected: (filter) {
                ref.read(filterProvider.notifier).state = filter;
              },
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.read(inspectionNotifierProvider.notifier).fetchAll();
                },
                child: inspectionsAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: Color(0xFF185FA5)),
                  ),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (inspections) {
                    final filtered = selectedFilter == 'all'
                        ? inspections
                        : inspections.where((i) => i.status == selectedFilter).toList();

                    if (filtered.isEmpty) {
                      return const Center(
                        child: Text(
                          'Belum ada inspeksi',
                          style: TextStyle(color: Color(0xFF5F5E5A)),
                        ),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        return _InspectionCard(
                          inspection: filtered[index],
                          onTap: () {
                            context.push("/inspection/${inspections[index].id}");
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
    );
  }
}

// ─── Header ──────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final String userName;
  final String callToAction;
  final Color callToActionColor;
  const _Header({required this.userName, required this.callToAction, required this.callToActionColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good morning, $userName',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF2C2C2A),
                ),
              ),
              Text(
                callToAction,
                style: TextStyle(fontSize: 12, color: callToActionColor),
              ),
            ],
          ),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFF185FA5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.person_outline, color: Colors.white, size: 18),
          ),
        ],
      ),
    );
  }
}

// ─── Stats summary ───────────────────────────────────────────

class _StatsSummary extends StatelessWidget {
  final int assigned;
  final int inProgress;
  final int completed;

  const _StatsSummary({
    required this.assigned,
    required this.inProgress,
    required this.completed,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: Row(
        children: [
          _StatCard(label: 'Assigned', value: assigned, valueColor: const Color(0xFF2C2C2A)),
          const SizedBox(width: 8),
          _StatCard(label: 'In progress', value: inProgress, valueColor: const Color(0xFFBA7517)),
          const SizedBox(width: 8),
          _StatCard(label: 'Done', value: completed, valueColor: const Color(0xFF3B6D11)),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final Color valueColor;

  const _StatCard({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFD3D1C7), width: 0.5),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w500,
                color: valueColor,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF5F5E5A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Filter chips ─────────────────────────────────────────────

class _FilterChips extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelected;

  const _FilterChips({
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final filters = ['all', 'assigned', 'in_progress', 'completed'];
    final labels = {
      'all': 'All',
      'assigned': 'Assigned',
      'in_progress': 'In progress',
      'completed': 'Done',
    };

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: SizedBox(
        height: 30,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          scrollDirection: Axis.horizontal,
          itemCount: filters.length,
          separatorBuilder: (_, __) => const SizedBox(width: 6),
          itemBuilder: (context, i) {
            final filter = filters[i];
            final isActive = selected == filter;
            return GestureDetector(
              onTap: () => onSelected(filter),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: isActive ? const Color(0xFF185FA5) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: isActive ? null : Border.all(color: const Color(0xFFD3D1C7), width: 0.5),
                ),
                child: Text(
                  labels[filter]!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isActive ? Colors.white : const Color(0xFF5F5E5A),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ─── Inspection card ──────────────────────────────────────────

class _InspectionCard extends StatelessWidget {
  final Inspection inspection;
  final VoidCallback onTap;

  const _InspectionCard({
    required this.inspection,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFD3D1C7), width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    inspection.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF2C2C2A),
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _StatusBadge(status: inspection.status),
              ],
            ),
            const SizedBox(height: 8),
            if (inspection.locationName != null)
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 11, color: Color(0xFF888780)),
                  const SizedBox(width: 4),
                  Text(
                    inspection.locationName!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF5F5E5A),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _SyncBadge(syncStatus: inspection.syncStatus),
                if (inspection.deadline != null)
                  Text(
                    'Due ${_formatDate(inspection.deadline!)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF888780),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]}';
  }
}

// ─── Status badge ─────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final config = switch (status) {
      'assigned' => (
          label: 'Assigned',
          bg: const Color(0xFFE6F1FB),
          text: const Color(0xFF0C447C),
        ),
      'in_progress' => (
          label: 'In progress',
          bg: const Color(0xFFFAEEDA),
          text: const Color(0xFF633806),
        ),
      'completed' => (
          label: 'Completed',
          bg: const Color(0xFFEAF3DE),
          text: const Color(0xFF27500A),
        ),
      _ => (
          label: status,
          bg: const Color(0xFFF1EFE8),
          text: const Color(0xFF5F5E5A),
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: config.bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        config.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: config.text,
        ),
      ),
    );
  }
}

// ─── Sync badge ───────────────────────────────────────────────

class _SyncBadge extends StatelessWidget {
  final String syncStatus;
  const _SyncBadge({required this.syncStatus});

  @override
  Widget build(BuildContext context) {
    final config = switch (syncStatus) {
      'synced' => (
          label: 'Synced',
          bg: const Color(0xFFEAF3DE),
          dot: const Color(0xFF3B6D11),
          text: const Color(0xFF27500A),
        ),
      'pending' => (
          label: 'Pending sync',
          bg: const Color(0xFFFAEEDA),
          dot: const Color(0xFFBA7517),
          text: const Color(0xFF633806),
        ),
      'failed' => (
          label: 'Sync failed',
          bg: const Color(0xFFFCEBEB),
          dot: const Color(0xFFA32D2D),
          text: const Color(0xFF791F1F),
        ),
      _ => (
          label: 'Syncing',
          bg: const Color(0xFFE6F1FB),
          dot: const Color(0xFF185FA5),
          text: const Color(0xFF0C447C),
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: config.bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: config.dot,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            config.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: config.text,
            ),
          ),
        ],
      ),
    );
  }
}
