import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants.dart';
import '../models/models.dart';
import '../providers/keykeeper_controller.dart';
import '../widgets/common_widgets.dart';
import 'item_details_screen.dart';

/// Interactive storage photo screen allowing users to pinch-zoom/pan and manually
/// tap anywhere on the photo to drop, edit, or delete item markers (pins).
class PhotoMarkerScreen extends StatefulWidget {
  const PhotoMarkerScreen({
    super.key,
    required this.controller,
    required this.photoId,
    this.highlightItemId,
  });

  final KeyKeeperController controller;
  final int photoId;
  final int? highlightItemId;

  @override
  State<PhotoMarkerScreen> createState() => _PhotoMarkerScreenState();
}

class _PhotoMarkerScreenState extends State<PhotoMarkerScreen> {
  bool _markingMode = false;
  late bool _showLabels;
  final TransformationController _transformController = TransformationController();

  @override
  void initState() {
    super.initState();
    _showLabels = widget.controller.showMarkerLabels;
  }

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  Future<void> _onImageTap(
    TapUpDetails details,
    Size canvasSize,
    StoragePhotoModel photo,
  ) async {
    if (!_markingMode) return;
    HapticFeedback.selectionClick();
    final xRatio = (details.localPosition.dx / canvasSize.width).clamp(0.0, 1.0);
    final yRatio = (details.localPosition.dy / canvasSize.height).clamp(0.0, 1.0);
    await _openMarkerSheet(
      photo: photo,
      xRatio: xRatio,
      yRatio: yRatio,
    );
  }

  Future<void> _openMarkerSheet({
    required StoragePhotoModel photo,
    required double xRatio,
    required double yRatio,
    PhotoMarkerModel? existing,
  }) async {
    final labelCtrl = TextEditingController(text: existing?.label ?? '');
    int? selectedItemId = existing?.itemId;
    String selectedColor = existing?.colorHex ?? AppConstants.markerColors.first;

    // Prioritize items in this storage location first, then all other items.
    final ref = StorageRef(
      roomId: photo.roomId,
      cupboardId: photo.cupboardId,
      drawerId: photo.drawerId,
    );
    final localItems = widget.controller.allItemsUnderStorage(ref);
    final otherItems = widget.controller.items
        .where((i) => !localItems.any((l) => l.id == i.id))
        .toList();
    final allItems = [...localItems, ...otherItems];

    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottom = MediaQuery.of(ctx).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottom),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    existing == null ? 'Mark Item on Photo' : 'Edit Photo Marker',
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  if (allItems.isNotEmpty) ...[
                    DropdownButtonFormField<int?>(
                      value: allItems.any((i) => i.id == selectedItemId) ? selectedItemId : null,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Link to item (optional)',
                        prefixIcon: Icon(Icons.inventory_2_outlined),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Custom manual label only'),
                        ),
                        ...allItems.map((i) {
                          final isHere = localItems.any((l) => l.id == i.id);
                          return DropdownMenuItem<int?>(
                            value: i.id,
                            child: Text(
                              isHere ? i.name : '${i.name} (other location)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }),
                      ],
                      onChanged: (v) {
                        setSheetState(() {
                          selectedItemId = v;
                          if (v != null && labelCtrl.text.trim().isEmpty) {
                            final found = widget.controller.itemById(v);
                            if (found != null) labelCtrl.text = found.name;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: labelCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Marker label',
                      hintText: 'e.g., Spare house keys, Batteries',
                      prefixIcon: Icon(Icons.push_pin_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('Pin color', style: Theme.of(ctx).textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    children: AppConstants.markerColors.map((hex) {
                      final color = AppConstants.colorFromHex(hex);
                      final selected = selectedColor.toUpperCase() == hex.toUpperCase();
                      return GestureDetector(
                        onTap: () => setSheetState(() => selectedColor = hex),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: selected
                                ? Border.all(color: Theme.of(ctx).colorScheme.onSurface, width: 2.5)
                                : null,
                          ),
                          child: selected ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      if (existing != null)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.of(ctx).pop('delete'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Theme.of(ctx).colorScheme.error,
                            ),
                            icon: const Icon(Icons.delete_outline_rounded),
                            label: const Text('Remove'),
                          ),
                        ),
                      if (existing != null) const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: () {
                            if (labelCtrl.text.trim().isEmpty) {
                              AppSnackBar.show(ctx, 'Enter a label for the pin', isError: true);
                              return;
                            }
                            Navigator.of(ctx).pop('save');
                          },
                          icon: const Icon(Icons.check_rounded),
                          label: Text(existing == null ? 'Place Marker' : 'Update'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (action == 'delete' && existing?.id != null) {
      await widget.controller.deletePhotoMarker(existing!.id!);
      if (mounted) AppSnackBar.show(context, 'Marker removed');
    } else if (action == 'save') {
      if (existing == null) {
        await widget.controller.addPhotoMarker(
          photoId: photo.id!,
          itemId: selectedItemId,
          xRatio: xRatio,
          yRatio: yRatio,
          label: labelCtrl.text,
          colorHex: selectedColor,
        );
        if (mounted) AppSnackBar.show(context, 'Item marked on photo');
      } else {
        await widget.controller.updatePhotoMarker(
          existing.copyWith(
            itemId: selectedItemId,
            clearItem: selectedItemId == null,
            label: labelCtrl.text.trim(),
            colorHex: selectedColor,
          ),
        );
        if (mounted) AppSnackBar.show(context, 'Marker updated');
      }
    }
    labelCtrl.dispose();
  }

  void _onMarkerTap(StoragePhotoModel photo, PhotoMarkerModel marker) {
    final linkedItem = marker.itemId != null ? widget.controller.itemById(marker.itemId) : null;
    if (linkedItem == null || _markingMode) {
      _openMarkerSheet(
        photo: photo,
        xRatio: marker.xRatio,
        yRatio: marker.yRatio,
        existing: marker,
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppConstants.colorFromHex(marker.colorHex),
                    child: const Icon(Icons.push_pin_rounded, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          marker.label,
                          style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Linked item: ${linkedItem.name}',
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _openMarkerSheet(
                          photo: photo,
                          xRatio: marker.xRatio,
                          yRatio: marker.yRatio,
                          existing: marker,
                        );
                      },
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit Pin'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ItemDetailsScreen(
                              controller: widget.controller,
                              itemId: linkedItem.id!,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: const Text('Open Item'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final photo = widget.controller.storagePhotoById(widget.photoId);
        if (photo == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Storage Photo')),
            body: const Center(child: Text('This photo was deleted.')),
          );
        }

        final file = widget.controller.resolvePhotoFileSync(photo.fileName);
        final markers = widget.controller.markersForPhoto(photo.id!);
        final location = widget.controller.formatLocation(
          roomId: photo.roomId,
          cupboardId: photo.cupboardId,
          drawerId: photo.drawerId,
        );

        return Scaffold(
          backgroundColor: const Color(0xFF0E1416),
          appBar: AppBar(
            backgroundColor: const Color(0xFF0E1416),
            foregroundColor: Colors.white,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  photo.caption.isNotEmpty ? photo.caption : 'Storage Photo',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                Text(
                  location,
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: _showLabels ? 'Hide labels' : 'Show labels',
                onPressed: () {
                  setState(() => _showLabels = !_showLabels);
                  widget.controller.setShowMarkerLabels(_showLabels);
                },
                icon: Icon(_showLabels ? Icons.label_rounded : Icons.label_off_outlined),
              ),
              IconButton(
                tooltip: 'Reset zoom',
                onPressed: () => _transformController.value = Matrix4.identity(),
                icon: const Icon(Icons.fit_screen_rounded),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => setState(() => _markingMode = !_markingMode),
            backgroundColor: _markingMode ? Colors.amber.shade700 : Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
            icon: Icon(_markingMode ? Icons.check_rounded : Icons.add_location_alt_rounded),
            label: Text(_markingMode ? 'Done Marking' : 'Mark Item'),
          ),
          body: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: _markingMode ? Colors.amber.shade900.withValues(alpha: 0.7) : Colors.black26,
                child: Text(
                  _markingMode
                      ? 'Tap anywhere on the photo to drop a marker pin.'
                      : 'Pinch to zoom • Tap a pin to inspect • Tap "Mark Item" to add pins.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ),
              Expanded(
                child: Center(
                  child: InteractiveViewer(
                    transformationController: _transformController,
                    minScale: 1.0,
                    maxScale: 4.5,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final boxWidth = constraints.maxWidth;
                        final boxHeight = constraints.maxHeight;
                        return GestureDetector(
                          onTapUp: (details) => _onImageTap(
                            details,
                            Size(boxWidth, boxHeight),
                            photo,
                          ),
                          child: SizedBox(
                            width: boxWidth,
                            height: boxHeight,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned.fill(
                                  child: Hero(
                                    tag: 'storage-photo-${photo.id}',
                                    child: KeyKeeperPhoto(
                                      file: file,
                                      fit: BoxFit.contain,
                                      borderRadius: 0,
                                      fallbackIcon: Icons.broken_image_outlined,
                                      fallbackColor: Colors.white54,
                                    ),
                                  ),
                                ),
                                ...markers.asMap().entries.map((entry) {
                                  final idx = entry.key + 1;
                                  final marker = entry.value;
                                  final color = AppConstants.colorFromHex(marker.colorHex);
                                  final isHighlighted = widget.highlightItemId != null &&
                                      marker.itemId == widget.highlightItemId;
                                  final left = (marker.xRatio * boxWidth) - 16;
                                  final top = (marker.yRatio * boxHeight) - 16;

                                  return Positioned(
                                    left: left.clamp(0.0, (boxWidth - 32).clamp(0.0, boxWidth)),
                                    top: top.clamp(0.0, (boxHeight - 32).clamp(0.0, boxHeight)),
                                    child: GestureDetector(
                                      onTap: () => _onMarkerTap(photo, marker),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          AnimatedContainer(
                                            duration: const Duration(milliseconds: 220),
                                            width: isHighlighted ? 34 : 28,
                                            height: isHighlighted ? 34 : 28,
                                            decoration: BoxDecoration(
                                              color: color,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: isHighlighted ? Colors.yellow : Colors.white,
                                                width: isHighlighted ? 3 : 2,
                                              ),
                                              boxShadow: const [
                                                BoxShadow(
                                                  color: Colors.black54,
                                                  blurRadius: 6,
                                                  offset: Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              '$idx',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          if (_showLabels) ...[
                                            const SizedBox(height: 3),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Colors.black.withValues(alpha: 0.78),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                marker.label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              if (markers.isNotEmpty)
                Container(
                  height: 62,
                  color: const Color(0xFF151E22),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    scrollDirection: Axis.horizontal,
                    itemCount: markers.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final marker = markers[index];
                      final color = AppConstants.colorFromHex(marker.colorHex);
                      return ActionChip(
                        avatar: CircleAvatar(
                          backgroundColor: color,
                          radius: 10,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                          ),
                        ),
                        label: Text(marker.label),
                        onPressed: () => _onMarkerTap(photo, marker),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
