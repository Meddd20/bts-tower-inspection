import 'dart:io';

import 'package:bts_tower_inspection/core/database/app_database.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

class PdfService {
  Future<void> generateAndShare({
    required Inspection inspection,
    required List<InspectionItemData> items,
    required List<Photo> photos,
    required String technicianName,
  }) async {
    final pdf = await _buildPdf(
      inspection: inspection,
      items: items,
      photos: photos,
      technicianName: technicianName,
    );

    final dir = await getTemporaryDirectory();
    final fileName = "sitecheck_${inspection.id.substring(0, 8)}.pdf";
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(await pdf.save());

    await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: "application/pdf")], subject: "Inspection Report - ${inspection.title}"));
  }

  Future<pw.Document> _buildPdf({
    required Inspection inspection,
    required List<InspectionItemData> items,
    required List<Photo> photos,
    required String technicianName,
  }) async {
    final pdf = pw.Document();

    final photosByItem = <String, List<Photo>>{};
    for (final photo in photos) {
      photosByItem.putIfAbsent(photo.itemId, () => []).add(photo);
    }

    final okCount = items.where((i) => i.statusResult == "ok").length;
    final attentionCount = items.where((i) => i.statusResult == "attention").length;
    final criticalCount = items.where((i) => i.statusResult == "critical").length;

    final itemWidgets = await _buildItems(items, photosByItem);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        build: (context) => [
          _buildHeader(inspection, technicianName),
          pw.SizedBox(height: 20),
          _buildSummary(okCount, attentionCount, criticalCount),
          pw.SizedBox(height: 20),
          pw.Center(
            child: pw.Text(
              'CHECKLIST',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey600,
                letterSpacing: 0.5,
              ),
            ),
          ),
          pw.SizedBox(height: 8),
          ...itemWidgets,
          pw.SizedBox(height: 20),
          _buildFooter(inspection),
        ],
      ),
    );
    return pdf;
  }

  pw.Widget _buildHeader(Inspection inspection, String technicianName) {
    return pw.Container(
      width: double.infinity,
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFF185FA5),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      padding: const pw.EdgeInsets.all(20),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'INSPECTION REPORT',
                    style: pw.TextStyle(
                      fontSize: 9,
                      color: const PdfColor.fromInt(0xFFB5D4F4),
                      letterSpacing: 0.5,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    inspection.title,
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  if (inspection.locationName != null) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      inspection.locationName!,
                      style: const pw.TextStyle(
                        fontSize: 11,
                        color: PdfColor.fromInt(0xFFB5D4F4),
                      ),
                    ),
                  ],
                ],
              ),
              _buildStatusBadge(inspection.status),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              _buildHeaderInfo('Technician', technicianName),
              pw.SizedBox(width: 24),
              _buildHeaderInfo(
                'Assigned by',
                inspection.assignedBy ?? '-',
              ),
              pw.SizedBox(width: 24),
              _buildHeaderInfo(
                'Deadline',
                inspection.deadline != null ? _formatDate(inspection.deadline!) : '-',
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildHeaderInfo(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(
            fontSize: 9,
            color: PdfColor.fromInt(0xFFB5D4F4),
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildStatusBadge(String status) {
    final label = switch (status) {
      'assigned' => 'Assigned',
      'in_progress' => 'In progress',
      'completed' => 'Completed',
      _ => status,
    };

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFF0C447C),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Text(
        label,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
          color: const PdfColor.fromInt(0xFFB5D4F4),
        ),
      ),
    );
  }

  pw.Widget _buildSummary(int ok, int attention, int critical) {
    return pw.Row(
      children: [
        pw.Expanded(
          child: _buildSummaryCard(
            '$ok',
            'OK',
            const PdfColor.fromInt(0xFFEAF3DE),
            const PdfColor.fromInt(0xFF27500A),
            const PdfColor.fromInt(0xFF3B6D11),
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _buildSummaryCard(
            '$attention',
            'Attention',
            const PdfColor.fromInt(0xFFFAEEDA),
            const PdfColor.fromInt(0xFF633806),
            const PdfColor.fromInt(0xFF854F0B),
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _buildSummaryCard(
            '$critical',
            'Critical',
            const PdfColor.fromInt(0xFFFCEBEB),
            const PdfColor.fromInt(0xFF791F1F),
            const PdfColor.fromInt(0xFFA32D2D),
          ),
        ),
      ],
    );
  }

  pw.Widget _buildSummaryCard(
    String value,
    String label,
    PdfColor bg,
    PdfColor valueColor,
    PdfColor labelColor,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: bg,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
              color: valueColor,
            ),
          ),
          pw.Text(
            label,
            style: pw.TextStyle(fontSize: 10, color: labelColor),
          ),
        ],
      ),
    );
  }

  Future<List<pw.Widget>> _buildItems(
    List<InspectionItemData> items,
    Map<String, List<Photo>> photosByItem,
  ) async {
    final widgets = <pw.Widget>[];

    for (final item in items) {
      final itemPhotos = photosByItem[item.id] ?? [];
      widgets.add(await _buildItemCard(item, itemPhotos));
      widgets.add(pw.SizedBox(height: 8));
    }

    return widgets;
  }

  Future<pw.Widget> _buildItemCard(
    InspectionItemData item,
    List<Photo> photos,
  ) async {
    final statusConfig = switch (item.statusResult) {
      'ok' => (
          label: 'OK',
          bg: const PdfColor.fromInt(0xFFEAF3DE),
          text: const PdfColor.fromInt(0xFF27500A),
        ),
      'attention' => (
          label: 'Attention',
          bg: const PdfColor.fromInt(0xFFFAEEDA),
          text: const PdfColor.fromInt(0xFF633806),
        ),
      'critical' => (
          label: 'Critical',
          bg: const PdfColor.fromInt(0xFFFCEBEB),
          text: const PdfColor.fromInt(0xFF791F1F),
        ),
      _ => (
          label: 'Not filled',
          bg: const PdfColor.fromInt(0xFFF1EFE8),
          text: const PdfColor.fromInt(0xFF5F5E5A),
        ),
    };

    // Load foto dari local path
    final photoImages = <pw.MemoryImage>[];
    for (final photo in photos) {
      try {
        final file = File(photo.localPath);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          photoImages.add(pw.MemoryImage(bytes));
        }
      } catch (_) {
        // Skip foto yang gagal di-load
      }
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
          color: const PdfColor.fromInt(0xFFD3D1C7),
          width: 0.5,
        ),
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Label + status badge
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Text(
                  item.label,
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: const PdfColor.fromInt(0xFF2C2C2A),
                  ),
                ),
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: pw.BoxDecoration(
                  color: statusConfig.bg,
                  borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
                ),
                child: pw.Text(
                  statusConfig.label,
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: statusConfig.text,
                  ),
                ),
              ),
            ],
          ),

          // Notes
          if (item.notes != null) ...[
            pw.SizedBox(height: 6),
            pw.Text(
              item.notes!,
              style: const pw.TextStyle(
                fontSize: 11,
                color: PdfColor.fromInt(0xFF5F5E5A),
              ),
            ),
          ],

          // GPS
          if (item.latitude != null && item.longitude != null) ...[
            pw.SizedBox(height: 4),
            pw.Text(
              '${item.latitude!.toStringAsFixed(4)}, ${item.longitude!.toStringAsFixed(4)}',
              style: const pw.TextStyle(
                fontSize: 10,
                color: PdfColor.fromInt(0xFF888780),
              ),
            ),
          ],

          // Photos
          if (photoImages.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Row(
              children: photoImages
                  .map((img) => pw.Expanded(
                        child: pw.Padding(
                          padding: const pw.EdgeInsets.only(right: 6),
                          child: pw.ClipRRect(
                            horizontalRadius: 6,
                            verticalRadius: 6,
                            child: pw.Image(
                              img,
                              height: 80,
                              fit: pw.BoxFit.cover,
                            ),
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _buildFooter(Inspection inspection) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFFF1EFE8),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Generated by SiteCheck',
            style: const pw.TextStyle(
              fontSize: 10,
              color: PdfColor.fromInt(0xFF888780),
            ),
          ),
          pw.Text(
            _formatDateTime(DateTime.now()),
            style: const pw.TextStyle(
              fontSize: 10,
              color: PdfColor.fromInt(0xFF888780),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  String _formatDateTime(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $h:$m';
  }
}
