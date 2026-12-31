import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../models/models.dart';
import '../providers/keykeeper_controller.dart';
import '../utils/formatters.dart';
import 'common_widgets.dart';
import 'location_sheets.dart';
import 'photo_picker_sheet.dart';

Future<int?> showItemFormSheet(
  BuildContext context,
  KeyKeeperController controller, {
  ItemModel? existing,
  StorageRef? defaultLocation,
}) async {
  if (controller.rooms.isEmpty) {
    final createdRoomId = await showRoomFormSheet(context, controller);
    if (createdRoomId == null || !context.mounted) return null;
    defaultLocation = StorageRef(roomId: createdRoomId);
  }
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _ItemFormSheet(
      controller: controller,
      existing: existing,
      defaultLocation: defaultLocation,
    ),
  );
}

class _ItemFormSheet extends StatefulWidget {
  const _ItemFormSheet({
    required this.controller,
    this.existing,
    this.defaultLocation,
  });

  final KeyKeeperController controller;
  final ItemModel? existing;
  final StorageRef? defaultLocation;

  @override
  State<_ItemFormSheet> createState() => _ItemFormSheetState();
}

class _ItemFormSheetState extends State<_ItemFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _tagsController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _customCategoryController;

  late int _roomId;
  int? _cupboardId;
  int? _drawerId;
  late String _category;
  late int _quantity;
  String? _photoFileName;
  bool _removePhoto = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _tagsController = TextEditingController(text: e?.tags ?? '');
    _descriptionController = TextEditingController(text: e?.description ?? '');
    _category = e?.category ?? 'Household';
    _customCategoryController = TextEditingController(
      text: AppConstants.itemCategories.any((c) => c.key.toLowerCase() == _category.toLowerCase())
          ? ''
          : _category,
    );
    _quantity = e?.quantity ?? 1;
    _photoFileName = e?.photoFileName;

    if (e != null) {
      _roomId = e.roomId;
      _cupboardId = e.cupboardId;
      _drawerId = e.drawerId;
    } else if (widget.defaultLocation != null) {
      _roomId = widget.defaultLocation!.roomId;
      _cupboardId = widget.defaultLocation!.cupboardId;
      _drawerId = widget.defaultLocation!.drawerId;
    } else {
      _roomId = widget.controller.rooms.first.id!;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _tagsController.dispose();
    _descriptionController.dispose();
    _customCategoryController.dispose();
    super.dispose();
  }

  void _addSuggestedTag(String tag) {
    final current = AppFormatters.parseTags(_tagsController.text);
    if (current.any((t) => t.toLowerCase() == tag.toLowerCase())) return;
    current.add(tag);
    _tagsController.text = current.join(', ');
    setState(() {});
  }

  Future<void> _pickPhoto() async {
    final saved = await showPrivatePhotoPickerSheet(
      context,
      widget.controller,
      title: 'Item photo',
      allowRemove: _photoFileName != null && !_removePhoto,
      onRemove: () => setState(() {
        _photoFileName = null;
        _removePhoto = true;
      }),
    );
    if (saved != null && mounted) {
      setState(() {
        _photoFileName = saved;
        _removePhoto = false;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final customCat = _customCategoryController.text.trim();
      final finalCategory = customCat.isNotEmpty ? customCat : _category;
      final id = await widget.controller.saveItem(
        id: widget.existing?.id,
        roomId: _roomId,
        cupboardId: _cupboardId,
        drawerId: _drawerId,
        name: _nameController.text,
        category: finalCategory,
        quantity: _quantity,
        tags: _tagsController.text,
        description: _descriptionController.text,
        photoFileName: _photoFileName,
        removePhoto: _removePhoto,
      );
      if (mounted) {
        Navigator.of(context).pop(id);
        AppSnackBar.show(
          context,
          widget.existing == null ? 'Item added to KeyKeeper' : 'Item updated',
        );
      }
    } catch (e) {
      if (mounted) AppSnackBar.show(context, 'Failed to save item: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final colors = Theme.of(context).colorScheme;
    final photoFile = _removePhoto ? null : widget.controller.resolvePhotoFileSync(_photoFileName);
    final catOption = AppConstants.categoryOptionFor(_category);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.existing == null ? 'Add Household Item' : 'Edit Item',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),

              // Private item photo picker
              GestureDetector(
                onTap: _pickPhoto,
                child: Row(
                  children: [
                    KeyKeeperPhoto(
                      file: photoFile,
                      width: 82,
                      height: 82,
                      borderRadius: 16,
                      fallbackIcon: catOption.icon,
                      fallbackColor: catOption.color,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            photoFile == null ? 'Add item photo' : 'Change item photo',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Camera or gallery • Stored privately offline',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _pickPhoto,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              visualDensity: VisualDensity.compact,
                            ),
                            icon: const Icon(Icons.add_a_photo_rounded, size: 16),
                            label: Text(photoFile == null ? 'Select Photo' : 'Replace / Remove'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Item name',
                  hintText: 'e.g., Spare Car Key, Cordless Drill, Passport',
                  prefixIcon: Icon(Icons.inventory_2_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter an item name' : null,
              ),
              const SizedBox(height: 14),

              Text('Category', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConstants.itemCategories.map((cat) {
                  final selected = _category.toLowerCase() == cat.key.toLowerCase() &&
                      _customCategoryController.text.trim().isEmpty;
                  return ChoiceChip(
                    selected: selected,
                    showCheckmark: false,
                    avatar: Icon(
                      cat.icon,
                      size: 16,
                      color: selected ? Colors.white : cat.color,
                    ),
                    label: Text(cat.label, style: const TextStyle(fontSize: 12)),
                    selectedColor: cat.color,
                    labelStyle: TextStyle(color: selected ? Colors.white : colors.onSurface),
                    onSelected: (_) {
                      setState(() {
                        _category = cat.key;
                        _customCategoryController.clear();
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _customCategoryController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Or custom category (optional)',
                  hintText: 'e.g., Camping Gear, Baby Care',
                  prefixIcon: Icon(Icons.label_outline_rounded),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),

              // Quantity stepper
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.numbers_rounded, color: colors.primary),
                    const SizedBox(width: 10),
                    Text(
                      'Quantity',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    IconButton.filledTonal(
                      onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    SizedBox(
                      width: 44,
                      child: Text(
                        '$_quantity',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () => setState(() => _quantity++),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Text('Storage Location', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              StorageLocationPicker(
                controller: widget.controller,
                selectedRoomId: _roomId,
                selectedCupboardId: _cupboardId,
                selectedDrawerId: _drawerId,
                onChanged: (rId, cId, dId) => setState(() {
                  _roomId = rId;
                  _cupboardId = cId;
                  _drawerId = dId;
                }),
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _tagsController,
                decoration: const InputDecoration(
                  labelText: 'Tags (comma separated)',
                  hintText: 'e.g., spare, warranty, important',
                  prefixIcon: Icon(Icons.tag_rounded),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: AppConstants.suggestedTags.map((tag) {
                  final active = AppFormatters.parseTags(_tagsController.text)
                      .any((t) => t.toLowerCase() == tag);
                  return ActionChip(
                    label: Text(tag, style: const TextStyle(fontSize: 11)),
                    avatar: active ? const Icon(Icons.check, size: 14) : null,
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _addSuggestedTag(tag),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Description / Notes (optional)',
                  hintText: 'Serial number, brand, condition, expiry date...',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(widget.existing == null ? 'Save Item' : 'Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Modal bottom sheet to move an item between rooms, cupboards, or drawers.
Future<bool> showMoveItemSheet(
  BuildContext context,
  KeyKeeperController controller,
  ItemModel item,
) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _MoveItemSheet(controller: controller, item: item),
  );
  return result == true;
}

class _MoveItemSheet extends StatefulWidget {
  const _MoveItemSheet({required this.controller, required this.item});

  final KeyKeeperController controller;
  final ItemModel item;

  @override
  State<_MoveItemSheet> createState() => _MoveItemSheetState();
}

class _MoveItemSheetState extends State<_MoveItemSheet> {
  late int _roomId;
  int? _cupboardId;
  int? _drawerId;
  final _noteController = TextEditingController();
  bool _clearOldMarkers = true;
  bool _moving = false;

  @override
  void initState() {
    super.initState();
    _roomId = widget.item.roomId;
    _cupboardId = widget.item.cupboardId;
    _drawerId = widget.item.drawerId;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  bool get _isSameLocation =>
      _roomId == widget.item.roomId &&
      _cupboardId == widget.item.cupboardId &&
      _drawerId == widget.item.drawerId;

  Future<void> _confirmMove() async {
    if (_isSameLocation) {
      AppSnackBar.show(context, 'Choose a different location to move this item.');
      return;
    }
    setState(() => _moving = true);
    try {
      await widget.controller.moveItem(
        item: widget.item,
        destination: StorageRef(
          roomId: _roomId,
          cupboardId: _cupboardId,
          drawerId: _drawerId,
        ),
        note: _noteController.text,
        clearOldMarkers: _clearOldMarkers,
      );
      if (mounted) {
        Navigator.of(context).pop(true);
        AppSnackBar.show(context, '${widget.item.name} moved successfully');
      }
    } catch (e) {
      if (mounted) AppSnackBar.show(context, 'Move failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _moving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final colors = Theme.of(context).colorScheme;
    final currentLoc = widget.controller.formatLocation(
      roomId: widget.item.roomId,
      cupboardId: widget.item.cupboardId,
      drawerId: widget.item.drawerId,
    );
    final markerCount = widget.item.id != null
        ? widget.controller.markersForItem(widget.item.id!).length
        : 0;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Move "${widget.item.name}"',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.place_outlined, size: 18, color: colors.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Current: $currentLoc',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('New Location', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            StorageLocationPicker(
              controller: widget.controller,
              selectedRoomId: _roomId,
              selectedCupboardId: _cupboardId,
              selectedDrawerId: _drawerId,
              onChanged: (rId, cId, dId) => setState(() {
                _roomId = rId;
                _cupboardId = cId;
                _drawerId = dId;
              }),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Reason / note (optional)',
                hintText: 'e.g., Organized seasonal shelf',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            if (markerCount > 0) ...[
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _clearOldMarkers,
                onChanged: (v) => setState(() => _clearOldMarkers = v),
                title: Text('Remove $markerCount old photo marker${markerCount == 1 ? '' : 's'}'),
                subtitle: const Text('Recommended since this item is leaving the old photo.'),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: (_moving || _isSameLocation) ? null : _confirmMove,
                icon: const Icon(Icons.drive_file_move_rounded),
                label: Text(_moving ? 'Moving...' : 'Move Item Here'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
