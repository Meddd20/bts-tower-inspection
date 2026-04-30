import 'dart:io';
import 'package:bts_tower_inspection/features/inspection/presentation/providers/checklist_provider.dart';
import 'package:bts_tower_inspection/features/photo/data/photo_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import '../providers/inspection_provider.dart';
import '../../../../core/database/app_database.dart';

class ChecklistItemScreen extends ConsumerStatefulWidget {
  final String itemId;
  final String inspectionId;
  final int itemIndex;
  final int totalItems;

  const ChecklistItemScreen({
    super.key,
    required this.itemId,
    required this.inspectionId,
    required this.itemIndex,
    required this.totalItems,
  });

  @override
  ConsumerState<ChecklistItemScreen> createState() => _ChecklistItemScreenState();
}

class _ChecklistItemScreenState extends ConsumerState<ChecklistItemScreen> {
  final _notesController = TextEditingController();
  final _picker = ImagePicker();
  Position? _position;
  bool _initialized = false;
  String? _originalStatus;
  String _originalNotes = '';

  @override
  void initState() {
    super.initState();
    _captureGPS();
  }

  void _initializeFromItem(InspectionItemData item) {
    if (_initialized) return;
    _initialized = true;
    _originalStatus = item.statusResult;
    _originalNotes = item.notes ?? '';
    if (item.statusResult != null) {
      ref.read(checklistItemProvider(widget.itemId).notifier).selectStatus(item.statusResult!);
    }
    if (_originalNotes.isNotEmpty) {
      setState(() => _notesController.text = _originalNotes);
      ref.read(checklistItemProvider(widget.itemId).notifier).updateNotes(_originalNotes);
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _captureGPS() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      setState(() => _position = position);
      ref.read(inspectionItemRepositoryProvider).startItem(widget.itemId, position.latitude, position.longitude);
    } catch (_) {}
  }

  Future<void> _deletePhoto(Photo photo) async {
    await ref.read(photoRepositoryProvider).softDeletePhoto(photo.id);
    if (!mounted) return;

    bool undone = false;
    final controller = ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Foto dihapus'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            undone = true;
            ref.read(photoRepositoryProvider).restorePhoto(photo);
          },
        ),
        duration: const Duration(seconds: 4),
      ),
    );

    await controller.closed;
    if (!undone) {
      final file = File(photo.localPath);
      if (await file.exists()) await file.delete();
    }
  }

  Future<void> _pickPhoto() async {
    final photos = ref.read(itemPhotosProvider(widget.itemId)).value ?? [];
    if (photos.length >= 3) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => const _PhotoSourceSheet(),
    );
    if (source == null) return;

    final file = await _picker.pickImage(source: source, imageQuality: 80);
    if (file == null) return;

    try {
      await ref.read(photoRepositoryProvider).addPhoto(widget.itemId, file.path, photos.length);
    } on PhotoLimitException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Terjadi kesalahan, coba lagi')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final itemState = ref.watch(checklistItemProvider(widget.itemId));
    final photoAsync = ref.watch(itemPhotosProvider(widget.itemId));
    final inspectionItems = ref.watch(inspectionItemsProvider(widget.inspectionId));

    InspectionItemData? currentItem;

    final items = inspectionItems.value ?? [];
    try {
      currentItem = items.firstWhere((i) => i.id == widget.itemId);
    } catch (_) {
      currentItem = null;
    }

    if (!_initialized && currentItem != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _initializeFromItem(currentItem!));
    }

    final hasChanges = itemState.selectedStatus != _originalStatus || _notesController.text != _originalNotes;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;

        if (hasChanges) {
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Unsaved changes'),
              content: const Text('Keluar tanpa menyimpan?'),
              actions: [
                TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('Batal'),
                ),
                TextButton(
                  onPressed: () {
                    context.pop();
                    context.pop();
                  },
                  child: const Text('Keluar'),
                ),
              ],
            ),
          );
          return;
        }
        context.pop();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF1EFE8),
        body: SafeArea(
          child: Column(
            children: [
              _AppBar(
                label: currentItem?.label ?? "Item",
                itemIndex: widget.itemIndex,
                totalItems: widget.totalItems,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                  children: [
                    // GPS info
                    _GpsInfo(position: _position),
                    const SizedBox(height: 14),

                    // Status selector
                    const _SectionLabel(label: 'Status'),
                    const SizedBox(height: 8),
                    _StatusSelector(
                      selected: itemState.selectedStatus,
                      onSelect: (status) {
                        ref.read(checklistItemProvider(widget.itemId).notifier).selectStatus(status);
                      },
                    ),
                    const SizedBox(height: 16),

                    // Notes
                    const _SectionLabel(label: 'Notes', isOptional: true),
                    const SizedBox(height: 8),
                    _NotesField(
                      controller: _notesController,
                      onChanged: (notes) {
                        ref.read(checklistItemProvider(widget.itemId).notifier).updateNotes(notes);
                      },
                    ),
                    const SizedBox(height: 14),

                    // Photos
                    _PhotosSection(
                      photos: photoAsync.value ?? [],
                      onAdd: _pickPhoto,
                      onDelete: _deletePhoto,
                    ),
                    const SizedBox(height: 16),

                    // Error
                    if (itemState.error != null) _ErrorBox(message: itemState.error!),

                    // Buttons
                    _ActionButtons(
                      isLoading: itemState.isLoading,
                      hasChanges: hasChanges,
                      onSave: () async {
                        await ref.read(checklistItemProvider(widget.itemId).notifier).submit(
                            itemId: widget.itemId, latitude: _position?.latitude, longitude: _position?.longitude);

                        if (context.mounted) {
                          context.pop();
                        }
                      },
                      onNext: () {
                        if (widget.itemIndex + 1 < widget.totalItems) {
                          context.pushReplacement(
                              "/inspection/${widget.inspectionId}/item/${items[widget.itemIndex + 1].id}",
                              extra: {
                                "itemIndex": widget.itemIndex + 1,
                                "totalItems": widget.totalItems,
                              });
                        } else {
                          context.pop();
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── AppBar ───────────────────────────────────────────────────

class _AppBar extends StatelessWidget {
  final String label;
  final int itemIndex;
  final int totalItems;

  const _AppBar({
    required this.label,
    required this.itemIndex,
    required this.totalItems,
  });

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
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Color(0xFF2C2C2A),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            '$itemIndex / $totalItems',
            style: const TextStyle(fontSize: 12, color: Color(0xFF5F5E5A)),
          ),
        ],
      ),
    );
  }
}

// ─── GPS info ─────────────────────────────────────────────────

class _GpsInfo extends StatelessWidget {
  final Position? position;
  const _GpsInfo({this.position});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F1FB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFB5D4F4), width: 0.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF185FA5)),
          const SizedBox(width: 8),
          Text(
            position != null
                ? 'GPS captured · ${position!.latitude.toStringAsFixed(4)}, ${position!.longitude.toStringAsFixed(4)}'
                : 'Capturing GPS...',
            style: const TextStyle(fontSize: 12, color: Color(0xFF0C447C)),
          ),
        ],
      ),
    );
  }
}

// ─── Section label ────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String label;
  final bool isOptional;
  const _SectionLabel({required this.label, this.isOptional = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Color(0xFF5F5E5A),
            letterSpacing: 0.3,
          ),
        ),
        if (isOptional) ...[
          const SizedBox(width: 4),
          const Text(
            '(optional)',
            style: TextStyle(fontSize: 11, color: Color(0xFF888780)),
          ),
        ],
      ],
    );
  }
}

// ─── Status selector ──────────────────────────────────────────

class _StatusSelector extends StatelessWidget {
  final String? selected;
  final ValueChanged<String> onSelect;

  const _StatusSelector({
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatusButton(
          label: 'OK',
          value: 'ok',
          selected: selected,
          activeColor: const Color(0xFFEAF3DE),
          activeBorder: const Color(0xFF97C459),
          activeText: const Color(0xFF27500A),
          onTap: onSelect,
        ),
        const SizedBox(width: 8),
        _StatusButton(
          label: 'Attention',
          value: 'attention',
          selected: selected,
          activeColor: const Color(0xFFFAEEDA),
          activeBorder: const Color(0xFFEF9F27),
          activeText: const Color(0xFF633806),
          onTap: onSelect,
        ),
        const SizedBox(width: 8),
        _StatusButton(
          label: 'Critical',
          value: 'critical',
          selected: selected,
          activeColor: const Color(0xFFFCEBEB),
          activeBorder: const Color(0xFFF09595),
          activeText: const Color(0xFF791F1F),
          onTap: onSelect,
        ),
      ],
    );
  }
}

class _StatusButton extends StatelessWidget {
  final String label;
  final String value;
  final String? selected;
  final Color activeColor;
  final Color activeBorder;
  final Color activeText;
  final ValueChanged<String> onTap;

  const _StatusButton({
    required this.label,
    required this.value,
    required this.selected,
    required this.activeColor,
    required this.activeBorder,
    required this.activeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = selected == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? activeColor : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isActive ? activeBorder : const Color(0xFFD3D1C7),
              width: 0.5,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isActive ? activeText : const Color(0xFF5F5E5A),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Notes field ──────────────────────────────────────────────

class _NotesField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _NotesField({
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      maxLines: 3,
      style: const TextStyle(fontSize: 13, color: Color(0xFF2C2C2A)),
      decoration: InputDecoration(
        hintText: 'Add notes here...',
        hintStyle: const TextStyle(color: Color(0xFFB4B2A9), fontSize: 13),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFD3D1C7), width: 0.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFD3D1C7), width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF378ADD), width: 0.5),
        ),
        contentPadding: const EdgeInsets.all(12),
      ),
    );
  }
}

// ─── Photos section ───────────────────────────────────────────

class _PhotosSection extends StatelessWidget {
  final List<Photo> photos;
  final VoidCallback onAdd;
  final ValueChanged<Photo> onDelete;

  const _PhotosSection({
    required this.photos,
    required this.onAdd,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const _SectionLabel(label: 'Photos'),
            Text(
              '${photos.length} / 3',
              style: const TextStyle(fontSize: 11, color: Color(0xFF888780)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            // Add button
            if (photos.length < 3)
              Expanded(
                child: GestureDetector(
                  onTap: onAdd,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFFB4B2A9),
                          width: 0.5,
                          style: BorderStyle.solid,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.add_rounded, color: Color(0xFFB4B2A9), size: 20),
                          SizedBox(height: 4),
                          Text('Add', style: TextStyle(fontSize: 10, color: Color(0xFFB4B2A9))),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // Existing photos
            ...photos.map((photo) => Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              File(photo.localPath),
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () => onDelete(photo),
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.55),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close_rounded, size: 13, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )),

            // Empty slots
            ...List.generate(
              (3 - photos.length - (photos.length < 3 ? 1 : 0)).clamp(0, 3),
              (_) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1EFE8),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFFD3D1C7),
                          width: 0.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ─── Photo source sheet ───────────────────────────────────────

class _PhotoSourceSheet extends StatelessWidget {
  const _PhotoSourceSheet();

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
        children: [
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
          const Text(
            'Pilih sumber foto',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF2C2C2A)),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _SourceOption(
                  icon: Icons.camera_alt_outlined,
                  label: 'Kamera',
                  onTap: () => Navigator.of(context).pop(ImageSource.camera),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SourceOption(
                  icon: Icons.photo_library_outlined,
                  label: 'Galeri',
                  onTap: () => Navigator.of(context).pop(ImageSource.gallery),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SourceOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SourceOption({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFF1EFE8),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFD3D1C7), width: 0.5),
        ),
        child: Column(
          children: [
            Icon(icon, size: 24, color: const Color(0xFF185FA5)),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF2C2C2A))),
          ],
        ),
      ),
    );
  }
}

// ─── Error box ────────────────────────────────────────────────

class _ErrorBox extends StatelessWidget {
  final String message;
  const _ErrorBox({required this.message});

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
        style: const TextStyle(fontSize: 13, color: Color(0xFFA32D2D)),
      ),
    );
  }
}

// ─── Action buttons ───────────────────────────────────────────

class _ActionButtons extends StatelessWidget {
  final bool isLoading;
  final bool hasChanges;
  final VoidCallback onSave;
  final VoidCallback onNext;

  const _ActionButtons({
    required this.isLoading,
    required this.hasChanges,
    required this.onSave,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 48,
            decoration: BoxDecoration(
              color:
                  (!hasChanges || isLoading) ? const Color(0xFF185FA5).withValues(alpha: 0.4) : const Color(0xFF185FA5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: (isLoading || !hasChanges) ? null : onSave,
                child: Center(
                  child: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Save item',
                          style: TextStyle(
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
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onNext,
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFD3D1C7), width: 0.5),
            ),
            child: const Center(
              child: Text(
                'Next →',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF5F5E5A),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
