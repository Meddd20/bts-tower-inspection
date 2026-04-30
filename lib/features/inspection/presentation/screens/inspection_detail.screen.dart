import 'package:bts_tower_inspection/core/providers/core_providers.dart';
import 'package:bts_tower_inspection/features/auth/presentation/providers/auth_provider.dart';
import 'package:bts_tower_inspection/features/inspection/data/inspection_repository.dart';
import 'package:bts_tower_inspection/features/inspection/presentation/providers/checklist_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/inspection_provider.dart';
import '../providers/inspection_notifier.dart';
import '../../../../core/database/app_database.dart';

class InspectionDetailScreen extends ConsumerStatefulWidget {
  final String inspectionId;
  const InspectionDetailScreen({super.key, required this.inspectionId});

  @override
  ConsumerState<InspectionDetailScreen> createState() => _InspectionDetailScreenState();
}

class _InspectionDetailScreenState extends ConsumerState<InspectionDetailScreen> {
  @override
  void initState() {
    super.initState();
    // initState jalan sebelum widget masuk ke widget tree. Riverpod butuh widget sudah ada di tree dulu baru bisa provide ref yang valid.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(inspectionNotifierProvider.notifier).fetchDetail(widget.inspectionId).catchError((_) {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final inspectionAsync = ref.watch(inspectionDetailProvider(widget.inspectionId));
    final itemsAsync = ref.watch(inspectionItemsProvider(widget.inspectionId));
    final items = itemsAsync.value ?? [];
    final progressAsync = ref.watch(inspectionProgressProvider(widget.inspectionId));
    final authState = ref.watch(authProvider);
    final technicianName = authState.user?.name ?? "Technician";
    final photosAsync = ref.watch(inspectionPhotosProvider(widget.inspectionId));
    final photos = photosAsync.value ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFFF1EFE8),
      body: SafeArea(
        child: inspectionAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: Color(0xFF185FA5)),
          ),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (inspection) {
            if (inspection == null) {
              return const Center(child: Text('Inspeksi tidak ditemukan'));
            }
            return Column(
              children: [
                _AppBar(
                  inspection: inspection,
                  generatePdf: () {
                    ref.read(pdfServiceProvoider).generateAndShare(
                        inspection: inspection, items: items, photos: photos, technicianName: technicianName);
                  },
                ),
                Expanded(
                  child: itemsAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(color: Color(0xFF185FA5)),
                    ),
                    error: (e, _) => Center(child: Text('Error: $e')),
                    data: (items) => _Body(
                      inspection: inspection,
                      items: items,
                      progress: progressAsync.value,
                      onItemTap: (item) {
                        context.push("/inspection/${widget.inspectionId}/item/${item.id}", extra: {
                          'itemIndex': items.indexOf(item),
                          'totalItems': items.length,
                        });
                      },
                      onSubmit: () async {
                        try {
                          ref.read(inspectionNotifierProvider.notifier).completeInspection(widget.inspectionId);
                        } on InspectionIncompleteException catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                        } catch (e) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text('Terjadi kesalahan, coba lagi')));
                        }
                      },
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ─── AppBar ───────────────────────────────────────────────────

class _AppBar extends StatelessWidget {
  final Inspection inspection;
  final void Function() generatePdf;
  const _AppBar({required this.inspection, required this.generatePdf});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.pop(),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFD3D1C7), width: 0.5),
              ),
              child: const Icon(Icons.chevron_left_rounded, color: Color(0xFF2C2C2A), size: 20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      inspection.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF2C2C2A),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (inspection.locationName != null)
                      Text(
                        inspection.locationName!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF5F5E5A),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _StatusBadge(status: inspection.status),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: generatePdf,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFF185FA5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.file_download_outlined, color: Colors.white, size: 18),
            ),
          )
        ],
      ),
    );
  }
}

// ─── Body ─────────────────────────────────────────────────────

class _Body extends StatelessWidget {
  final Inspection inspection;
  final List<InspectionItemData> items;
  final Map<String, int>? progress;
  final ValueChanged<InspectionItemData> onItemTap;
  final VoidCallback onSubmit;

  const _Body({
    required this.inspection,
    required this.items,
    required this.progress,
    required this.onItemTap,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final total = progress?['total'] ?? items.length;
    final completed = progress?['completed'] ?? 0;
    final allDone = completed == total && total > 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
      children: [
        // Progress bar
        _ProgressCard(completed: completed, total: total),
        const SizedBox(height: 12),

        // Info grid
        _InfoGrid(inspection: inspection),
        const SizedBox(height: 12),

        // Checklist label
        const Text(
          'CHECKLIST',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Color(0xFF5F5E5A),
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 8),

        // Items
        ...items.map((item) => _ItemCard(
              item: item,
              onTap: () => onItemTap(item),
            )),

        const SizedBox(height: 16),

        // Submit button
        _SubmitButton(
          allDone: allDone,
          remaining: total - completed,
          onSubmit: onSubmit,
        ),
      ],
    );
  }
}

// ─── Progress card ────────────────────────────────────────────

class _ProgressCard extends StatelessWidget {
  final int completed;
  final int total;
  const _ProgressCard({required this.completed, required this.total});

  @override
  Widget build(BuildContext context) {
    final progress = total > 0 ? completed / total : 0.0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD3D1C7), width: 0.5),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Progress',
                style: TextStyle(fontSize: 12, color: Color(0xFF5F5E5A)),
              ),
              Text(
                '$completed / $total items',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF2C2C2A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: const Color(0xFFF1EFE8),
              color: const Color(0xFF185FA5),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Info grid ────────────────────────────────────────────────

class _InfoGrid extends StatelessWidget {
  final Inspection inspection;
  const _InfoGrid({required this.inspection});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _InfoCard(
            label: 'Assigned by',
            value: inspection.assignedBy ?? '-',
            valueColor: const Color(0xFF2C2C2A),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _InfoCard(
            label: 'Deadline',
            value: inspection.deadline != null ? _formatDate(inspection.deadline!) : '-',
            valueColor: inspection.deadline != null && inspection.deadline!.isBefore(DateTime.now())
                ? const Color(0xFFA32D2D)
                : const Color(0xFF2C2C2A),
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

class _InfoCard extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  const _InfoCard({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD3D1C7), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF5F5E5A))),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: valueColor)),
        ],
      ),
    );
  }
}

// ─── Item card ────────────────────────────────────────────────

class _ItemCard extends StatelessWidget {
  final InspectionItemData item;
  final VoidCallback onTap;
  const _ItemCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDone = item.statusResult != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDone ? const Color(0xFFD3D1C7) : const Color(0xFFB5D4F4),
            width: 0.5,
          ),
        ),
        child: Row(
          children: [
            _ItemIcon(statusResult: item.statusResult),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isDone ? const Color(0xFF2C2C2A) : const Color(0xFF2C2C2A),
                    ),
                  ),
                  if (item.notes != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.notes!,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF5F5E5A)),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isDone)
              _ResultBadge(statusResult: item.statusResult!)
            else
              Row(
                children: [
                  Text(
                    'Isi',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: isDone ? const Color(0xFF888780) : const Color(0xFF185FA5),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 14,
                    color: isDone ? const Color(0xFF888780) : const Color(0xFF185FA5),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ItemIcon extends StatelessWidget {
  final String? statusResult;
  const _ItemIcon({this.statusResult});

  @override
  Widget build(BuildContext context) {
    if (statusResult == null) {
      return Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: const Color(0xFFF1EFE8),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFD3D1C7), width: 0.5),
        ),
      );
    }

    final color = switch (statusResult) {
      'ok' => const Color(0xFFEAF3DE),
      'attention' => const Color(0xFFFAEEDA),
      'critical' => const Color(0xFFFCEBEB),
      _ => const Color(0xFFF1EFE8),
    };

    final iconColor = switch (statusResult) {
      'ok' => const Color(0xFF3B6D11),
      'attention' => const Color(0xFFBA7517),
      'critical' => const Color(0xFFA32D2D),
      _ => const Color(0xFF888780),
    };

    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(
        statusResult == 'ok'
            ? Icons.check_rounded
            : statusResult == 'attention'
                ? Icons.warning_amber_rounded
                : Icons.close_rounded,
        size: 12,
        color: iconColor,
      ),
    );
  }
}

class _ResultBadge extends StatelessWidget {
  final String statusResult;
  const _ResultBadge({required this.statusResult});

  @override
  Widget build(BuildContext context) {
    final config = switch (statusResult) {
      'ok' => (label: 'OK', bg: const Color(0xFFEAF3DE), text: const Color(0xFF27500A)),
      'attention' => (label: 'Attention', bg: const Color(0xFFFAEEDA), text: const Color(0xFF633806)),
      'critical' => (label: 'Critical', bg: const Color(0xFFFCEBEB), text: const Color(0xFF791F1F)),
      _ => (label: statusResult, bg: const Color(0xFFF1EFE8), text: const Color(0xFF5F5E5A)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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

// ─── Submit button ────────────────────────────────────────────

class _SubmitButton extends StatelessWidget {
  final bool allDone;
  final int remaining;
  final VoidCallback onSubmit;

  const _SubmitButton({
    required this.allDone,
    required this.remaining,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            height: 50,
            decoration: BoxDecoration(
              color: allDone ? const Color(0xFF0F6E56) : const Color(0xFF185FA5).withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: allDone ? onSubmit : null,
                child: Center(
                  child: Text(
                    allDone ? 'Submit inspection' : 'Submit inspection',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (!allDone) ...[
          const SizedBox(height: 8),
          Text(
            '$remaining item${remaining > 1 ? 's' : ''} remaining',
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF888780),
            ),
          ),
        ],
      ],
    );
  }
}

// ─── Status badge ─────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final config = switch (status) {
      'assigned' => (label: 'Assigned', bg: const Color(0xFFE6F1FB), text: const Color(0xFF0C447C)),
      'in_progress' => (label: 'In progress', bg: const Color(0xFFFAEEDA), text: const Color(0xFF633806)),
      'completed' => (label: 'Completed', bg: const Color(0xFFEAF3DE), text: const Color(0xFF27500A)),
      _ => (label: status, bg: const Color(0xFFF1EFE8), text: const Color(0xFF5F5E5A)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: config.bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(config.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: config.text)),
    );
  }
}
