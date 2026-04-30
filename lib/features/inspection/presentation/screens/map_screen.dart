import 'package:bts_tower_inspection/core/database/app_database.dart';
import 'package:bts_tower_inspection/core/widgets/app_bottom_nav.dart';
import 'package:bts_tower_inspection/features/inspection/presentation/providers/inspection_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'dart:ui' as ui;

class MapScreen extends ConsumerWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inspectionsAsync = ref.watch(inspectionsProvider);
    final inspections = inspectionsAsync.value ?? [];

    final mapped = inspections.where((i) => i.latitude != null && i.longitude != null).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF1EFE8),
      body: SafeArea(
        child: Column(
          children: [
            _AppBar(siteCount: mapped.length),
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCenter: mapped.isEmpty
                          ? const LatLng(-8.6705, 115.2126)
                          : LatLng(mapped.first.latitude!, mapped.first.longitude!),
                      initialZoom: 11,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: "com.example.bts_tower_inspection",
                      ),
                      MarkerLayer(
                        markers: mapped
                            .map(
                              (inspection) => Marker(
                                point: LatLng(inspection.latitude!, inspection.longitude!),
                                width: 40,
                                height: 40,
                                child: GestureDetector(
                                  onTap: () => _showInspectionSheet(context, inspection),
                                  child: _MapPin(status: inspection.status),
                                ),
                              ),
                            )
                            .toList(),
                      )
                    ],
                  ),
                  const Positioned(
                    bottom: 16,
                    right: 16,
                    child: _Legend(),
                  ),
                  if (mapped.isEmpty)
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFD3D1C7),
                            width: 0.5,
                          ),
                        ),
                        child: const Text(
                          'No inspection sites with coordinates',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF5F5E5A),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            )
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 1),
    );
  }

  void _showInspectionSheet(
    BuildContext context,
    Inspection inspection,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _InspectionSheet(inspection: inspection),
    );
  }
}

// ─── AppBar ───────────────────────────────────────────────────

class _AppBar extends StatelessWidget {
  final int siteCount;
  const _AppBar({required this.siteCount});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Map',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w500,
              color: Color(0xFF2C2C2A),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFD3D1C7), width: 0.5),
            ),
            child: Text(
              '$siteCount sites',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF5F5E5A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Map pin ──────────────────────────────────────────────────

class _MapPin extends StatelessWidget {
  final String status;
  const _MapPin({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'assigned' => const Color(0xFF185FA5),
      'in_progress' => const Color(0xFFBA7517),
      'completed' => const Color(0xFF3B6D11),
      _ => const Color(0xFF888780),
    };

    return Column(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        // Pin tail
        CustomPaint(
          size: const Size(10, 6),
          painter: _PinTailPainter(color: color),
        ),
      ],
    );
  }
}

class _PinTailPainter extends CustomPainter {
  final Color color;
  const _PinTailPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = ui.Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ─── Legend ───────────────────────────────────────────────────

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD3D1C7), width: 0.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          _LegendItem(color: Color(0xFF185FA5), label: 'Assigned'),
          SizedBox(height: 5),
          _LegendItem(color: Color(0xFFBA7517), label: 'In progress'),
          SizedBox(height: 5),
          _LegendItem(color: Color(0xFF3B6D11), label: 'Completed'),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF2C2C2A),
          ),
        ),
      ],
    );
  }
}

// ─── Inspection bottom sheet ──────────────────────────────────

class _InspectionSheet extends StatelessWidget {
  final Inspection inspection;
  const _InspectionSheet({required this.inspection});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFD3D1C7),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      inspection.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF2C2C2A),
                      ),
                    ),
                    if (inspection.locationName != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 12,
                            color: Color(0xFF888780),
                          ),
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
                    ],
                  ],
                ),
              ),
              _StatusBadge(status: inspection.status),
            ],
          ),

          const SizedBox(height: 16),

          // Action button
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: () {
                context.pop(); // tutup sheet
                context.push('/inspection/${inspection.id}');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: inspection.status == 'completed' ? const Color(0xFFEAF3DE) : const Color(0xFF185FA5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  inspection.status == 'completed'
                      ? 'View report'
                      : inspection.status == 'in_progress'
                          ? 'Continue'
                          : 'Open inspection',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: inspection.status == 'completed' ? const Color(0xFF27500A) : Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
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
